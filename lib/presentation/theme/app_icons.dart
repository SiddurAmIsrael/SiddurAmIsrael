import 'package:flutter/widgets.dart';

/// The filled icons of the bottom menu, from the bundled `NavIcons` font
/// (Phosphor Icons and Pullo Icons, both MIT; see
/// `assets/fonts/NavIcons-LICENSE.txt`).
abstract final class AppIcons {
  static const IconData prayers = IconData(0xe900, fontFamily: 'NavIcons');
  static const IconData berachot = IconData(0xe901, fontFamily: 'NavIcons');
  static const IconData tehillim = IconData(0xe902, fontFamily: 'NavIcons');
  static const IconData calendar = IconData(0xe903, fontFamily: 'NavIcons');
  static const IconData settings = IconData(0xe904, fontFamily: 'NavIcons');
}
