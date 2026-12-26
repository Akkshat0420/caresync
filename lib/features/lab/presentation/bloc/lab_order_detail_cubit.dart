import 'dart:typed_data';

import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_order_detail_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LabOrderDetailCubit extends Cubit<LabOrderDetailState> {
  LabOrderDetailCubit({
    required PathologyRepository repository,
    required PathologyOrder initialOrder,
  })  : _repository = repository,
        super(LabOrderDetailState(order: initialOrder));

  final PathologyRepository _repository;

  Future<PathologyOrder?> saveOrderStatus(
    UpdatePathologyOrderInput input,
  ) async {
    emit(
      state.copyWith(
        isSavingStatus: true,
        clearError: true,
        clearStatusSaved: true,
      ),
    );

    try {
      final updated = await _repository.updateOrderStatus(
        orderId: state.order.id,
        input: input,
      );

      final nextOrder = updated ??
          PathologyOrder(
            id: state.order.id,
            prescriptionId: state.order.prescriptionId,
            appointmentId: state.order.appointmentId,
            patientName: state.order.patientName,
            patientPhone: state.order.patientPhone,
            doctorName: state.order.doctorName,
            overallStatus: input.overallStatus,
            tests: input.tests,
            reportFilename: state.order.reportFilename,
            reportUrl: state.order.reportUrl,
            hasAbnormal: input.tests.any((t) => t.isAbnormal),
            createdAt: state.order.createdAt,
            updatedAt: state.order.updatedAt,
          );

      final anyAbnormal = input.tests.any((t) => t.isAbnormal);
      emit(
        state.copyWith(
          isSavingStatus: false,
          order: nextOrder,
          statusSavedMessage: anyAbnormal
              ? 'Results saved. Doctor notified with abnormal value alert.'
              : 'Sample status and test results updated.',
        ),
      );
      return nextOrder;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isSavingStatus: false,
          actionError: failure.message,
        ),
      );
      return null;
    } catch (_) {
      emit(
        state.copyWith(
          isSavingStatus: false,
          actionError: 'Unable to update lab order status.',
        ),
      );
      return null;
    }
  }

  Future<PathologyOrder?> uploadReportPdf({
    required String filename,
    required Uint8List bytes,
  }) async {
    emit(
      state.copyWith(
        isUploadingReport: true,
        uploadProgress: 0,
        clearError: true,
        clearUploadConfirmed: true,
      ),
    );

    try {
      final updated = await _repository.uploadReportPdf(
        orderId: state.order.id,
        filename: filename,
        bytes: bytes,
        onSendProgress: (sent, total) {
          if (total > 0 && !isClosed) {
            emit(state.copyWith(uploadProgress: sent / total));
          }
        },
      );

      final nextOrder = updated ??
          PathologyOrder(
            id: state.order.id,
            prescriptionId: state.order.prescriptionId,
            appointmentId: state.order.appointmentId,
            patientName: state.order.patientName,
            patientPhone: state.order.patientPhone,
            doctorName: state.order.doctorName,
            overallStatus: 'COMPLETED',
            tests: state.order.tests,
            reportFilename: filename,
            reportUrl: state.order.reportUrl,
            hasAbnormal: state.order.hasAbnormal,
            createdAt: state.order.createdAt,
            updatedAt: state.order.updatedAt,
          );

      emit(
        state.copyWith(
          isUploadingReport: false,
          uploadProgress: 1.0,
          order: nextOrder,
          uploadConfirmedMessage:
              'PDF report uploaded and verified ($filename). Doctor & patient notifications queued.',
        ),
      );
      return nextOrder;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isUploadingReport: false,
          uploadProgress: 0,
          actionError: failure.message,
        ),
      );
      return null;
    } catch (_) {
      emit(
        state.copyWith(
          isUploadingReport: false,
          uploadProgress: 0,
          actionError: 'Unable to upload PDF report.',
        ),
      );
      return null;
    }
  }
}
