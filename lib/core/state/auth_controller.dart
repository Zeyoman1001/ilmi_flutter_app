import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/auth_models.dart';
import '../../data/models/user_models.dart';
import '../network/api_exception.dart';
import '../providers.dart';
import 'settings_controller.dart';

enum AuthStatus { unknown, guest, authenticated }

class AuthState {
  const AuthState({this.status = AuthStatus.unknown, this.profile, this.sessionExpired = false});
  final AuthStatus status;
  final UserProfile? profile;
  final bool sessionExpired;

  bool get isGuest => status != AuthStatus.authenticated;
}

/// Owns the signed-in user. Screens call the repositories for the individual
/// OTP steps, then hand the resulting [Session] to [signIn].
class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() {
    Future.microtask(_bootstrap);
    return const AuthState();
  }

  Future<void> _bootstrap() async {
    final session = await ref.read(sessionStorageProvider).load();
    if (session == null) {
      state = const AuthState(status: AuthStatus.guest);
      return;
    }
    try {
      final me = await ref.read(profileRepositoryProvider).getMe();
      state = AuthState(status: AuthStatus.authenticated, profile: me);
    } on AppException catch (e) {
      if (e.isUnauthorized) await ref.read(sessionStorageProvider).clear();
      state = const AuthState(status: AuthStatus.guest);
    } catch (_) {
      state = const AuthState(status: AuthStatus.guest);
    }
  }

  Future<void> signIn(Session session) async {
    await ref.read(sessionStorageProvider).save(session);
    final me = await ref.read(profileRepositoryProvider).getMe();

    // UC003 post-condition: if Quick Login on this device belongs to another
    // user, cancel it (BR07 - one Quick Login account per device).
    final settings = ref.read(settingsControllerProvider);
    if (settings.quickLoginEnabled && settings.quickLoginUserId != me.id) {
      await ref.read(settingsControllerProvider.notifier).clearQuickLogin();
    }
    state = AuthState(status: AuthStatus.authenticated, profile: me);
  }

  Future<void> refreshProfile() async {
    final me = await ref.read(profileRepositoryProvider).getMe();
    state = AuthState(status: AuthStatus.authenticated, profile: me);
  }

  void setProfile(UserProfile p) => state = AuthState(status: AuthStatus.authenticated, profile: p);

  /// UC006. Quick Login stays enabled so the login screen can offer it (BR07 example).
  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {/* revoke best-effort */}
    await ref.read(sessionStorageProvider).clear();
    state = const AuthState(status: AuthStatus.guest);
  }

  /// Called by the API client on 401 (NFR007 session expiry).
  Future<void> onSessionExpired() async {
    if (state.status != AuthStatus.authenticated) return;
    await ref.read(sessionStorageProvider).clear();
    state = const AuthState(status: AuthStatus.guest, sessionExpired: true);
  }
}

final authControllerProvider = NotifierProvider<AuthController, AuthState>(AuthController.new);
