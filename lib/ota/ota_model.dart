class LocalVersion {
  final String versionName;
  final int buildNumber;
  final String packageName;

  const LocalVersion({
    required this.versionName,
    required this.buildNumber,
    required this.packageName,
  });
}

class RemoteVersion {
  final String versionName;
  final int buildNumber;
  final int minBuildNumber;

  const RemoteVersion({
    required this.versionName,
    required this.buildNumber,
    required this.minBuildNumber,
  });

  factory RemoteVersion.fromJson(Map<String, dynamic> json) {
    final versionName = json['version'];
    final buildNumber = json['build_number'];
    final minBuildNumber = json['min_build_number'];

    if (versionName is! String ||
        versionName.trim().isEmpty ||
        buildNumber is! int ||
        minBuildNumber is! int ||
        buildNumber <= 0 ||
        minBuildNumber <= 0 ||
        minBuildNumber > buildNumber) {
      throw const FormatException('Invalid remote version');
    }

    return RemoteVersion(
      versionName: versionName,
      buildNumber: buildNumber,
      minBuildNumber: minBuildNumber,
    );
  }
}

enum OtaUpdateResult {
  upToDate,
  updateAvailable,
  forceUpdate,
  localNewer,
}

enum OtaState {
  idle,
  checking,
  upToDate,
  updateAvailable,
  downloading,
  verifying,
  installing,
  installRequested,
  cancelled,
  error,
}

class OtaCheckResult {
  final LocalVersion local;
  final RemoteVersion remote;
  final OtaUpdateResult result;

  const OtaCheckResult({
    required this.local,
    required this.remote,
    required this.result,
  });
}