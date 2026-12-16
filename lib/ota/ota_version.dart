import 'package:package_info_plus/package_info_plus.dart';
import 'ota_model.dart';

class OtaVersion {
  static Future<LocalVersion> getLocalVersion() async {
    final info = await PackageInfo.fromPlatform();

    return LocalVersion(
      versionName: info.version,
      buildNumber: int.parse(info.buildNumber),
      packageName: info.packageName,
    );
  }
}