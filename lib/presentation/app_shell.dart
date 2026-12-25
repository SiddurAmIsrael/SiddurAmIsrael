import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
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
    },
    onHide: _hideReader,
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // starts listening
    _keepScreenOn(ref.read(keepScreenOnProvider));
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
        final today = calendarToday();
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars(Theme.of(context).brightness),
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: _currentIndex, children: screens),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.colors.border)),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: _onTapTab,
            destinations: [
              for (final (icon, label) in [
                (AppIcons.prayers, 'tab_prayers'),
                (AppIcons.berachot, 'tab_berachot'),
                (AppIcons.tehillim, 'tab_tehillim'),
                (AppIcons.calendar, 'tab_calendar'),
                (AppIcons.settings, 'tab_settings'),
              ])
                NavigationDestination(icon: Icon(icon), label: s.t(label)),
            ],
          ),
        ),
      ),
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
