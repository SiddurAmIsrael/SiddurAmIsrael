import 'package:package_info_plus/package_info_plus.dart';

import 'package:siddur_am_israel_chai/domain/services/i_app_info.dart';

class AppInfo implements IAppInfo {
  const AppInfo();

  @override
  Future<String?> version() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version} (${info.buildNumber})';
    } on Exception {
      return null;
    }
  }
}
