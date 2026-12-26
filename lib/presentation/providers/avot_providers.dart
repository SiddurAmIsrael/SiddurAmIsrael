import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:siddur_am_israel_chai/domain/entities/avot_season.dart';
import 'package:siddur_am_israel_chai/domain/services/pirkei_avot_schedule.dart';
import 'package:siddur_am_israel_chai/presentation/providers/calendar_providers.dart';
import 'package:siddur_am_israel_chai/presentation/providers/prayer_providers.dart';

/// The chapters of Pirkei Avot by their templates, which also name them in the
/// interface strings.
const avotChapters = ['avot_1', 'avot_2', 'avot_3', 'avot_4', 'avot_5', 'avot_6'];

/// How each chapter opens.
const avotOpenings = {
  'avot_1': 'משה קיבל תורה מסיני',
  'avot_2': 'איזוהי דרך ישרה',
  'avot_3': 'הסתכל בשלושה דברים',
  'avot_4': 'איזהו חכם',
  'avot_5': 'בעשרה מאמרות',
  'avot_6': 'קניין תורה',
};

/// The season in force: the one chosen, or the custom of the nusach.
final avotSeasonInForceProvider = Provider<AvotSeason>(
  (ref) =>
      ref.watch(avotSeasonProvider) ??
      PirkeiAvotSchedule.customOf(ref.watch(nusachProvider)),
);

/// The templates of the coming Shabbat, or of today when it is Shabbat.
final avotOfWeekProvider = Provider<List<String>>((ref) {
  final chapters = const PirkeiAvotSchedule().forShabbatOf(
    ref.watch(halachicDayProvider),
    season: ref.watch(avotSeasonInForceProvider),
    nusach: ref.watch(nusachProvider),
    inIsrael: ref.watch(effectiveCityProvider).inIsrael,
  );
  return [for (final c in chapters) avotChapters[c - 1]];
});
