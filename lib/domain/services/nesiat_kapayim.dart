/// Whether the kohanim bless the congregation in the weekday prayers.
abstract final class NesiatKapayim {
  /// Outside Israel, Ashkenaz and Sfard do so only at Musaf of Yom Tov
  /// (רמ״א או״ח קכ״ח מ״ד), which this siddur does not include.
  static bool isWeekdayCustom({
    required String nusach,
    required bool isInIsrael,
  }) =>
      isInIsrael || nusach == 'edot_mizrach';
}
