import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/domain/services/i_notification_scheduler.dart';

/// Local notifications of the device; nothing goes through a server.
class NotificationScheduler implements INotificationScheduler {
  NotificationScheduler();

  final _plugin = FlutterLocalNotificationsPlugin();
  late final Future<void> _ready = _plugin.initialize(
    settings: const InitializationSettings(
      android: AndroidInitializationSettings('ic_notification'),
      // Permission is asked only when the user turns a reminder on.
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    ),
  );

  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'reminders',
      'תזכורות',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Replacements run one after another, so two never mix.
  Future<void> _queue = Future.value();

  @override
  Future<bool> requestPermission() async {
    await _ready;
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    return await ios?.requestPermissions(alert: true, sound: true) ?? false;
  }

  @override
  Future<void> replaceAll(List<Notice> notices) =>
      _queue = _queue.then((_) => _replaceAll(notices));

  Future<void> _replaceAll(List<Notice> notices) async {
    try {
      await _ready;
      await _plugin.cancelAll();
      final now = DateTime.now();
      for (final (id, notice) in notices.indexed) {
        if (!notice.at.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: id,
          title: notice.title,
          body: notice.body,
          // An instant, so the device's time zone does not matter.
          scheduledDate: tz.TZDateTime.from(notice.at, tz.UTC),
          notificationDetails: _details,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    } on PlatformException catch (e) {
      debugPrint('Reminders were not scheduled: $e');
    }
  }
}
