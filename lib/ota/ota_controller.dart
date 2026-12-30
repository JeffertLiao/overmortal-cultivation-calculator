import 'package:flutter/foundation.dart';

import 'ota_model.dart';
import 'ota_version.dart';

typedef OtaVersionChecker = Future<OtaCheckResult> Function();

class OtaController extends ChangeNotifier {

  static const Map<OtaState, Set<OtaState>>
    _allowedTransitions = {
      OtaState.idle: {
        OtaState.checking,
      },

      OtaState.checking: {
        OtaState.upToDate,
        OtaState.updateAvailable,
        OtaState.error,
      },

      OtaState.upToDate: {
        OtaState.idle,
        OtaState.checking,
      },

      OtaState.updateAvailable: {
        OtaState.idle,
        OtaState.checking,
      },

      OtaState.error: {
        OtaState.idle,
        OtaState.checking,
      },
    };

  OtaState _state = OtaState.idle;
  bool _canTransition(OtaState newState) {
    return _allowedTransitions[_state]
            ?.contains(newState) ??
        false;
  }

  OtaCheckResult? _checkResult;
  String? _errorMessage;
  bool _disposed = false;

  // Public getters
  OtaState get state => _state;
  OtaCheckResult? get checkResult => _checkResult;
  String? get errorMessage => _errorMessage;

  bool get isBusy =>
      _state == OtaState.checking ||
      _state == OtaState.downloading ||
      _state == OtaState.verifying ||
      _state == OtaState.installing;

  final OtaVersionChecker _versionChecker;

  OtaController({
    OtaVersionChecker? versionChecker,
  }) : _versionChecker = versionChecker ?? OtaVersion.checkUpdate;

  // State management
  void _setState(OtaState newState) {
    if (_disposed || _state == newState) {
      return;
    }

    // State Transition Guard
    if (!_canTransition(newState)) {
      throw StateError(
        '[OTA] Invalid state transition: '
        '${_state.name} -> ${newState.name}',
      );
    }

    debugPrint(
      '[OTA][State] ${_state.name} -> ${newState.name}',
    );

    _state = newState;

    notifyListeners();
  }

  // Check update
  Future<void> checkUpdate() async {
    if (_disposed || isBusy) {
      return;
    }

    _errorMessage = null;
    _checkResult = null;

    _setState(OtaState.checking);

    try {
      final result = await _versionChecker();

      if (_disposed) {
        return;
      }

      _checkResult = result;

      switch (result.result) {
        case OtaUpdateResult.upToDate:
        case OtaUpdateResult.localNewer:
          _setState(OtaState.upToDate);
          break;

        case OtaUpdateResult.updateAvailable:
        case OtaUpdateResult.forceUpdate:
          _setState(OtaState.updateAvailable);
          break;
      }
    } catch (e, stackTrace) {

      if (_disposed) {
        return;
      }
      debugPrint('[OTA][Error] ${e.runtimeType}');
      debugPrint('[OTA][Message] $e');
      debugPrint('[OTA][StackTrace] $stackTrace');

      // 保留原本的 error 狀態處理
      _errorMessage = e.toString();

      _setState(OtaState.error);
    }
  }

  // Reset controller
  void reset() {
    if (_disposed || isBusy) {
      return;
    }

    _checkResult = null;
    _errorMessage = null;

    _setState(OtaState.idle);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}