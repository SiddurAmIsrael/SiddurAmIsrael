import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:siddur_am_israel_chai/domain/entities/rating_history.dart';
import 'package:siddur_am_israel_chai/domain/repositories/i_rating_repository.dart';

class RatingRepositoryImpl implements IRatingRepository {
  const RatingRepositoryImpl(this._prefs);

  final SharedPreferences _prefs;

  static const _key = 'v1.rating.history';

  @override
  RatingHistory load() {
    final saved = _prefs.getString(_key);
    if (saved == null) return const RatingHistory();
    try {
      return RatingHistory.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } on Object {
      return const RatingHistory(); // unreadable: start counting again
    }
  }

  @override
  Future<void> save(RatingHistory history) =>
      _prefs.setString(_key, jsonEncode(history.toJson()));
}
