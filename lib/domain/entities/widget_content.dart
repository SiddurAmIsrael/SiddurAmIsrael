/// A named time shown on the home-screen widgets.
class WidgetZman {
  const WidgetZman(this.label, this.time);

  final String label;
  final DateTime time;
}

/// A Shabbat, a Yom Tov, or several of them in a row.
class WidgetHolyDay {
  const WidgetHolyDay({
    required this.title,
    required this.date,
    required this.times,
    required this.main,
    required this.end,
  });

  /// Such as "שבת ויחי" or "ראש השנה".
  final String title;

  /// The Hebrew date of the first day, such as "ט״ז בטבת".
  final String date;

  /// Everything the wide widget shows, in order.
  final List<WidgetZman> times;

  /// Candle lighting and the end, for the small widget.
  final List<WidgetZman> main;

  /// When it is over by all opinions shown, and the next one takes its place.
  final DateTime end;
}

/// A Hebrew day, from nightfall to nightfall.
class WidgetDay {
  const WidgetDay({
    required this.start,
    required this.weekday,
    required this.date,
    required this.year,
    required this.changes,
    this.parsha,
    this.special,
  });

  final DateTime start;
  final String weekday;

  /// Such as "א׳ באדר".
  final String date;
  final String year;

  /// The parsha of the coming Shabbat; null when a festival takes its place.
  final String? parsha;

  /// Such as "ראש חודש".
  final String? special;

  /// What differs in the day's prayers, such as "יעלה ויבוא".
  final List<String> changes;
}

/// All that the home-screen widgets need while the app is not opened.
class WidgetContent {
  const WidgetContent({
    required this.place,
    required this.zmanim,
    this.timeZone,
    required this.holyDays,
    required this.days,
  });

  final String place;

  /// The zone whose clock the times are shown on; null for that of the phone.
  final String? timeZone;
  final List<WidgetZman> zmanim;
  final List<WidgetHolyDay> holyDays;
  final List<WidgetDay> days;
}

/// The screen a widget opens.
enum WidgetTarget { zmanim, calendar }
