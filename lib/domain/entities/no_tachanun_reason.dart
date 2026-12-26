/// Why Tachanun is not said (שו״ע או״ח קל״א ו׳–ז׳).
enum NoTachanunReason {
  erevShabbat,
  roshChodesh,
  chanukah,
  tuBishvat,
  purim,
  shushanPurim,
  purimKatan,
  shushanPurimKatan,
  nisan,
  pesachSheni,
  lagBaomer,
  sivan,
  tishaBeav,
  tuBeav,
  erevRoshHashanah,
  roshHashanah,
  erevYomKippur,
  yomKippur,
  afterYomKippur,
  endOfTishrei,
  cholHamoed,
  yomTov,
  isruChag;

  /// The day flag that carries the reason to the prayer screen.
  String get flag => 'no_tachanun_$name';

  /// The reason among [flags], or null when none was given.
  static NoTachanunReason? among(Iterable<String> flags) {
    final all = flags.toSet();
    for (final reason in values) {
      if (all.contains(reason.flag)) return reason;
    }
    return null;
  }
}
