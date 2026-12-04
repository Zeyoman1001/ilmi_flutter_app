import 'package:dio/dio.dart';

/// Error raised by any repository. [messageKey] is an AppLocalizations key
/// (usually an SRS code such as ERR006), so the UI can show it bilingually.
class AppException implements Exception {
  const AppException(this.messageKey, {this.code, this.status, this.detail, this.args});

  final String messageKey;
  final String? code; // backend ProblemDetails `code`, e.g. auth.invalid_credentials
  final int? status;
  final String? detail; // backend English detail (debug only)
  final Map<String, String>? args;

  bool get isUnauthorized => status == 401;

  @override
  String toString() => 'AppException($messageKey, code=$code, status=$status, detail=$detail)';

  /// Backend returns RFC 7807 ProblemDetails:
  ///   { title, status, detail, code, integration? }
  factory AppException.fromDio(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const AppException('ERR009', code: 'network'); // GSR015
    }
    final res = e.response;
    final status = res?.statusCode;
    String? code;
    String? detail;
    final data = res?.data;
    if (data is Map) {
      code = (data['code'] ?? data['title'])?.toString();
      detail = data['detail']?.toString();
    }
    if (status == 404 && code == null) {
      // Endpoint not deployed yet (e.g. Family/CMS controllers are still empty).
      return AppException('err.notImplemented', status: status);
    }
    return AppException(mapBackendCode(code, status), code: code, status: status, detail: detail);
  }

  /// Maps backend error codes to SRS message keys.
  static String mapBackendCode(String? code, int? status) {
    switch (code) {
      case 'auth.invalid_credentials':
        return 'ERR006';
      case 'auth.account_inactive':
        return 'ERR019';
      case 'auth.account_locked':
      case 'otp.locked':
        return 'err.locked';
      case 'auth.unauthenticated':
        return 'err.sessionExpired';
      case 'otp.invalid_or_expired':
      case 'otp.nothing_to_resend':
        return 'ERR003';
      case 'otp.resend_limit_reached':
        return 'err.resendLimit';
      case 'registration.email_taken':
      case 'registration.external_already_registered':
        return 'ERR001';
      case 'registration.mobile_taken':
        return 'err.mobileTaken';
      case 'registration.unknown_country':
      case 'registration.mobile_length_invalid':
        return 'ERR010';
      case 'registration.under_minimum_age':
        return 'ERR004';
      case 'auth.external_token_invalid':
      case 'auth.external_email_unverified':
        return 'ERR020';
      case 'auth.external_login_not_registered':
        return 'ERR008';
      case 'password.policy':
        return 'ERR002';
      case 'password.same_as_current':
        return 'ERR018';
      case 'quick_login.not_registered':
      case 'quick_login.challenge_invalid':
      case 'quick_login.proof_invalid':
        return 'ERR007';
      case 'user.not_found':
        return 'ERR008';
      case 'integration.not_configured':
        return 'err.notConfigured';
    }
    if (status == 401) return 'err.sessionExpired';
    if (status == 423) return 'err.locked';
    return 'ERR009';
  }
}
