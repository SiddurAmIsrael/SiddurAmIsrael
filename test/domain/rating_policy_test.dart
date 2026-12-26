import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:siddur_am_israel_chai/domain/entities/rating_history.dart';
import 'package:siddur_am_israel_chai/domain/services/rating_policy.dart';

void main() {
  final now = DateTime(2027, 1, 12, 10); // an ordinary Tuesday

  RatingHistory history({
    int knownFor = 14,
    int daysUsed = 10,
    DateTime? lastRead,
    DateTime? lastContact,
    List<DateTime> asked = const [],
    DateTime? at,
  }) =>
      RatingHistory(
        firstUse: (at ?? now).subtract(Duration(days: knownFor)),
        lastUse: at ?? now,
        daysUsed: daysUsed,
        lastRead: lastRead,
        lastContact: lastContact,
        asked: asked,
      );

  bool may(RatingHistory h, {DateTime? at, bool inIsrael = true}) =>
      const RatingPolicy().mayAsk(h, now: at ?? now, inIsrael: inIsrael);

  test('only someone who knows the app is asked', () {
    expect(may(history()), isTrue);
    expect(may(const RatingHistory()), isFalse);
    expect(may(history(knownFor: 13)), isFalse);
    expect(may(history(daysUsed: 9)), isFalse);
  });

  test('not within half an hour of a prayer', () {
    DateTime ago(int minutes) => now.subtract(Duration(minutes: minutes));
    expect(may(history(lastRead: ago(29))), isFalse);
    expect(may(history(lastRead: ago(30))), isTrue);
  });

  test('not in the week after writing to us', () {
    DateTime ago(int days) => now.subtract(Duration(days: days));
    expect(may(history(lastContact: ago(6))), isFalse);
    expect(may(history(lastContact: ago(7))), isTrue);
  });

  test('once a year, twice in all', () {
    DateTime ago(int days) => now.subtract(Duration(days: days));
    expect(may(history(asked: [ago(364)])), isFalse);
    expect(may(history(asked: [ago(365)])), isTrue);
    expect(may(history(asked: [ago(900), ago(500)])), isFalse);
  });

  group('the day', () {
    bool on(DateTime at, {bool inIsrael = true}) =>
        may(history(at: at), at: at, inIsrael: inIsrael);

    test('Shabbat and its eve from noon', () {
      expect(on(DateTime(2027, 1, 15, 11, 59)), isTrue);
      expect(on(DateTime(2027, 1, 15, 12)), isFalse);
      expect(on(DateTime(2027, 1, 16, 10)), isFalse);
      expect(on(DateTime(2027, 1, 16, 21)), isFalse);
      expect(on(DateTime(2027, 1, 17, 10)), isTrue);
    });

    test('Yom Tov, by the custom of the place', () {
      final secondDay = DateTime(2027, 4, 23, 10); // 16 Nisan, a Friday
      expect(on(DateTime(2027, 4, 21, 13)), isFalse); // erev Pesach
      expect(on(DateTime(2027, 4, 22, 10)), isFalse);
      expect(on(secondDay), isTrue);
      expect(on(secondDay, inIsrael: false), isFalse);
    });

    test('fasts, and the eve of Tisha BeAv', () {
      expect(on(DateTime(2026, 12, 20, 10)), isFalse); // 10 Tevet
      expect(on(DateTime(2027, 8, 11, 13)), isFalse); // erev Tisha BeAv
      expect(on(DateTime(2027, 8, 12, 10)), isFalse); // Tisha BeAv
    });
  });

  test('days are counted once, and the history survives saving', () {
    var h = const RatingHistory()
        .used(DateTime(2027, 1, 1, 8))
        .used(DateTime(2027, 1, 1, 20))
        .used(DateTime(2027, 1, 2, 8))
        .read(now)
        .contacted(now)
        .askedAt(now);
    h = RatingHistory.fromJson(
      jsonDecode(jsonEncode(h.toJson())) as Map<String, dynamic>,
    );
    expect(h.daysUsed, 2);
    expect(h.firstUse, DateTime(2027, 1, 1, 8));
    expect((h.lastRead, h.lastContact), (now, now));
    expect(h.asked, [now]);
  });
}
