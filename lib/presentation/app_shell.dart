import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/services/service_time_resolver.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/pages/berachot/berachot_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/calendar/calendar_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/prayers/prayer_menu_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/settings/settings_screen.dart';
import 'package:siddur_am_israel_chai/presentation/pages/tehillim/tehillim_screen.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_colors.dart';
import 'package:siddur_am_israel_chai/presentation/theme/app_theme.dart';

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
  int _currentIndex = 0;
  // Tab to return to when leaving Settings via its back arrow.
  int _previousIndex = 0;

  static const int _prayersIdx = 0;
  static const int _berachotIdx = 1;
  static const int _tehillimIdx = 2;
  static const int _settingsIdx = 4;

  final _prayersNavKey = GlobalKey<NavigatorState>();
  final _berachotNavKey = GlobalKey<NavigatorState>();
  final _tehillimNavKey = GlobalKey<NavigatorState>();

  void _goTo(int i) {
    if (i == _currentIndex) return;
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

    final screens = <Widget>[
      _PrayersTab(navKey: _prayersNavKey, onOpenSettings: _openSettings),
      _MenuTab(navKey: _berachotNavKey, root: const BerachotScreen()),
      _MenuTab(navKey: _tehillimNavKey, root: const TehillimScreen()),
      const CalendarScreen(),
      SettingsScreen(onBack: () => _goTo(_previousIndex)),
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: _currentIndex, children: screens),
        ),
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: _onTapTab,
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.auto_stories_outlined),
                selectedIcon: const Icon(Icons.auto_stories),
                label: s.t('tab_prayers'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.wine_bar_outlined),
                selectedIcon: const Icon(Icons.wine_bar),
                label: s.t('tab_berachot'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.menu_book_outlined),
                selectedIcon: const Icon(Icons.menu_book),
                label: s.t('tab_tehillim'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.calendar_today_outlined),
                selectedIcon: const Icon(Icons.calendar_today),
                label: s.t('tab_calendar'),
              ),
              NavigationDestination(
                icon: const Icon(Icons.tune),
                label: s.t('tab_settings'),
              ),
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
