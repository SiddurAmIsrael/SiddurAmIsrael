/// What the app can remind about.
enum ReminderKind {
  sofZmanShma,
  mincha,
  candleLighting,
  sefiratHaomer,
  kiddushLevana,
  yahrzeit,
}

/// The reader's choices. Everything is off until asked for.
class ReminderSettings {
  const ReminderSettings({
    this.enabled = const {},
    this.leadMinutes = defaultLead,
  });

  static const defaultLead = 30;
  static const leadChoices = [10, 15, 30, 45, 60];

  final Set<ReminderKind> enabled;

  /// How long before the time itself. Night reminders come at their time.
  final int leadMinutes;
}

/// One reminder, not yet put into words.
class Reminder {
  const Reminder(
    this.kind,
    this.at, {
    this.deadline,
    this.isSpecial = false,
    this.name,
  });

  final ReminderKind kind;

  /// When it appears.
  final DateTime at;

  /// The time it is about, for those that have one.
  final DateTime? deadline;

  /// ספירת העומר: sent before Shabbat for the coming night.
  /// ברכת הלבנה: this is the last night.
  /// יארצייט: the candle can be lit now, as the holy day is over.
  final bool isSpecial;

  /// Whose yahrzeit it is.
  final String? name;
}

/// A reminder in the reader's language, ready to be shown.
class Notice {
  const Notice({required this.at, required this.title, required this.body});

  final DateTime at;
  final String title;
  final String body;
}
