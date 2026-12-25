import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/data/datasources/local/tehillim_datasource.dart';
import 'package:siddur_am_israel_chai/data/repositories/tehillim_repository_impl.dart';
import 'package:siddur_am_israel_chai/domain/entities/tehillim.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_tehillim_repository.dart';
import 'package:siddur_am_israel_chai/domain/services/tehillim_schedule.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

final tehillimRepositoryProvider = Provider<ITehillimRepository>(
  (ref) => TehillimRepositoryImpl(TehillimDatasource()),
);

final tehillimBookProvider = FutureProvider<TehillimBook>(
  (ref) => ref.watch(tehillimRepositoryProvider).load(),
);

final tehillimScheduleProvider =
    Provider<TehillimSchedule>((ref) => const TehillimSchedule());

final tehillimOfMonthDayProvider = Provider<TehillimPortion>((ref) {
  final date = ref.watch(hebrewDateProvider);
  final daysInMonth = JewishDate.initDate(
    jewishYear: date.year,
    jewishMonth: date.month,
    jewishDayOfMonth: date.day,
  ).getDaysInJewishMonth();
  return ref
      .watch(tehillimScheduleProvider)
      .forMonthDay(date.day, daysInMonth: daysInMonth);
});

final tehillimOfWeekdayProvider = Provider<TehillimPortion>((ref) => ref
    .watch(tehillimScheduleProvider)
    .forWeekday(ref.watch(hebrewDateProvider).dayOfWeek));
