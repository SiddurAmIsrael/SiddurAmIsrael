import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';

/// The app's widgets on the phone's home and lock screens.
abstract class IZmanimWidget {
  /// Gives the widgets what to show in the coming days; they move from one
  /// time to the next by themselves.
  Future<void> update(WidgetContent content);

  /// The widgets tapped, the one that started the app included.
  Stream<WidgetTarget> get taps;
}
