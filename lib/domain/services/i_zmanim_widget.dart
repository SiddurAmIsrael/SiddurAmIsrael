import 'package:siddur_am_israel_chai/domain/services/widget_schedule.dart';

/// The app's widget on the phone's home screen.
abstract class IZmanimWidget {
  /// Gives the widget its times for the coming days; it moves from one to the
  /// next by itself.
  Future<void> update(List<WidgetZman> zmanim, {required String place});
}
