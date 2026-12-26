import 'package:kosher_dart/kosher_dart.dart';

import 'package:siddur_am_israel_chai/domain/entities/rating_history.dart';

/// When it is right to ask for a rating: seldom, from someone who knows the
/// app, and never around prayer or on a holy day or a fast.
class RatingPolicy {
  const RatingPolicy();

  static const _daysKnown = 14;
  static const _daysUsed = 10;
  static const _afterReading = Duration(minutes: 30);
  static const _afterContact = Duration(days: 7);
  static const _betweenRequests = Duration(days: 365);
  static const _mostRequests = 2;

  bool mayAsk(
    RatingHistory history, {
    required DateTime now,
    required bool inIsrael,
  }) {
    bool within(Duration time, DateTime? since) =>
        since != null && now.difference(since) < time;

    final firstUse = history.firstUse;
    return firstUse != null &&
        !within(const Duration(days: _daysKnown), firstUse) &&
        history.daysUsed >= _daysUsed &&
        !within(_afterReading, history.lastRead) &&
        !within(_afterContact, history.lastContact) &&
        history.asked.length < _mostRequests &&
        !within(_betweenRequests, history.asked.lastOrNull) &&
        !within(_betweenRequests, history.invitationAnswered) &&
        _isOrdinaryTime(now, inIsrael);
  }

  /// Not Shabbat, Yom Tov or a fast, nor from noon on their eve.
  bool _isOrdinaryTime(DateTime now, bool inIsrael) {
    JewishCalendar day(int offset) => JewishCalendar.fromDateTime(
          DateTime(now.year, now.month, now.day + offset, 12),
        )..inIsrael = inIsrael;

    final today = day(0);
    if (today.isAssurBemelacha() || today.isTaanis()) return false;
    if (now.hour < 12) return true;
    final tomorrow = day(1);
    return !tomorrow.isAssurBemelacha() &&
        tomorrow.getYomTovIndex() != JewishCalendar.TISHA_BEAV;
  }
}
