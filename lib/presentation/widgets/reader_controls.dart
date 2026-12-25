import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_dimens.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/font_size_control.dart';

/// Raised when the text on screen is left (another tab, the app in the
/// background), so that it never scrolls on unseen.
final readerHiddenSignal = StateProvider<int>((ref) => 0);

/// The controls at the end of a reader's toolbar: text size and, when it is
/// turned on in the settings, automatic scrolling of [controller]. Touching
/// the text stops the scrolling.
class ReaderControls extends ConsumerStatefulWidget {
  const ReaderControls({super.key, required this.controller});

  final ScrollController controller;

  @override
  ConsumerState<ReaderControls> createState() => _ReaderControlsState();
}

class _ReaderControlsState extends ConsumerState<ReaderControls> {
  bool _isScrolling = false;

  /// Tells an outdated run of [_scroll] that a newer one replaced it.
  int _run = 0;

  Future<void> _scroll() async {
    final run = ++_run;
    setState(() => _isScrolling = true);
    while (mounted && widget.controller.hasClients) {
      final position = widget.controller.position;
      final target = position.maxScrollExtent;
      final distance = target - position.pixels;
      if (distance < 1) break;
      final speed = AppDimens.autoScrollPixelsPerSecond(
        ref.read(autoScrollSpeedProvider),
        ref.read(fontSizeFactorProvider),
      );
      await widget.controller.animateTo(
        target,
        duration: Duration(milliseconds: (distance / speed * 1000).round()),
        curve: Curves.linear,
      );
      if (run != _run) return;
      // Short of the target: the reader touched the text. At the target, a
      // lazily built list may turn out to be longer, so look again.
      if (!mounted ||
          !widget.controller.hasClients ||
          (widget.controller.offset - target).abs() > 1) {
        break;
      }
    }
    if (mounted && run == _run) setState(() => _isScrolling = false);
  }

  void _stop() {
    if (!_isScrolling) return;
    _run++;
    setState(() => _isScrolling = false);
    if (widget.controller.hasClients) {
      widget.controller.jumpTo(widget.controller.offset);
    }
  }

  void _changeSpeed(int speed) {
    ref.read(autoScrollSpeedProvider.notifier).set(speed);
    _scroll();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(readerHiddenSignal, (_, _) => _stop());
    ref.listen(fontSizeFactorProvider, (_, _) => _stop());
    final isEnabled = ref.watch(autoScrollEnabledProvider);
    if (!isEnabled) return const FontSizeControl();
    // Another page on top of the text.
    if (_isScrolling && ModalRoute.isCurrentOf(context) == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _stop();
      });
    }

    final s = ref.watch(appStringsProvider);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: s.t(_isScrolling ? 'auto_scroll_stop' : 'auto_scroll_start'),
          constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
          color: context.colors.primary,
          icon: Icon(
            _isScrolling ? Icons.pause_circle_filled : Icons.play_circle_fill,
            size: 34,
          ),
          onPressed: _isScrolling ? _stop : _scroll,
        ),
        const SizedBox(width: 4),
        if (_isScrolling)
          _SpeedControl(strings: s, onChanged: _changeSpeed)
        else
          const FontSizeControl(),
      ],
    );
  }
}

/// Slower / faster, in the place of the text-size pill while scrolling.
class _SpeedControl extends ConsumerWidget {
  const _SpeedControl({required this.strings, required this.onChanged});

  final AppStrings strings;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speed = ref.watch(autoScrollSpeedProvider);
    final colors = context.colors;

    Widget button(IconData icon, String tooltip, int next) {
      final isInRange = next >= AppDimens.autoScrollSpeedMin &&
          next <= AppDimens.autoScrollSpeedMax;
      return IconButton(
        tooltip: strings.t(tooltip),
        constraints: const BoxConstraints(minWidth: 44, minHeight: 48),
        icon: Icon(icon),
        color: colors.onPrimary,
        disabledColor: colors.onPrimaryTrack,
        onPressed: isInRange ? () => onChanged(next) : null,
      );
    }

    return Material(
      color: colors.primary,
      shape: const StadiumBorder(),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(Icons.remove, 'auto_scroll_slower', speed - 1),
          Text(
            '$speed',
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              color: colors.onPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          button(Icons.add, 'auto_scroll_faster', speed + 1),
        ],
      ),
    );
  }
}
