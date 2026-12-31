/// The parts of the prayers that can be jumped to, and the titles of what is
/// folded.
library;

import 'package:siddur_am_israel_chai/presentation/constants/segment_labels.dart';

const groupTitles = <String, String>{
  'kedushah': 'קדושה (בחזרת הש״ץ)',
  'anenu_shliach_tzibur': 'עננו (שליח הציבור)',
  'modim_derabanan': 'מודים דרבנן (בחזרת הש״ץ)',
  'nesiat_kapayim': 'ברכת כהנים (בחזרת הש״ץ)',
  'ketoret_group': 'פרשת הקטורת',
  'pitum_group': 'פטום הקטורת',
  'eizehu_group': 'איזהו מקומן',
  'tachanun': 'תחנון',
  'zimmun': 'זימון',
  'selichot_bahab': 'סליחות בה״ב',
};

// Titles for nested sub-accordions rendered INSIDE a group accordion.
const subGroupTitles = <String, String>{'vidui': 'וידוי וי״ג מידות'};

// ── Nav anchors ───────────────────────────────────────────────────────────────
// Defines WHICH segments appear as nav list items and with what label.
// Only entries matching (segmentId + occurrence index) produce a nav item.
// Segments appear in the nav list in the order they occur in the assembled
// prayer — this list only determines which ones are included and their labels.

class PrayerSection {
  const PrayerSection(
    this.segmentId,
    this.label, {
    this.occurrence = 0,
    this.group = '',
  });
  final String segmentId;
  final String label;
  final int occurrence; // 0 = first occurrence, 1 = second, …
  // When non-empty, only the FIRST matching spec in this group creates a nav
  // entry. Use to handle mutually-exclusive anchors (e.g. psalm_030 vs hodu
  // both map to "פסוקי דזמרה" but only whichever appears first fires).
  final String group;
}

