import 'package:flutter/services.dart';
import 'package:siddur_am_israel_chai/domain/services/i_screen_awake.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class ScreenAwake implements IScreenAwake {
  const ScreenAwake();

  @override
  Future<void> keepOn(bool isOn) async {
    try {
      await WakelockPlus.toggle(enable: isOn);
    } on PlatformException {
      // The screen then turns off as usual; the prayer itself is unaffected.
    }
  }
}
