import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';

/// Shows notices at their time, also when the app is closed.
abstract class INotificationScheduler {
  /// Asks the user once; false when notifications are blocked.
  Future<bool> requestPermission();

  /// Replaces everything scheduled before.
  Future<void> replaceAll(List<Notice> notices);
}
