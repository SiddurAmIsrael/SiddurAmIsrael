import 'package:siddur_am_israel_chai/domain/entities/rating_history.dart';

/// Keeps the [RatingHistory] on the device.
abstract interface class IRatingRepository {
  RatingHistory load();
  Future<void> save(RatingHistory history);
}
