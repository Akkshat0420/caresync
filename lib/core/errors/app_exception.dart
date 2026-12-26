import 'package:dio/dio.dart';

/// Field-level validation entry from backend error envelopes.
class ApiValidationDetail {
  const ApiValidationDetail({required this.path, required this.message});

  final String path;
  final String message;

  factory ApiValidationDetail.fromJson(Map<String, dynamic> json) {
    return ApiValidationDetail(
      path: (json['path'] ?? '').toString(),
      message: (json['message'] ?? 'Invalid value').toString(),
    );
  }
}

/// Typed exception normalized from HTTP/Dio/platform failures.
class AppException implements Exception {
  const AppException({
    required this.message,
    this.code = 'UNKNOWN_ERROR',
    this.statusCode,
    this.details = const <ApiValidationDetail>[],
  });

  final String message;
  final String code;
  final int? statusCode;
  final List<ApiValidationDetail> details;

  bool get isUnauthorized => statusCode == 401 || code == 'UNAUTHORIZED';
  bool get isForbidden => statusCode == 403 || code == 'FORBIDDEN';
  bool get isRateLimited => statusCode == 429;
  bool get isNetworkError => code == 'NETWORK_ERROR' || code == 'TIMEOUT';

  /// Parses the verified Clinic Management Backend error envelope:
  /// `{ "success": false, "error": { "code": "...", "message": "...", "details": [...] } }`
  factory AppException.fromDioException(DioException err) {
    if (err.error is AppException) {
      return err.error! as AppException;
    }

    switch (err.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const AppException(
          code: 'TIMEOUT',
          message: 'Clinic server took too long to respond. Please try again.',
        );
      case DioExceptionType.connectionError:
        return const AppException(
          code: 'NETWORK_ERROR',
          message: 'No internet connection or clinic service is unreachable.',
        );
      case DioExceptionType.cancel:
        return const AppException(
          code: 'REQUEST_CANCELLED',
          message: 'Request was cancelled.',
        );
      case DioExceptionType.badCertificate:
        return const AppException(
          code: 'TLS_ERROR',
          message: 'Secure connection verification failed.',
        );
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        final status = err.response?.statusCode;
        final data = err.response?.data;
        return AppException.fromResponseData(data, statusCode: status);
    }
  }

  factory AppException.fromResponseData(
    Object? data, {
    int? statusCode,
    String fallbackMessage = 'An unexpected error occurred.',
  }) {
    if (data is Map<String, dynamic>) {
      final rawError = data['error'];
      if (rawError is Map<String, dynamic>) {
        final code = (rawError['code'] ?? 'HTTP_${statusCode ?? 500}').toString();
        final message =
            (rawError['message'] ?? data['message'] ?? fallbackMessage).toString();
        final rawDetails = rawError['details'];
        final details = rawDetails is List
            ? rawDetails
                .whereType<Map<String, dynamic>>()
                .map(ApiValidationDetail.fromJson)
                .toList()
            : const <ApiValidationDetail>[];
        return AppException(
          code: code,
          message: message,
          statusCode: statusCode,
          details: details,
        );
      }

      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        return AppException(
          code: (data['code'] ?? 'HTTP_${statusCode ?? 500}').toString(),
          message: data['message'] as String,
          statusCode: statusCode,
        );
      }
    }

    if (statusCode == 401) {
      return const AppException(
        code: 'UNAUTHORIZED',
        message: 'Your session is invalid or has expired. Please sign in again.',
        statusCode: 401,
      );
    }
    if (statusCode == 403) {
      return const AppException(
        code: 'FORBIDDEN',
        message: 'You do not have permission to perform this action.',
        statusCode: 403,
      );
    }
    if (statusCode == 429) {
      return const AppException(
        code: 'RATE_LIMITED',
        message: 'Too many requests. Please wait a moment and try again.',
        statusCode: 429,
      );
    }

    return AppException(
      code: 'HTTP_${statusCode ?? 'ERROR'}',
      message: fallbackMessage,
      statusCode: statusCode,
    );
  }

  @override
  String toString() => 'AppException(code: $code, status: $statusCode, message: $message)';
}
