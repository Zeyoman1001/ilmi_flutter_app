import 'package:dio/dio.dart';

/// Error raised by any repository. [messageKey] is an AppLocalizations key
/// (usually an SRS code such as ERR006), so the UI can show it bilingually.
/// When the backend sends a code the app has no SRS message for, [detail]
/// (the backend's own message) is shown instead - see [hasBackendMessage].
class AppException implements Exception {
  const AppException(this.messageKey, {this.code, this.status, this.detail, this.args});

  final String messageKey;
  final String? code; // backend ProblemDetails `code`, e.g. auth.invalid_credentials
  final int? status;
  final String? detail; // backend message (ProblemDetails `detail`, English)
  final Map<String, String>? args;

  bool get isUnauthorized => status == 401;

  /// True when there is no specific SRS message for this error but the backend
  /// explained it: the UI then shows [detail] rather than the generic ERR009.
  bool get hasBackendMessage =>
      messageKey == 'ERR009' && code != 'network' && (detail?.trim().isNotEmpty ?? false);

  /// The text to display. [tr] is AppLocalizations.t.
  String display(String Function(String key, [Map<String, String>? args]) tr) =>
      hasBackendMessage ? detail!.trim() : tr(messageKey, args);

  @override
  String toString() => 'AppException($messageKey, code=$code, status=$status, detail=$detail)';

  /// Backend returns RFC 7807 ProblemDetails from every module's ApiResults:
  ///   `{ type?, title: code, status, detail: message, code, integration? }`
  /// ASP.NET model-binding failures (malformed JSON, wrong types) return
  /// ValidationProblemDetails instead: { title, status, errors: {field: [msg]} }.
  factory AppException.fromDio(DioException e) {
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return const AppException('ERR009', code: 'network'); // GSR015
    }
    final res = e.response;
    final status = res?.statusCode;
    final p = parseProblem(res?.data);
    if (status == 404 && p.code == null) {
      // Route not deployed on this backend build.
      return AppException('err.notImplemented', status: status);
    }
    return AppException(mapBackendCode(p.code, status), code: p.code, status: status, detail: p.detail);
  }

  /// Extracts `code` and a human message from a ProblemDetails body.
  static ({String? code, String? detail}) parseProblem(Object? data) {
    if (data is! Map) return (code: null, detail: null);
    final code = data['code']?.toString();
    var detail = data['detail']?.toString();
    final errors = data['errors'];
    if ((detail == null || detail.isEmpty) && errors is Map && errors.isNotEmpty) {
      detail = errors.values
          .expand((v) => v is List ? v : [v])
          .map((v) => v.toString())
          .toSet()
          .join(' ');
    }
    return (code: code, detail: detail);
  }

  /// Maps backend error codes to SRS message keys. Codes not listed here fall
  /// back to ERR009 + the backend's detail (see [hasBackendMessage]).
  static String mapBackendCode(String? code, int? status) {
    switch (code) {
      case 'auth.invalid_credentials':
        return 'ERR006';
      case 'auth.account_inactive':
        return 'ERR019';
      case 'auth.account_locked':
      case 'otp.locked':
      case 'family.add_dependent_locked':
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
      case 'support.unknown_country':
      case 'support.mobile_length_invalid':
        return 'ERR010';
      case 'registration.under_minimum_age':
        return 'ERR004';
      case 'dependent.age_invalid':
        return 'ERR011';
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
      case 'user.date_of_birth_invalid':
        return 'ERR017';
      case 'integration.not_configured':
        return 'err.notConfigured';
    }
    if (code == null && status == 401) return 'err.sessionExpired';
    if (code == null && status == 423) return 'err.locked';
    return 'ERR009';
  }
}
