import 'package:siddur_am_israel_chai/domain/entities/reminder.dart';
import 'package:siddur_am_israel_chai/presentation/i18n/app_strings.dart';

/// Puts a [reminder] into the reader's language.
Notice noticeOf(Reminder reminder, AppStrings strings) {
  final kind = reminder.kind.name;
  final special = reminder.isSpecial ? '_special' : '';
  final deadline = reminder.deadline;
  final time = deadline == null
      ? ''
      : '${deadline.hour.toString().padLeft(2, '0')}:'
          '${deadline.minute.toString().padLeft(2, '0')}';
  return Notice(
    at: reminder.at,
    title: strings.t('reminder_$kind'),
    body: strings
        .t('reminder_${kind}_text$special')
        .replaceFirst('{time}', time)
        .replaceFirst('{name}', reminder.name ?? ''),
  );
}
