import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../storage/session_storage.dart';
import 'api_exception.dart';

/// Thin Dio wrapper. All backend routes live under `/api`; responses are raw
/// DTOs (no envelope) and errors are ProblemDetails.
class ApiClient {
  ApiClient(this._session, {void Function()? onUnauthorized})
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
        handler.next(options);
      },
      onError: (e, handler) {
        if (e.response?.statusCode == 401 && _session.current != null) {
          onUnauthorized?.call();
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
