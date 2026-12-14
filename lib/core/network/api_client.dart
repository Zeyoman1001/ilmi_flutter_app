import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../storage/session_storage.dart';
import 'api_exception.dart';

/// Thin Dio wrapper. All backend routes live under `/api`; responses are raw
/// DTOs (no envelope, camelCase, enums as strings) and errors are RFC 7807
/// ProblemDetails carrying a stable `code`.
class ApiClient {
  ApiClient(this._session, {void Function()? onUnauthorized, String Function()? language})
      : _dio = Dio(BaseOptions(
          baseUrl: '${AppConfig.apiBaseUrl}/api',
          connectTimeout: AppConfig.connectTimeout,
          receiveTimeout: AppConfig.receiveTimeout,
          contentType: Headers.jsonContentType,
          responseType: ResponseType.json,
        )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        final token = _session.current?.token;
        if (token != null) options.headers['Authorization'] = 'Bearer $token';
        // The backend returns both languages and ignores this today; sent for
        // forward compatibility (server-side localized messages).
        final lang = language?.call();
        if (lang != null) options.headers['Accept-Language'] = lang;
        handler.next(options);
      },
      onError: (e, handler) {
        // Only a rejected/expired session ends the session. Business 401s
        // such as a wrong current password on password/change
        // (auth.invalid_credentials) must not sign the user out.
        if (e.response?.statusCode == 401 && _session.current != null) {
          final code = AppException.parseProblem(e.response?.data).code;
          if (code == null || code == 'auth.unauthenticated') onUnauthorized?.call();
        }
        handler.next(e);
      },
    ));
    if (kDebugMode) {
      _dio.interceptors.add(LogInterceptor(requestBody: true, responseBody: true));
    }
  }

  final Dio _dio;
  final SessionStorage _session;

  Future<T> get<T>(String path, {Map<String, dynamic>? query}) =>
      _call(() => _dio.get(path, queryParameters: query));

  Future<T> post<T>(String path, {Object? body}) => _call(() => _dio.post(path, data: body));

  Future<T> put<T>(String path, {Object? body}) => _call(() => _dio.put(path, data: body));

  Future<T> delete<T>(String path, {Object? body}) =>
      _call(() => _dio.delete(path, data: body));

  Future<T> _call<T>(Future<Response> Function() fn) async {
    try {
      final res = await fn();
      return res.data as T;
    } on DioException catch (e) {
      throw AppException.fromDio(e);
    }
  }
}
