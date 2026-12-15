import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../config/app_config.dart';
import '../network/api_exception.dart';

/// UC004 Quick Login.
///
/// Biometric / device-PIN verification is delegated to the OS (BR04, ASM03);
/// the app only receives success or failure and never stores biometric data (BR05).
///
/// The backend binds Quick Login to a device key pair (ES256): the app
/// registers a public key, then signs a server challenge after the user passes
/// the OS prompt. Key handling sits behind [DeviceKeyService].
class QuickLoginService {
  QuickLoginService({LocalAuthentication? auth, DeviceKeyService? keys})
      : _auth = auth ?? LocalAuthentication(),
        keys = keys ?? (AppConfig.useMock ? MockDeviceKeyService() : UnimplementedDeviceKeyService());

  final LocalAuthentication _auth;
  final DeviceKeyService keys;

  // local_auth has no web implementation (its calls throw MissingPluginException),
  // so Quick Login is simply unavailable on web. kIsWeb is a compile-time constant:
  // these checks are compiled out of Android builds.
  Future<bool> isSupported() async {
    if (kIsWeb) return false;
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } on PlatformException {
      return false;
    }
  }

  Future<List<BiometricType>> availableTypes() async {
    if (kIsWeb) return const [];
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException {
      return const [];
    }
  }

  /// Shows the OS prompt (biometric with device PIN fallback).
  /// Throws ERR007 on failure; returns false when the user cancels (ALT001).
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(stickyAuth: true, biometricOnly: false),
      );
    } on PlatformException catch (e) {
      if (e.code == 'LockedOut' || e.code == 'PermanentlyLockedOut') {
        throw const AppException('err.locked'); // EX002
      }
      throw const AppException('ERR007');
    }
  }
}

abstract class DeviceKeyService {
  /// Creates (or returns) the device key pair and returns the public key in
  /// the format the backend expects.
  Future<String> publicKey();

  /// Signs the server challenge with the private key.
  Future<String> sign(String challenge);

  Future<void> deleteKey();
}

class MockDeviceKeyService implements DeviceKeyService {
  @override
  Future<String> publicKey() async => 'mock-public-key';
  @override
  Future<String> sign(String challenge) async => 'mock-signature:$challenge';
  @override
  Future<void> deleteKey() async {}
}

/// TODO(quick-login): implement an ECDSA P-256 key in the Android Keystore
/// (e.g. via a small platform channel, or pointycastle + secure storage) and
/// match the backend (SecurityServices.cs): publicKey = Base64 SubjectPublicKeyInfo
/// (SPKI DER); signature = Base64 DER (RFC 3279) ECDSA-SHA256 over the challenge
/// nonce bytes (Base64-decoded) followed by UTF-8(deviceId).
class UnimplementedDeviceKeyService implements DeviceKeyService {
  @override
  Future<String> publicKey() => throw const AppException('err.notImplemented');
  @override
  Future<String> sign(String challenge) => throw const AppException('err.notImplemented');
  @override
  Future<void> deleteKey() async {}
}
