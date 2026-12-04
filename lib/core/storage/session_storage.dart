import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../data/models/auth_models.dart';

/// Persists the opaque backend session token in the Android Keystore-backed
/// secure storage. The backend has no refresh token; on expiry the user signs in again.
class SessionStorage {
  SessionStorage([FlutterSecureStorage? storage])
      : _storage = storage ??
            const FlutterSecureStorage(aOptions: AndroidOptions(encryptedSharedPreferences: true));

  final FlutterSecureStorage _storage;
  static const _kSession = 'ilmi.session';
  static const _kDeviceId = 'ilmi.deviceId';

  Session? _cached;
  Session? get current => _cached;

  Future<Session?> load() async {
    final raw = await _storage.read(key: _kSession);
    if (raw == null) return null;
    final s = Session.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    if (s.isExpired) {
      await clear();
      return null;
    }
    return _cached = s;
  }

  Future<void> save(Session s) async {
    _cached = s;
    await _storage.write(key: _kSession, value: jsonEncode(s.toJson()));
  }

  Future<void> clear() async {
    _cached = null;
    await _storage.delete(key: _kSession);
  }

  /// Stable per-install id, sent as `deviceId` for login / quick login.
  Future<String> deviceId() async {
    var id = await _storage.read(key: _kDeviceId);
    if (id == null) {
      final r = Random.secure();
      id = List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
      await _storage.write(key: _kDeviceId, value: id);
    }
    return id;
  }
}
