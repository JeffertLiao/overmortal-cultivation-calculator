import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/foundation.dart';

import 'ota_config.dart';
import 'ota_model.dart';

class OtaVersion {
  static Future<LocalVersion> getLocalVersion() async {
    final info = await PackageInfo.fromPlatform();

    // Debug Start
    debugPrint('[OTA][Raw] Version: "${info.version}"');
    debugPrint('[OTA][Raw] BuildNumber: "${info.buildNumber}"');
    debugPrint('[OTA][Raw] PackageName: "${info.packageName}"');
    // Debug End

    return LocalVersion(
      versionName: info.version,
      buildNumber: int.parse(info.buildNumber),
      packageName: info.packageName,
    );
  }

  static Future<RemoteVersion> getRemoteVersion() async {
    final response = await http
        .get(Uri.parse(OtaConfig.versionUrl))
        .timeout(OtaConfig.requestTimeout);

    if (response.statusCode != 200) {
      throw Exception(
        'Failed to get remote version: ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body);

    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid JSON format');
    }

    return RemoteVersion.fromJson(json);
  }

  static OtaUpdateResult compareVersion(
    LocalVersion local,
    RemoteVersion remote,
  ) {
    // Check minimum supported version
    if (local.buildNumber < remote.minBuildNumber) {
      return OtaUpdateResult.forceUpdate;
    }

    // Check available update
    if (local.buildNumber < remote.buildNumber) {
      return OtaUpdateResult.updateAvailable;
    }

    // Check latest version
    if (local.buildNumber == remote.buildNumber) {
      return OtaUpdateResult.upToDate;
    }

    // Local version is newer than remote
    return OtaUpdateResult.localNewer;
  }

  static Future<OtaCheckResult> checkUpdate() async {
    final local = await getLocalVersion();
    final remote = await getRemoteVersion();

    final result = compareVersion(local, remote);

    return OtaCheckResult(
      local: local,
      remote: remote,
      result: result,
    );
  }
}