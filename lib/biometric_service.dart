import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';

class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> authenticate() async {
    try {
      final isSupported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;

      debugPrint("isDeviceSupported: $isSupported");
      debugPrint("canCheckBiometrics: $canCheck");

      if (!isSupported) return false;

      final result = await _auth.authenticate(
        localizedReason: 'Authenticate to continue',
        options: const AuthenticationOptions(
          biometricOnly: false, // 🔥 CRITICAL FIX
          stickyAuth: true,
          useErrorDialogs: true,
        ),
      );

      debugPrint("Auth result: $result");
      return result;
    } on PlatformException catch (e) {
      debugPrint("Biometric error: ${e.code} | ${e.message}");
      return false;
    }
  }
}
