import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../models/auth_models.dart';
import '../repositories/repositories.dart';

/// HTTP implementation for AuthController / QuickLoginController.
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);
  final ApiClient _api;

  Map<String, dynamic> _j(dynamic d) => (d as Map).cast<String, dynamic>();

  @override
  Future<OtpRequested> login(String email, String password) async => OtpRequested.fromJson(_j(
      await _api.post('/auth/login', body: {
        'email': email.trim(),
        'password': password,
        'clientType': AppConfig.clientType,
      })));

  @override
  Future<Session> verifyLoginOtp(String email, String code, {String? deviceId}) async =>
      Session.fromJson(_j(await _api.post('/auth/login/verify-otp', body: {
        'email': email.trim(),
        'code': code,
        'clientType': AppConfig.clientType,
        'deviceId': deviceId,
      })));

  @override
  Future<OtpRequested> requestRegistration(RegistrationData data) async =>
      OtpRequested.fromJson(_j(await _api.post('/auth/register/request', body: data.toJson())));

  @override
  Future<Registered> verifyRegistration(String email, String code) async => Registered.fromJson(
      _j(await _api.post('/auth/register/verify', body: {'email': email.trim(), 'code': code})));

  @override
  Future<Session> registerExternal(RegistrationData data, {String? deviceId}) async {
    final body = data.toJson()
      ..remove('email') // taken from the provider's verified token (BR06)
      ..addAll({
        'provider': data.provider!.api,
        'idToken': data.idToken,
        'clientType': AppConfig.clientType,
        'deviceId': deviceId,
      });
    return Session.fromJson(_j(await _api.post('/auth/register/external', body: body)));
  }

  @override
  Future<Session> loginExternal(ExternalProvider provider, String idToken, {String? deviceId}) async =>
      Session.fromJson(_j(await _api.post('/auth/login/external', body: {
        'provider': provider.api,
        'idToken': idToken,
        'clientType': AppConfig.clientType,
        'deviceId': deviceId,
      })));

  @override
  Future<OtpRequested> resendOtp(OtpPurpose purpose, String email) async => OtpRequested.fromJson(
      _j(await _api.post('/auth/otp/resend', body: {'purpose': purpose.api, 'email': email.trim()})));

  @override
  Future<void> forgotPassword(String email) =>
      _api.post<dynamic>('/auth/password/forgot', body: {'email': email.trim()});

  @override
  Future<void> resetPassword(String email, String code, String newPassword) =>
      _api.post<dynamic>('/auth/password/reset',
          body: {'email': email.trim(), 'code': code, 'newPassword': newPassword});

  @override
  Future<void> changePassword(String currentPassword, String newPassword) =>
      _api.post<dynamic>('/auth/password/change',
          body: {'currentPassword': currentPassword, 'newPassword': newPassword});

  @override
  Future<void> logout() => _api.post<dynamic>('/auth/logout');

  @override
  Future<void> registerQuickLogin({required String deviceId, required String publicKey}) =>
      _api.post<dynamic>('/auth/quick-login/register', body: {
        'deviceId': deviceId,
        'platform': 'Android',
        'publicKey': publicKey,
        'keyAlgorithm': 'ES256',
      });

  @override
  Future<void> disableQuickLogin(String deviceId) =>
      _api.post<dynamic>('/auth/quick-login/disable', body: {'deviceId': deviceId});

  @override
  Future<String> quickLoginChallenge(String deviceId) async =>
      _j(await _api.post('/auth/quick-login/challenge', body: {'deviceId': deviceId}))['challenge']
          as String;

  @override
  Future<Session> quickLogin({required String deviceId, required String challenge, required String signature}) async =>
      Session.fromJson(_j(await _api.post('/auth/quick-login/login',
          body: {'deviceId': deviceId, 'challenge': challenge, 'signature': signature})));
}
