import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'package:siddur_am_israel_chai/domain/services/i_zmanim_widget.dart';
import 'package:siddur_am_israel_chai/domain/services/widget_schedule.dart';

/// Hands the times to the native widgets: `ZmanimWidgetProvider` on Android
/// and the `ZmanimWidget` extension on iOS. The keys are shared with them.
class ZmanimWidget implements IZmanimWidget {
  const ZmanimWidget();

  static const _appGroup = 'group.com.sidduramisrael.app';
  static const _name = 'ZmanimWidget';
  static const _androidName = 'ZmanimWidgetProvider';

  @override
  Future<void> update(List<WidgetZman> zmanim, {required String place}) async {
    try {
      await HomeWidget.setAppGroupId(_appGroup);
      await HomeWidget.saveWidgetData<String>('place', place);
      await HomeWidget.saveWidgetData<String>(
        'zmanim',
        jsonEncode([
          for (final z in zmanim)
            {'label': z.label, 'time': z.time.millisecondsSinceEpoch},
        ]),
      );
      await HomeWidget.updateWidget(iOSName: _name, androidName: _androidName);
      if (defaultTargetPlatform == TargetPlatform.android) {
        await HomeWidget.scheduleWidgetUpdates(
          [for (final z in zmanim) z.time],
          androidName: _androidName,
        );
      }
    } on PlatformException catch (e) {
      // An iOS build without the extension has no shared storage.
      debugPrint('The home-screen widget was not updated: $e');
    }
  }
}
