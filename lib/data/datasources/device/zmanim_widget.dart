import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'package:siddur_am_israel_chai/domain/entities/widget_content.dart';
import 'package:siddur_am_israel_chai/domain/services/i_zmanim_widget.dart';

/// Hands the content to the native widgets: `ZmanimWidgetProvider` on Android
/// and the `ZmanimWidget` extension on iOS. The keys are shared with them.
class ZmanimWidget implements IZmanimWidget {
  const ZmanimWidget();

  static const _appGroup = 'group.com.sidduramisrael.app';
  static const _iosNames = ['ZmanimWidget', 'ShabbatWidget', 'TodayWidget'];
  static const _androidName = 'ZmanimWidgetProvider';

  @override
  Future<void> update(WidgetContent content) async {
    final isAndroid = defaultTargetPlatform == TargetPlatform.android;
    try {
      await HomeWidget.setAppGroupId(_appGroup);
      await HomeWidget.saveWidgetData<String>('place', content.place);
      await HomeWidget.saveWidgetData<String>('timeZone', content.timeZone);
      await HomeWidget.saveWidgetData<String>(
          'zmanim', jsonEncode(_times(content.zmanim)));
      if (isAndroid) {
        await HomeWidget.updateWidget(androidName: _androidName);
        await HomeWidget.scheduleWidgetUpdates(
          [for (final z in content.zmanim) z.time],
          androidName: _androidName,
        );
        return;
      }
      await HomeWidget.saveWidgetData<String>(
          'holyDays', jsonEncode(content.holyDays.map(_holyDay).toList()));
      await HomeWidget.saveWidgetData<String>(
          'days', jsonEncode(content.days.map(_day).toList()));
      for (final name in _iosNames) {
        await HomeWidget.updateWidget(iOSName: name);
      }
    } on PlatformException catch (e) {
      // An iOS build without the extension has no shared storage.
      debugPrint('The home-screen widget was not updated: $e');
    }
  }

  /// The widgets open `siddur://<target>?homeWidget`.
  @override
  Stream<WidgetTarget> get taps => HomeWidget.launches(
        (uri) => WidgetTarget.values.asNameMap()[uri.host],
      );

  static List<Map<String, Object>> _times(List<WidgetZman> times) => [
        for (final z in times)
          {'label': z.label, 'time': z.time.millisecondsSinceEpoch},
      ];

  static Map<String, Object> _holyDay(WidgetHolyDay d) => {
        'title': d.title,
        'date': d.date,
        'main': _times(d.main),
        'times': _times(d.times),
        'end': d.end.millisecondsSinceEpoch,
      };

  static Map<String, Object?> _day(WidgetDay d) => {
        'start': d.start.millisecondsSinceEpoch,
        'weekday': d.weekday,
        'date': d.date,
        'year': d.year,
        'parsha': d.parsha,
        'special': d.special,
        'changes': d.changes,
      };
}
