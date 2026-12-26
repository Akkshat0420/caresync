import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppException & Failure', () {
    test('parses verified backend error envelope and validation details', () {
      final err = DioException(
        requestOptions: RequestOptions(path: '/auth/login'),
        type: DioExceptionType.badResponse,
        response: Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(path: '/auth/login'),
          statusCode: 400,
          data: <String, dynamic>{
            'success': false,
            'error': <String, dynamic>{
              'code': 'VALIDATION_ERROR',
              'message': 'Validation failed',
              'details': <Map<String, dynamic>>[
                <String, dynamic>{'path': 'email', 'message': 'Invalid email'},
              ],
            },
          },
        ),
      );

      final exception = AppException.fromDioException(err);
      final failure = Failure.fromException(exception);

      expect(exception.code, 'VALIDATION_ERROR');
      expect(exception.statusCode, 400);
      expect(exception.message, 'Validation failed');
      expect(failure.fieldErrors['email'], 'Invalid email');
    });

    test('maps timeout and connection errors cleanly', () {
      final timeout = AppException.fromDioException(
        DioException(
          requestOptions: RequestOptions(path: '/clinic'),
          type: DioExceptionType.receiveTimeout,
        ),
      );
      expect(timeout.isNetworkError, isTrue);
      expect(timeout.code, 'TIMEOUT');
    });

    test('maps verified backend role enum safely', () {
      expect(StaffRole.fromApi('DOCTOR')?.isMobileSupported, isTrue);
      expect(StaffRole.fromApi('LAB_TECH')?.isMobileSupported, isTrue);
      expect(StaffRole.fromApi('PHARMACIST')?.isMobileSupported, isTrue);
      expect(StaffRole.fromApi('ADMIN')?.isMobileSupported, isFalse);
      expect(StaffRole.fromApi('RECEPTIONIST')?.isMobileSupported, isTrue);
      expect(StaffRole.fromApi('UNKNOWN'), isNull);
    });
  });
}
