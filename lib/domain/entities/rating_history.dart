/// What is remembered on the device to decide when to ask for a rating.
class RatingHistory {
  const RatingHistory({
    this.firstUse,
    this.lastUse,
    this.daysUsed = 0,
    this.lastRead,
    this.lastContact,
    this.asked = const [],
    this.invitationAnswered,
  });

  factory RatingHistory.fromJson(Map<String, dynamic> json) {
    DateTime? time(String key) =>
        DateTime.tryParse(json[key] as String? ?? '');
    return RatingHistory(
      firstUse: time('firstUse'),
      lastUse: time('lastUse'),
      daysUsed: json['daysUsed'] as int? ?? 0,
      lastRead: time('lastRead'),
      lastContact: time('lastContact'),
      asked: [
        for (final t in json['asked'] as List<dynamic>? ?? const [])
          DateTime.parse(t as String),
      ],
      invitationAnswered: time('invitationAnswered'),
    );
  }

  final DateTime? firstUse;
  final DateTime? lastUse;

  /// On how many different days the app was used.
  final int daysUsed;

  /// When a prayer, a blessing or Tehillim was last read.
  final DateTime? lastRead;

  /// When the user last wrote to us.
  final DateTime? lastContact;

  /// When a rating was asked for.
  final List<DateTime> asked;

  /// When the invitation in the settings was accepted or closed. The store does
  /// not tell whether a rating was given.
  final DateTime? invitationAnswered;

  Map<String, dynamic> toJson() => {
        'firstUse': firstUse?.toIso8601String(),
        'lastUse': lastUse?.toIso8601String(),
        'daysUsed': daysUsed,
        'lastRead': lastRead?.toIso8601String(),
        'lastContact': lastContact?.toIso8601String(),
        'asked': [for (final t in asked) t.toIso8601String()],
        'invitationAnswered': invitationAnswered?.toIso8601String(),
      };

  RatingHistory used(DateTime now) {
    final last = lastUse;
    final isSameDay = last != null &&
        last.year == now.year &&
        last.month == now.month &&
        last.day == now.day;
    return _copy(
      firstUse: firstUse ?? now,
      lastUse: now,
      daysUsed: isSameDay ? daysUsed : daysUsed + 1,
    );
  }

  RatingHistory read(DateTime now) => _copy(lastRead: now);

  RatingHistory contacted(DateTime now) => _copy(lastContact: now);

  RatingHistory askedAt(DateTime now) => _copy(asked: [...asked, now]);

  RatingHistory answered(DateTime now) => _copy(invitationAnswered: now);

  RatingHistory _copy({
    DateTime? firstUse,
    DateTime? lastUse,
    int? daysUsed,
    DateTime? lastRead,
    DateTime? lastContact,
    List<DateTime>? asked,
    DateTime? invitationAnswered,
  }) =>
      RatingHistory(
        firstUse: firstUse ?? this.firstUse,
        lastUse: lastUse ?? this.lastUse,
        daysUsed: daysUsed ?? this.daysUsed,
        lastRead: lastRead ?? this.lastRead,
        lastContact: lastContact ?? this.lastContact,
        asked: asked ?? this.asked,
        invitationAnswered: invitationAnswered ?? this.invitationAnswered,
      );
}
