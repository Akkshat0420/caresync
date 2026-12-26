import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Redacted request/response telemetry in debug builds only.
/// Never prints JWT tokens, Authorization headers, credentials, or patient PHI.
class RedactedLoggingInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log(
        'HTTP ${options.method} ${options.path}',
        name: 'CareSyncApi',
      );
    }
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    if (kDebugMode) {
      developer.log(
        'HTTP ${response.statusCode} ${response.requestOptions.path}',
        name: 'CareSyncApi',
      );
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    if (kDebugMode) {
      developer.log(
        'HTTP ERROR ${err.response?.statusCode ?? err.type.name} ${err.requestOptions.path}',
        name: 'CareSyncApi',
      );
    }
    handler.next(err);
  }
}
