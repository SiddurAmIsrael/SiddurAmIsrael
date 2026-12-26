import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/section_progress.dart';

/// A horizontal strip of the prayer's sections. Each has a bar that fills as it
/// is read; tapping one jumps to it. The strip follows the current section.
class SectionStepper extends StatefulWidget implements PreferredSizeWidget {
  const SectionStepper({
    super.key,
    required this.labels,
    required this.progress,
    required this.onSelected,
  });

  final List<String> labels;
  final ValueListenable<SectionProgress> progress;
  final ValueChanged<int> onSelected;

  @override
  Size get preferredSize => const Size.fromHeight(52);

  @override
  State<SectionStepper> createState() => _SectionStepperState();
}

class _SectionStepperState extends State<SectionStepper> {
  final ScrollController _controller = ScrollController();
  List<GlobalKey> _keys = const [];
  int _shownIndex = -1;

  @override
  void initState() {
    super.initState();
    _resetKeys();
    widget.progress.addListener(_follow);
  }

  @override
  void didUpdateWidget(SectionStepper old) {
    super.didUpdateWidget(old);
    if (old.labels.length != widget.labels.length) _resetKeys();
    if (old.progress != widget.progress) {
      old.progress.removeListener(_follow);
      widget.progress.addListener(_follow);
    }
  }

  @override
  void dispose() {
    widget.progress.removeListener(_follow);
    _controller.dispose();
    super.dispose();
  }

  void _resetKeys() =>
      _keys = List.generate(widget.labels.length, (_) => GlobalKey());

  void _follow() {
    final index = widget.progress.value.index;
    if (index == _shownIndex) return;
    _shownIndex = index;
    if (index < 0 || index >= _keys.length || !_controller.hasClients) return;
    final box = _keys[index].currentContext?.findRenderObject();
    if (box == null) return;
    // Moves this strip only; Scrollable.ensureVisible would also move the
    // prayer, which is an ancestor scrollable.
    _controller.position.ensureVisible(
      box,
      alignment: 0.5,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.preferredSize.height,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: pageInsets(context, padding: const EdgeInsets.symmetric(horizontal: 20)),
        child: ValueListenableBuilder<SectionProgress>(
          valueListenable: widget.progress,
          builder: (context, progress, _) => Row(
            children: [
              for (var i = 0; i < widget.labels.length; i++)
                _Step(
                  key: _keys[i],
                  label: widget.labels[i],
                  isCurrent: i == progress.index,
                  fill: progress.fillOf(i),
                  onTap: () => widget.onSelected(i),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    super.key,
    required this.label,
    required this.isCurrent,
    required this.fill,
    required this.onTap,
  });

  final String label;
  final bool isCurrent;
  final double fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isReached = isCurrent || fill > 0;
    return Semantics(
      button: true,
      selected: isCurrent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 64),
            child: IntrinsicWidth(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      label,
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 16,
                        height: 1.2,
                        fontWeight:
                            isCurrent ? FontWeight.w800 : FontWeight.w600,
                        color: isReached
                            ? context.colors.primary
                            : context.colors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  _Bar(fill: fill),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The section's fill bar. A hard-edged gradient, because it takes its width
/// from the label: progress indicators have no usable intrinsic width.
class _Bar extends StatelessWidget {
  const _Bar({required this.fill});

  final double fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 5,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        gradient: LinearGradient(
          begin: AlignmentDirectional.centerStart,
          end: AlignmentDirectional.centerEnd,
          stops: [0, fill, fill, 1],
          colors: [
            context.colors.primary,
            context.colors.primary,
            context.colors.border,
            context.colors.border,
          ],
        ),
      ),
    );
  }
}
