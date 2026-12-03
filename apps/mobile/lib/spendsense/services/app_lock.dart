import 'package:local_auth/local_auth.dart';

/// Fingerprint / face / phone PIN check. Abstract so tests can fake it.
abstract class DeviceAuth {
  /// True when the phone has a fingerprint, face or screen lock set up.
  Future<bool> available();

  /// Shows the system prompt. True when the user unlocked.
  Future<bool> authenticate(String reason);
}

class LocalDeviceAuth implements DeviceAuth {
  final LocalAuthentication _auth = LocalAuthentication();

  @override
  Future<bool> available() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    try {
      // biometricOnly: false → the phone PIN/pattern works when the finger fails.
      return await _auth.authenticate(localizedReason: reason, persistAcrossBackgrounding: true);
    } catch (_) {
      return false;
    }
  }
}

/// When the app should lock again after going to the background.
class AppLockPolicy {
  AppLockPolicy._();

  static const defaultAfterSec = 60;

  /// [awaySince] = when the app went to the background.
  static bool shouldLock({
    required bool enabled,
    required DateTime? awaySince,
    required DateTime now,
    int afterSec = defaultAfterSec,
  }) {
    if (!enabled || awaySince == null) return false;
    return now.difference(awaySince).inSeconds >= afterSec;
  }

  static String label(int sec) => switch (sec) {
    0 => 'Immediately',
    < 60 => '$sec seconds',
    60 => '1 minute',
    _ => '${sec ~/ 60} minutes',
  };
}
