import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/data/datasources/device/app_info.dart';
import 'package:siddur_am_israel_chai/data/datasources/device/notification_scheduler.dart';
import 'package:siddur_am_israel_chai/data/datasources/device/screen_awake.dart';
import 'package:siddur_am_israel_chai/data/datasources/device/store_rating.dart';
import 'package:siddur_am_israel_chai/data/datasources/device/zmanim_widget.dart';
import 'package:siddur_am_israel_chai/data/repositories/rating_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/rating_history.dart';
import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/entities/user_context.dart';
import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/domain/services/i_app_info.dart';
import 'package:siddur_am_israel_chai/domain/services/i_notification_scheduler.dart';
import 'package:siddur_am_israel_chai/domain/services/i_screen_awake.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_rating_repository.dart';
import 'package:siddur_am_israel_chai/domain/services/i_store_rating.dart';
import 'package:siddur_am_israel_chai/domain/services/i_zmanim_widget.dart';
import 'package:siddur_am_israel_chai/domain/services/rating_policy.dart';
import 'package:siddur_am_israel_chai/domain/services/reminder_planner.dart';
import 'package:siddur_am_israel_chai/domain/services/widget_calendar.dart';
import 'package:siddur_am_israel_chai/domain/services/widget_schedule.dart';
import 'package:siddur_am_israel_chai/presentation/constants/reminder_texts.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/reading_providers.dart';

final appInfoProvider = Provider<IAppInfo>((ref) => const AppInfo());

final screenAwakeProvider =
    Provider<IScreenAwake>((ref) => const ScreenAwake());

// ── Rating ───────────────────────────────────────────────────────────────────

final storeRatingProvider =
    Provider<IStoreRating>((ref) => const StoreRating());

final ratingRepositoryProvider = Provider<IRatingRepository>(
  (ref) => RatingRepositoryImpl(ref.watch(sharedPreferencesProvider)),
);

/// Follows the use of the app and asks for a rating when [RatingPolicy] allows.
class RatingRequests {
  const RatingRequests(this._ref);

  final Ref _ref;

  DateTime get _now => _ref.read(readClockProvider)();

  void _update(RatingHistory Function(RatingHistory) change) {
    final repository = _ref.read(ratingRepositoryProvider);
    repository.save(change(repository.load()));
  }

  void used() => _update((h) => h.used(_now));

  void read() => _update((h) => h.read(_now));

  void contacted() => _update((h) => h.contacted(_now));

  bool get mayAsk =>
      _ref.read(storeRatingProvider).isOffered &&
      const RatingPolicy().mayAsk(
        _ref.read(ratingRepositoryProvider).load(),
        now: _now,
        inIsrael: _ref.read(effectiveCityProvider).inIsrael,
      );

  void answered() => _update((h) => h.answered(_now));

  void ask() {
    _update((h) => h.askedAt(_now));
    _ref.read(storeRatingProvider).ask();
  }
}

final ratingRequestsProvider = Provider<RatingRequests>(RatingRequests.new);

/// Whether the settings invite to rate the app: until it is answered once.
class RatingInvitationNotifier extends Notifier<bool> {
  @override
  bool build() =>
      ref.watch(storeRatingProvider).isOffered &&
      ref.watch(ratingRepositoryProvider).load().invitationAnswered == null;

  void close() {
    ref.read(ratingRequestsProvider).answered();
    state = false;
  }

  void accept() {
    close();
    ref.read(storeRatingProvider).openStorePage();
  }
}

final ratingInvitationProvider =
    NotifierProvider<RatingInvitationNotifier, bool>(
        RatingInvitationNotifier.new);

// ── Reminders ────────────────────────────────────────────────────────────────

final notificationSchedulerProvider =
    Provider<INotificationScheduler>((ref) => NotificationScheduler());

final reminderPlannerProvider =
    Provider<ReminderPlanner>((ref) => const ReminderPlanner());

class ReminderSettingsNotifier extends Notifier<ReminderSettings> {
  @override
  ReminderSettings build() =>
      ref.read(settingsRepositoryProvider).getReminderSettings();

  void _set(ReminderSettings settings) {
    state = settings;
    ref.read(settingsRepositoryProvider).setReminderSettings(settings);
  }

  /// Returns false when the device blocks notifications; nothing changes then.
  Future<bool> toggle(ReminderKind kind, {required bool isOn}) async {
    if (isOn &&
        !await ref.read(notificationSchedulerProvider).requestPermission()) {
      return false;
    }
    _set(ReminderSettings(
      enabled: isOn
          ? {...state.enabled, kind}
          : state.enabled.difference({kind}),
      leadMinutes: state.leadMinutes,
    ));
    return true;
  }

  void setLead(int minutes) => _set(
      ReminderSettings(enabled: state.enabled, leadMinutes: minutes));
}

final reminderSettingsProvider =
    NotifierProvider<ReminderSettingsNotifier, ReminderSettings>(
        ReminderSettingsNotifier.new);

/// The coming reminders in words. Follows the settings, the place, the nusach
/// and the date, so whoever listens can keep the device up to date.
final noticesProvider = Provider<List<Notice>>((ref) {
  final strings = ref.watch(appStringsProvider);
  return [
    for (final reminder in ref.watch(reminderPlannerProvider).plan(
          city: ref.watch(effectiveCityProvider),
          now: ref.watch(effectiveNowProvider),
          nusach: ref.watch(nusachProvider),
          settings: ref.watch(reminderSettingsProvider),
          yahrzeits: ref.watch(yahrzeitsProvider),
        ))
      noticeOf(reminder, strings),
  ];
});

// ── Home-screen widget ───────────────────────────────────────────────────────

final zmanimWidgetProvider =
    Provider<IZmanimWidget>((ref) => const ZmanimWidget());

/// The coming days, for the home-screen widgets.
final widgetContentProvider = Provider<WidgetContent>((ref) {
  final strings = ref.watch(appStringsProvider);
  final city = ref.watch(effectiveCityProvider);
  final now = ref.watch(effectiveNowProvider);
  final calendar = WidgetCalendar(flags: ref.watch(calendarServiceProvider));
  return WidgetContent(
    place: city.name,
    timeZone: city.timeZone,
    zmanim: const WidgetSchedule().build(
      city: city,
      now: now,
      labelOf: (kind) => strings.t('zman_${kind.name}'),
    ),
    holyDays: calendar.holyDaysFrom(now, city),
    days: calendar.daysFrom(
      now,
      city,
      UserContext(
        nusach: ref.watch(nusachProvider),
        isInIsrael: city.inIsrael,
        purimDate: ref.watch(purimDateProvider),
      ),
    ),
  );
});
