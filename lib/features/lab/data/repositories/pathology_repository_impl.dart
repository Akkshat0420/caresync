import 'dart:typed_data';

import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/utils/validators.dart';
import 'package:caresync_staff/features/lab/data/datasources/pathology_remote_datasource.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';

class PathologyRepositoryImpl implements PathologyRepository {
  const PathologyRepositoryImpl({
    required PathologyRemoteDataSource remoteDataSource,
  }) : _remote = remoteDataSource;

  final PathologyRemoteDataSource _remote;

  @override
  Future<List<PathologyOrder>> fetchOrders({String? status}) =>
      _guard(() => _remote.fetchOrders(status: status));

  @override
  Future<PathologyOrder?> updateOrderStatus({
    required String orderId,
    required UpdatePathologyOrderInput input,
  }) =>
      _guard(
        () => _remote.updateOrderStatus(orderId: orderId, input: input),
      );

  @override
  Future<PathologyOrder?> uploadReportPdf({
    required String orderId,
    required String filename,
    required Uint8List bytes,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final validationError = AppValidators.validatePdfUpload(
      filename: filename,
      bytes: bytes,
    );
    if (validationError != null) {
      throw Failure(code: 'INVALID_PDF', message: validationError);
    }
    return _guard(
      () => _remote.uploadReportPdf(
        orderId: orderId,
        filename: filename,
        bytes: bytes,
        onSendProgress: onSendProgress,
      ),
    );
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on Failure {
      rethrow;
    } on AppException catch (err) {
      throw Failure.fromException(err);
    } catch (err) {
      throw Failure.fromException(err);
    }
  }
}
