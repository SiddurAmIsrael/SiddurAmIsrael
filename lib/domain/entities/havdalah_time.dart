/// When Shabbat and Yom Tov end, by the custom of the place. Outside Eretz
/// Yisrael the minutes are a minimum (see HavdalahCalculator).
enum HavdalahTime {
  /// The sun is 8.5° below the horizon: the stricter nightfall. The default.
  degrees8Point5(null),
  minutes42(42),
  minutes50(50),

  /// Rabbeinu Tam (שו״ע או״ח רס״א ב׳).
  minutes72(72);

  const HavdalahTime(this.minutesAfterSunset);

  /// Null when it is set by the depth of the sun.
  final int? minutesAfterSunset;
}
