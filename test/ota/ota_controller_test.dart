import 'package:flutter_test/flutter_test.dart';

import 'package:overmortal_cultivation_calculator/ota/ota_controller.dart';
import 'package:overmortal_cultivation_calculator/ota/ota_model.dart';

import 'dart:async';

OtaCheckResult createCheckResult({
  int localBuild = 17,
  int remoteBuild = 100,
  int minBuild = 1,
  OtaUpdateResult result =
      OtaUpdateResult.updateAvailable,
}) {
  return OtaCheckResult(
    local: LocalVersion(
      versionName: '1.0.0',
      buildNumber: localBuild,
      packageName: 'test.package',
    ),
    remote: RemoteVersion(
      versionName: '1.1.0',
      buildNumber: remoteBuild,
      minBuildNumber: minBuild,
    ),
    result: result,
  );
}

void main() {

  const expectedStates = {
    OtaUpdateResult.upToDate:
        OtaState.upToDate,

    OtaUpdateResult.localNewer:
        OtaState.upToDate,

    OtaUpdateResult.forceUpdate:
        OtaState.updateAvailable,
  };

  for (final entry in expectedStates.entries) {
    test('${entry.key.name} state transition', () async {
      final controller = OtaController(
        versionChecker: () async {
          return createCheckResult(
            result: entry.key,
          );
        },
      );

      addTearDown(controller.dispose);

      await controller.checkUpdate();

      expect(controller.state, entry.value);

      expect(
        controller.checkResult?.result,
        entry.key,
      );

      expect(controller.isBusy, isFalse);
    });
  }
  test('Update available state transition', () async {
    final controller = OtaController(
      versionChecker: () async {
        return OtaCheckResult(
          local: const LocalVersion(
            versionName: '1.0.0',
            buildNumber: 17,
            packageName: 'test.package',
          ),
          remote: RemoteVersion(
            versionName: '1.1.0',
            buildNumber: 100,
            minBuildNumber: 1,
          ),
          result: OtaUpdateResult.updateAvailable,
        );
      },
    );

    addTearDown(controller.dispose);

    final states = <OtaState>[];

    controller.addListener(() {
      states.add(controller.state);
    });

    expect(controller.state, OtaState.idle);

    await controller.checkUpdate();

    expect(
      controller.state,
      OtaState.updateAvailable,
    );

    expect(
      states,
      [
        OtaState.checking,
        OtaState.updateAvailable,
      ],
    );
  });

  test('Duplicate check requests are ignored', () async {
    final completer = Completer<OtaCheckResult>();

    int requestCount = 0;

    final controller = OtaController(
      versionChecker: () {
        requestCount++;
        return completer.future;
      },
    );

    addTearDown(controller.dispose);

    // First request
    final firstRequest = controller.checkUpdate();

    expect(controller.state, OtaState.checking);
    expect(controller.isBusy, isTrue);
    expect(requestCount, 1);

    // Duplicate requests
    await controller.checkUpdate();
    await controller.checkUpdate();
    await controller.checkUpdate();

    // Only one request should be executed
    expect(requestCount, 1);
    expect(controller.state, OtaState.checking);

    // Simulate server response
    completer.complete(createCheckResult());

    await firstRequest;

    expect(controller.state, OtaState.updateAvailable);
    expect(controller.isBusy, isFalse);
    expect(requestCount, 1);
  });

  test('Controller can recover from error', () async {
    int requestCount = 0;

    final controller = OtaController(
      versionChecker: () async {
        requestCount++;

        if (requestCount == 1) {
          throw Exception('Simulated network error');
        }

        return createCheckResult();
      },
    );

    addTearDown(controller.dispose);

    final states = <OtaState>[];

    controller.addListener(() {
      states.add(controller.state);
    });

    // First request: failed
    await controller.checkUpdate();

    expect(controller.state, OtaState.error);
    expect(controller.errorMessage, isNotNull);
    expect(controller.checkResult, isNull);
    expect(controller.isBusy, isFalse);

    // Second request: successful
    await controller.checkUpdate();

    expect(controller.state, OtaState.updateAvailable);
    expect(controller.errorMessage, isNull);
    expect(controller.checkResult, isNotNull);
    expect(requestCount, 2);

    expect(states, [
      OtaState.checking,
      OtaState.error,
      OtaState.checking,
      OtaState.updateAvailable,
    ]);
  });

  test('Reset clears check result', () async {
    final controller = OtaController(
      versionChecker: () async => createCheckResult(),
    );

    addTearDown(controller.dispose);

    await controller.checkUpdate();

    expect(controller.state, OtaState.updateAvailable);
    expect(controller.checkResult, isNotNull);

    controller.reset();

    expect(controller.state, OtaState.idle);
    expect(controller.checkResult, isNull);
    expect(controller.errorMessage, isNull);
    expect(controller.isBusy, isFalse);
  });

  test('Reset clears error message', () async {
    final controller = OtaController(
      versionChecker: () async {
        throw Exception('Simulated error');
      },
    );

    addTearDown(controller.dispose);

    await controller.checkUpdate();

    expect(controller.state, OtaState.error);
    expect(controller.errorMessage, isNotNull);

    controller.reset();

    expect(controller.state, OtaState.idle);
    expect(controller.errorMessage, isNull);
    expect(controller.checkResult, isNull);
  });

  test('Reset is ignored while checking', () async {
    final completer = Completer<OtaCheckResult>();

    final controller = OtaController(
      versionChecker: () => completer.future,
    );

    addTearDown(controller.dispose);

    final request = controller.checkUpdate();

    expect(controller.state, OtaState.checking);

    controller.reset();

    // Reset should be ignored
    expect(controller.state, OtaState.checking);
    expect(controller.isBusy, isTrue);

    completer.complete(createCheckResult());

    await request;

    expect(controller.state, OtaState.updateAvailable);
  });

  test('Dispose while checking ignores response', () async {
    final completer = Completer<OtaCheckResult>();

    final controller = OtaController(
      versionChecker: () => completer.future,
    );

    final states = <OtaState>[];

    controller.addListener(() {
      states.add(controller.state);
    });

    final request = controller.checkUpdate();

    expect(controller.state, OtaState.checking);

    // Dispose before server response
    controller.dispose();

    // Server responds after dispose
    completer.complete(createCheckResult());

    await request;

    // No additional state notification
    expect(states, [
      OtaState.checking,
    ]);

    expect(controller.checkResult, isNull);
  });

  test('Dispose while checking ignores error', () async {
    final completer = Completer<OtaCheckResult>();

    final controller = OtaController(
      versionChecker: () => completer.future,
    );

    final states = <OtaState>[];

    controller.addListener(() {
      states.add(controller.state);
    });

    final request = controller.checkUpdate();

    expect(controller.state, OtaState.checking);

    controller.dispose();

    completer.completeError(
      Exception('Simulated network error'),
    );

    await request;

    expect(states, [
      OtaState.checking,
    ]);

    expect(controller.errorMessage, isNull);
  });
}