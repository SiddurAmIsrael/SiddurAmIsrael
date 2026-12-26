import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/layout/page_width.dart';
import 'package:siddur_am_israel_chai/presentation/pages/berachot/berachot_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/calendar/calendar_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_menu_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/settings_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/device_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_icons.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/reader_controls.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/side_menu.dart';
import 'package:siddur_am_israel_chai/presentation/widgets/tab_label_size.dart';

/// Top-level shell with 5 bottom tabs:
///   0 → Prayers   (Shacharit / Mincha / Maariv — opens on the current service)
///   1 → Berachot  (Birkat HaMazon, Me'ein Shalosh, …)
///   2 → Tehillim  (תהילים)
///   3 → Calendar  (לוח)
///   4 → Settings
///
/// The Prayers tab is a nested [Navigator] whose initial stack is
/// [menu, current-service], so the app opens directly onto the prayer that
/// matches the current time while a back-tap (or re-tapping the tab) reveals
/// the list. Tab state is preserved via [IndexedStack].
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  /// A short absence must not rebuild a prayer that is being read.
  static const _staleAfter = Duration(minutes: 10);

  late final _lifecycle = AppLifecycleListener(
    onResume: () {
      _keepScreenOn(ref.read(keepScreenOnProvider));
      _refreshDate();
      ref.read(ratingRequestsProvider).used();
      _inTab.reset();
    },
    onHide: () {
      _hideReader();
      _leaveTab();
    },
  );

  // ── Request for a rating ──

  /// Less than this in a tab is passing through, not reading.
  static const _reading = Duration(minutes: 1);

  /// How long the calendar rests untouched before a rating is asked for.
  static const _quiet = Duration(seconds: 6);

  final _inTab = Stopwatch()..start();
  Timer? _quietTimer;

  void _leaveTab() {
    _quietTimer?.cancel();
    _quietTimer = null;
    final isReader = _currentIndex <= _tehillimIdx;
    if (isReader && _inTab.elapsed >= _reading) {
      ref.read(ratingRequestsProvider).read();
    }
    _inTab.reset();
  }

  /// Asks once the user lingers in the calendar without doing anything.
  void _waitForQuiet() {
    _quietTimer?.cancel();
    _quietTimer = Timer(_quiet, () {
      _quietTimer = null;
      if (!mounted || ModalRoute.of(context)?.isCurrent == false) return;
      final requests = ref.read(ratingRequestsProvider);
      if (requests.mayAsk) requests.ask();
    });
  }

  @override
  void initState() {
    super.initState();
    _lifecycle; // starts listening
    _keepScreenOn(ref.read(keepScreenOnProvider));
    ref.read(ratingRequestsProvider).used();
    _schedule(ref.read(noticesProvider));
    _updateWidget(ref.read(widgetContentProvider));
    _widgetTaps = ref.read(zmanimWidgetProvider).taps.listen(
          _openFromWidget,
          onError: (Object _) {}, // no widgets on this device
        );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _quietTimer?.cancel();
    _widgetTaps.cancel();
    super.dispose();
  }

  void _schedule(List<Notice> notices) =>
      ref.read(notificationSchedulerProvider).replaceAll(notices);

  void _updateWidget(WidgetContent content) =>
      ref.read(zmanimWidgetProvider).update(content);

  late final StreamSubscription<WidgetTarget> _widgetTaps;

  /// The times of the day are above the prayers; the rest is in the calendar.
  void _openFromWidget(WidgetTarget target) {
    if (!mounted) return;
    switch (target) {
      case WidgetTarget.zmanim:
        _prayersNavKey.currentState?.popUntil((r) => r.isFirst);
        _goTo(_prayersIdx);
      case WidgetTarget.calendar:
        final today = calendarToday(ref.read(effectiveCityProvider));
        ref.read(calendarAnchorProvider.notifier).state = today;
        ref.read(calendarSelectedDayProvider.notifier).state = today;
        _goTo(_calendarIdx);
    }
  }

  void _keepScreenOn(bool isOn) => ref.read(screenAwakeProvider).keepOn(isOn);

  /// The text on screen is no longer read.
  void _hideReader() => ref.read(readerHiddenSignal.notifier).state++;

  void _refreshDate() {
    final now = DateTime.now();
    final shown = ref.read(sessionNowProvider);
    if (now.difference(shown) < _staleAfter) return;
    ref.read(sessionNowProvider.notifier).state = now;
  }

  int _currentIndex = 0;
  // Tab to return to when leaving Settings via its back arrow.
  int _previousIndex = 0;

  static const int _prayersIdx = 0;
  static const int _berachotIdx = 1;
  static const int _tehillimIdx = 2;
  static const int _calendarIdx = 3;
  static const int _settingsIdx = 4;

  final _prayersNavKey = GlobalKey<NavigatorState>();
  final _berachotNavKey = GlobalKey<NavigatorState>();
  final _tehillimNavKey = GlobalKey<NavigatorState>();

  void _goTo(int i) {
    if (i == _currentIndex) return;
    _hideReader();
    _leaveTab();
    setState(() {
      _previousIndex = _currentIndex;
      _currentIndex = i;
    });
  }

  void _openSettings() => _goTo(_settingsIdx);

  void _onTapTab(int i) {
    // Re-tapping an active tab with a nested navigator returns to its root.
    if (i == _currentIndex) {
      if (i == _prayersIdx) {
        _prayersNavKey.currentState?.popUntil((r) => r.isFirst);
        return;
      }
      if (i == _berachotIdx) {
        _berachotNavKey.currentState?.popUntil((r) => r.isFirst);
        return;
      }
      if (i == _tehillimIdx) {
        _tehillimNavKey.currentState?.popUntil((r) => r.isFirst);
        return;
      }
    }
    _goTo(i);
    // Not when a widget opened the calendar: then a time is being looked up.
    if (i == _calendarIdx && ref.read(ratingRequestsProvider).mayAsk) {
      _waitForQuiet();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStringsProvider);
    ref.listen(noticesProvider, (_, notices) => _schedule(notices));
    ref.listen(widgetContentProvider, (_, content) => _updateWidget(content));
    ref.listen(keepScreenOnProvider, (_, isOn) => _keepScreenOn(isOn));

    final screens = <Widget>[
      _PrayersTab(navKey: _prayersNavKey, onOpenSettings: _openSettings),
      _MenuTab(navKey: _berachotNavKey, root: const BerachotScreen()),
      _MenuTab(navKey: _tehillimNavKey, root: const TehillimScreen()),
      const CalendarScreen(),
      SettingsScreen(onBack: () => _goTo(_previousIndex)),
    ];

    final tabs = [
      for (final (icon, label) in [
        (AppIcons.prayers, 'tab_prayers'),
        (AppIcons.berachot, 'tab_berachot'),
        (AppIcons.tehillim, 'tab_tehillim'),
        (AppIcons.calendar, 'tab_calendar'),
        (AppIcons.settings, 'tab_settings'),
      ])
        (icon, s.t(label)),
    ];
    final isBeside = hasSideMenu(MediaQuery.sizeOf(context));

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars(Theme.of(context).brightness),
      child: Scaffold(
        body: SafeArea(
          bottom: isBeside,
          child: LayoutBuilder(
            builder: (context, box) => Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isBeside)
                  SideMenu(
                    selected: _currentIndex,
                    onSelected: _onTapTab,
                    tabs: tabs,
                  ),
                // The key keeps the open page when the iPad is turned.
                Expanded(
                  key: const ValueKey('page'),
                  child: _PageArea(
                    width: box.maxWidth - (isBeside ? SideMenu.width : 0),
                    child: Listener(
                      onPointerDown: (_) {
                        if (_quietTimer != null) _waitForQuiet();
                      },
                      child:
                          IndexedStack(index: _currentIndex, children: screens),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: isBeside ? null : DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.colors.border)),
          ),
          child: _TabBar(
            selected: _currentIndex,
            onSelected: _onTapTab,
            tabs: tabs,
          ),
        ),
      ),
    );
  }
}

