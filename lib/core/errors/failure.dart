import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:equatable/equatable.dart';

/// Clean Architecture domain-layer failure returned across repositories and BLoCs.
class Failure extends Equatable {
  const Failure({
    required this.message,
    this.code = 'UNKNOWN_ERROR',
    this.statusCode,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final String code;
  final int? statusCode;
  final Map<String, String> fieldErrors;

  factory Failure.fromException(Object error) {
    if (error is AppException) {
      final fields = <String, String>{};
      for (final detail in error.details) {
        if (detail.path.isNotEmpty) {
          fields[detail.path] = detail.message;
        }
      }
      return Failure(
        message: error.message,
        code: error.code,
        statusCode: error.statusCode,
        fieldErrors: fields,
      );
    }
    return Failure(message: error.toString());
  }

  @override
  List<Object?> get props => [message, code, statusCode, fieldErrors];
}
