import 'package:flutter_test/flutter_test.dart';

import 'package:overmortal_cultivation_calculator/ota/ota_model.dart';
import 'package:overmortal_cultivation_calculator/ota/ota_version.dart';

void main() {
  group('OTA Version Comparison', () {
    OtaUpdateResult compare({
      required int localBuild,
      required int remoteBuild,
      required int minBuild,
    }) {
      final local = LocalVersion(
        versionName: '1.0.0',
        buildNumber: localBuild,
        packageName: 'test.package',
      );

      final remote = RemoteVersion(
        versionName: '1.1.0',
        buildNumber: remoteBuild,
        minBuildNumber: minBuild,
      );

      return OtaVersion.compareVersion(local, remote);
    }

    test('Update available', () {
      expect(
        compare(
          localBuild: 17,
          remoteBuild: 100,
          minBuild: 1,
        ),
        OtaUpdateResult.updateAvailable,
      );
    });

    test('Up to date', () {
      expect(
        compare(
          localBuild: 100,
          remoteBuild: 100,
          minBuild: 1,
        ),
        OtaUpdateResult.upToDate,
      );
    });

    test('Local version is newer', () {
      expect(
        compare(
          localBuild: 101,
          remoteBuild: 100,
          minBuild: 1,
        ),
        OtaUpdateResult.localNewer,
      );
    });

    test('Force update required', () {
      expect(
        compare(
          localBuild: 17,
          remoteBuild: 100,
          minBuild: 20,
        ),
        OtaUpdateResult.forceUpdate,
      );
    });

    test('Local equals minimum build', () {
      expect(
        compare(
          localBuild: 20,
          remoteBuild: 100,
          minBuild: 20,
        ),
        OtaUpdateResult.updateAvailable,
      );
    });

    test('Local is one below minimum build', () {
      expect(
        compare(
          localBuild: 19,
          remoteBuild: 100,
          minBuild: 20,
        ),
        OtaUpdateResult.forceUpdate,
      );
    });

    test('All build numbers are equal', () {
      expect(
        compare(
          localBuild: 100,
          remoteBuild: 100,
          minBuild: 100,
        ),
        OtaUpdateResult.upToDate,
      );
    });
  });
}