import 'dart:typed_data';

import 'package:caresync_staff/app/config/app_config.dart';
import 'package:caresync_staff/core/api/auth_interceptor.dart';
import 'package:caresync_staff/core/api/logging_interceptor.dart';
import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:dio/dio.dart';

/// Centralized HTTP client for CareSync Staff communicating directly with `/api/v1`.
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    String? baseUrl,
    SessionExpiredCallback? onSessionExpired,
    Dio? dioOverride,
    Dio? refreshDioOverride,
  }) : _dio = dioOverride ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                headers: const <String, dynamic>{
                  'Accept': 'application/json',
                  'Content-Type': 'application/json',
                },
              ),
            ) {
    final refreshDio = refreshDioOverride ??
        Dio(
          BaseOptions(
            baseUrl: _dio.options.baseUrl,
            connectTimeout: AppConfig.connectTimeout,
            receiveTimeout: AppConfig.receiveTimeout,
            headers: const <String, dynamic>{
              'Accept': 'application/json',
              'Content-Type': 'application/json',
            },
          ),
        );

    _authInterceptor = AuthInterceptor(
      tokenStorage: tokenStorage,
      refreshDio: refreshDio,
      retryDio: _dio,
      onSessionExpired: onSessionExpired,
    );

    _dio.interceptors.addAll(<Interceptor>[
      _authInterceptor,
      RedactedLoggingInterceptor(),
    ]);
  }

  final Dio _dio;
  late final AuthInterceptor _authInterceptor;

  set onSessionExpired(SessionExpiredCallback? callback) {
    _authInterceptor.onSessionExpired = callback;
  }

  Future<T> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool skipAuth = false,
  }) async {
    return _execute(() async {
      _assertSafeRelativePath(path);
      final response = await _dio.get<T>(
        path,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(extra: <String, dynamic>{'skipAuth': skipAuth}),
      );
      return response.data as T;
    });
  }

  Future<T> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool skipAuth = false,
  }) async {
    return _execute(() async {
      _assertSafeRelativePath(path);
      final response = await _dio.post<T>(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(extra: <String, dynamic>{'skipAuth': skipAuth}),
      );
      return response.data as T;
    });
  }

  Future<T> patch<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    return _execute(() async {
      _assertSafeRelativePath(path);
      final response = await _dio.patch<T>(
        path,
        data: data,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
      );
      return response.data as T;
    });
  }

  Future<T> delete<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    return _execute(() async {
      _assertSafeRelativePath(path);
      final response = await _dio.delete<T>(
        path,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
      );
      return response.data as T;
    });
  }

  Future<T> postMultipart<T>(
    String path, {
    required FormData formData,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) async {
    return _execute(() async {
      _assertSafeRelativePath(path);
      final response = await _dio.post<T>(
        path,
        data: formData,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        options: Options(contentType: 'multipart/form-data'),
      );
      return response.data as T;
    });
  }

  Future<Uint8List> getBytes(
    String path, {
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
  }) async {
    return _execute(() async {
      _assertSafeRelativePath(path);
      final response = await _dio.get<List<int>>(
        path,
        queryParameters: _cleanQuery(queryParameters),
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.bytes,
          headers: const <String, dynamic>{'Accept': 'application/pdf'},
        ),
      );
      return Uint8List.fromList(response.data ?? const <int>[]);
    });
  }

  Future<T> _execute<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (err) {
      throw AppException.fromDioException(err);
    } on AppException {
      rethrow;
    } catch (_) {
      throw const AppException(
        code: 'UNEXPECTED_ERROR',
        message: 'An unexpected client error occurred.',
      );
    }
  }

  static void _assertSafeRelativePath(String path) {
    final trimmed = path.trim();
    if (!trimmed.startsWith('/') ||
        trimmed.startsWith('//') ||
        trimmed.contains('..') ||
        trimmed.contains('://')) {
      throw const AppException(
        code: 'INVALID_ENDPOINT_PATH',
        message: 'Blocked invalid or cross-origin API request path.',
      );
    }
  }

  static Map<String, dynamic>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null) return null;
    final cleaned = <String, dynamic>{};
    for (final entry in query.entries) {
      final value = entry.value;
      if (value == null) continue;
      if (value is String && value.trim().isEmpty) continue;
      cleaned[entry.key] = value;
    }
    return cleaned.isEmpty ? null : cleaned;
  }
}
