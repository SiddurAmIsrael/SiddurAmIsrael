import 'package:siddur_am_israel_chai/domain/services/prayer_search_indexer.dart';
import 'package:siddur_am_israel_chai/presentation/constants/prayer_sections.dart';
import 'package:siddur_am_israel_chai/presentation/constants/segment_labels.dart';

/// What to type in order to see what the search can do.
const searchSuggestions = [
  'עלינו לשבח',
  'מודים',
  'ברכת הגומל',
  'קידוש',
  'תפילת הדרך',
  'תהילים כ״ג',
  'תיקון הכללי',
];

/// The names people look for, where the prayer itself shows another heading or
/// none.
const _names = {
  'kedushah': 'קדושה',
  'kedushah_musaf': 'קדושה',
  'kedushah_ledorvador': 'לדור ודור',
  'anenu_shliach_tzibur': 'עננו (שליח הציבור)',
  'modim_derabanan': 'מודים דרבנן',
  'birkat_kohanim_bracha': 'ברכת כהנים',
  'ein_kohanim_bracha': 'ברכת כהנים',
  'amidah_retzeh': 'רצה',
  'amidah_musaf_retzeh': 'רצה',
  'amidah_modim': 'מודים',
  'lamenatzeach': 'למנצח',
  'ladavid': 'לדוד ה׳ אורי וישעי',
  'yehi_shem': 'יהי שם',
  'yehi_chasdecha': 'יהי חסדך',
  'bhm_shir_hamaalot': 'שיר המעלות',
  'bhm_em_lamnatzeach': 'למנצח בנגינות',
};

class SearchTitles implements ISearchTitles {
  const SearchTitles();

  @override
  String titleOf(String segmentId) =>
      _names[segmentId] ?? segmentLabel(segmentId);

  @override
  String? sectionOf(String segmentId) {
    for (final s in prayerSections) {
      if (s.segmentId == segmentId && s.occurrence == 0) return s.label;
    }
    return null;
  }
}