/// Tells the pages the width they really have, beside the menu.
class _PageArea extends StatelessWidget {
  const _PageArea({required this.width, required this.child});

  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final window = MediaQuery.of(context);
    return MediaQuery(
      data: window.copyWith(size: Size(width, window.size.height)),
      child: child,
    );
  }
}

/// The bottom bar, with labels that stay on one line in every language.
class _TabBar extends StatelessWidget {
  const _TabBar({
    required this.tabs,
    required this.selected,
    required this.onSelected,
  });

  final List<(IconData, String)> tabs;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).navigationBarTheme.labelTextStyle!;
    final size = tabLabelSize(
      labels: [for (final (_, label) in tabs) label],
      style: styles.resolve({WidgetState.selected})!,
      barWidth: MediaQuery.sizeOf(context).width,
      // The bar itself does not enlarge its labels beyond this.
      textScaler:
          MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
    );
    return NavigationBar(
      selectedIndex: selected,
      onDestinationSelected: onSelected,
      labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => styles.resolve(states)!.copyWith(fontSize: size)),
      destinations: [
        for (final (icon, label) in tabs)
          NavigationDestination(icon: Icon(icon), label: label),
      ],
    );
  }
}

/// The Prayers tab: a nested navigator whose root is the prayer menu, with the
/// current-time service pushed on top so the app opens straight into it.
class _PrayersTab extends ConsumerWidget {
  const _PrayersTab({required this.navKey, required this.onOpenSettings});

  final GlobalKey<NavigatorState> navKey;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.read(appStringsProvider);
    final current = ref.read(currentServiceProvider);
    final currentTitleKey = switch (current) {
      PrayerService.shacharit => 'shacharit',
      PrayerService.mincha => 'mincha',
      PrayerService.maariv => 'maariv',
    };

    // Force RTL so push/pop slide transitions match the (always-RTL) prayer
    // content — otherwise an LTR interface language makes pages slide in from
    // the wrong side during navigation.
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Navigator(
        key: navKey,
        onGenerateInitialRoutes: (navigator, initialRoute) => [
          MaterialPageRoute<void>(
            builder: (_) => PrayerMenuScreen(onOpenSettings: onOpenSettings),
          ),
          MaterialPageRoute<void>(
            builder: (_) => buildPrayerReader(
              current,
              s.t(currentTitleKey),
              onOpenSettings: onOpenSettings,
            ),
          ),
        ],
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (_) => PrayerMenuScreen(onOpenSettings: onOpenSettings),
        ),
      ),
    );
  }
}

/// A tab with its own navigator rooted at a menu, so that opening an item keeps
/// the bottom navigation bar visible (the push stays inside the tab rather than
/// covering the whole shell).
class _MenuTab extends StatelessWidget {
  const _MenuTab({required this.navKey, required this.root});

  final GlobalKey<NavigatorState> navKey;
  final Widget root;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Navigator(
        key: navKey,
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          builder: (_) => root,
        ),
      ),
    );
  }
}