const prayerSections = <PrayerSection>[
  // ── Lifnei HaTfila ──────────────────────────────────────────────────────
  PrayerSection('modeh_ani', 'השכמת הבוקר'),
  PrayerSection('seder_tzitzit_gadol', 'עטיפת טלית'),
  PrayerSection('seder_tzitzit_gadol_em', 'עטיפת טלית'),
  PrayerSection('seder_tefillin', 'סדר הנחת תפילין'),
  PrayerSection('birkot_hashachar_header', 'ברכות השחר'),
  PrayerSection('akeidah', 'פרשת העקידה'),
  PrayerSection('korbanot_eizehu_header', 'איזהו מקומן'),
  PrayerSection('korbanot_conclusion', 'רבי ישמעאל'),
  PrayerSection('kaddish_derabanan_header', 'קדיש דרבנן'),
  // ── Pesukei DeZimra ─────────────────────────────────────────────────────
  // Ashkenaz starts with psalm_030; Sfard/EM starts with hodu.
  // group:'pezimra_start' ensures only the first one found fires.
  PrayerSection('psalm_030', 'פסוקי דזמרה', group: 'pezimra_start'),
  PrayerSection('hodu', 'פסוקי דזמרה', group: 'pezimra_start'),
  PrayerSection('baruch_sheamar', 'ברוך שאמר'),
  PrayerSection('ashrei', 'אשרי יושבי ביתך'), // 1st = pesukei dezimra
  PrayerSection('yishtabach', 'ישתבח'),
  // ── Birkot Kriat Shema ──────────────────────────────────────────────────
  PrayerSection('yotzer_or', 'יוצר אור'),
  PrayerSection('shema', 'קריאת שמע'),
  // ── Amidah (one entry for entire amidah) ────────────────────────────────
  PrayerSection('amidah_intro', 'עמידה'),
  // ── The reader's repetition (inside accordions) ─────────────────────────
  PrayerSection('kedushah', 'קדושה'),
  PrayerSection('modim_derabanan', 'מודים דרבנן'),
  PrayerSection('birkat_kohanim_bracha', 'ברכת כהנים'),
  // ── Post-amidah ─────────────────────────────────────────────────────────
  // The Selichot of each fast and nusach open with a segment of their own.
  PrayerSection('selichot_header', 'סליחות', group: 'selichot'),
  PrayerSection('selichot_gedalia_note', 'סליחות', group: 'selichot'),
  PrayerSection('selichot_shared_0', 'סליחות', group: 'selichot'),
  PrayerSection('selichot_bahab_sheni_kama_0', 'סליחות', group: 'selichot'),
  PrayerSection('selichot_gedalia_edot_mizrach_0', 'סליחות', group: 'selichot'),
  PrayerSection(
    'selichot_10_tevet_edot_mizrach_0',
    'סליחות',
    group: 'selichot',
  ),
  PrayerSection(
    'selichot_17_tammuz_edot_mizrach_0',
    'סליחות',
    group: 'selichot',
  ),
  PrayerSection('selichot_esther_edot_mizrach_0', 'סליחות', group: 'selichot'),
  PrayerSection('avinu_malkeinu', 'אבינו מלכנו'),
  PrayerSection('tachanun_header', 'תחנון'),
  // The four species come before Hallel, with the prayer of intent if said.
  PrayerSection('lulav_lshem_yichud', 'נטילת לולב', group: 'lulav'),
  PrayerSection('lulav_bracha', 'נטילת לולב', group: 'lulav'),
  // Hallel — full or half; only whichever is said fires (mutually exclusive).
  PrayerSection('hallel', 'הלל', group: 'hallel'),
  PrayerSection('hallel_half', 'הלל', group: 'hallel'),
  PrayerSection('hoshanot_day_2', 'הושענות'),
  PrayerSection('hoshanot_day_3', 'הושענות'),
  PrayerSection('hoshanot_day_4', 'הושענות'),
  PrayerSection('hoshanot_day_5', 'הושענות'),
  PrayerSection('hoshanot_day_6', 'הושענות'),
  PrayerSection('hoshanot_hoshana_rabba', 'הושענות'),
  PrayerSection('kriat_hatorah_hotzaah', 'קריאת התורה'),
  PrayerSection('megillah_brachot_lifnei', 'מגילת אסתר'),
  PrayerSection('megillah_brachot_lifnei_shnei', 'מגילת אסתר'),
  PrayerSection('ashrei', 'אשרי', occurrence: 1), // 2nd = after musaf
  // שיר של יום — exactly one day-variant fires per service.
  PrayerSection('shir_shel_yom_sunday', 'שיר של יום'),
  PrayerSection('shir_shel_yom_monday', 'שיר של יום'),
  PrayerSection('shir_shel_yom_tuesday', 'שיר של יום'),
  PrayerSection('shir_shel_yom_wednesday', 'שיר של יום'),
  PrayerSection('shir_shel_yom_thursday', 'שיר של יום'),
  PrayerSection('shir_shel_yom_friday', 'שיר של יום'),
  PrayerSection('shir_shel_yom_shabbat', 'שיר של יום'),
  // ── Sof HaTfila ─────────────────────────────────────────────────────────
  PrayerSection('musaf_header', 'מוסף'),
  PrayerSection('kedushah_musaf', 'קדושה במוסף', group: 'kedushah_musaf'),
  // Ashkenaz says the Kedushah of Shacharit at Musaf as well.
  PrayerSection(
    'kedushah',
    'קדושה במוסף',
    occurrence: 1,
    group: 'kedushah_musaf',
  ),
  PrayerSection('ein_keloheinu', 'אין כאלקינו'),
  PrayerSection('aleinu', 'עלינו לשבח'),
  PrayerSection('ladavid', 'לדוד ה׳'),
  PrayerSection('sefirat_haomer_header', 'ספירת העומר'),
];

/// Finds the matching nav spec for [id] at [occurrence], respecting group
/// exclusivity via [satisfiedGroups] (mutates it when a group fires).
PrayerSection? findPrayerSection(
  String id,
  int occurrence,
  Set<String> satisfiedGroups,
) {
  for (final spec in prayerSections) {
    if (spec.segmentId != id || spec.occurrence != occurrence) continue;
    if (spec.group.isNotEmpty && satisfiedGroups.contains(spec.group)) {
      return null; // another spec in this group already fired
    }
    if (spec.group.isNotEmpty) satisfiedGroups.add(spec.group);
    return spec;
  }
  if (occurrence == 0 && _everyPart.hasMatch(id)) {
    return PrayerSection(id, segmentLabel(id));
  }
  return null;
}

/// Books and orders each part of which is looked for by its own heading.
final _everyPart = RegExp(
  r'^(kinah|eicha|chametz|milah)_|^(hanerot_halalu|maoz_tzur|chanukah_blessings)$',
);
