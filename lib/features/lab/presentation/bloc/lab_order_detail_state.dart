import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:equatable/equatable.dart';

class LabOrderDetailState extends Equatable {
  const LabOrderDetailState({
    required this.order,
    this.isSavingStatus = false,
    this.isUploadingReport = false,
    this.uploadProgress = 0,
    this.statusSavedMessage,
    this.uploadConfirmedMessage,
    this.actionError,
  });

  final PathologyOrder order;
  final bool isSavingStatus;
  final bool isUploadingReport;
  final double uploadProgress;
  final String? statusSavedMessage;
  final String? uploadConfirmedMessage;
  final String? actionError;

  LabOrderDetailState copyWith({
    PathologyOrder? order,
    bool? isSavingStatus,
    bool? isUploadingReport,
    double? uploadProgress,
    String? statusSavedMessage,
    bool clearStatusSaved = false,
    String? uploadConfirmedMessage,
    bool clearUploadConfirmed = false,
    String? actionError,
    bool clearError = false,
  }) {
    return LabOrderDetailState(
      order: order ?? this.order,
      isSavingStatus: isSavingStatus ?? this.isSavingStatus,
      isUploadingReport: isUploadingReport ?? this.isUploadingReport,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      statusSavedMessage: clearStatusSaved
          ? null
          : (statusSavedMessage ?? this.statusSavedMessage),
      uploadConfirmedMessage: clearUploadConfirmed
          ? null
          : (uploadConfirmedMessage ?? this.uploadConfirmedMessage),
      actionError: clearError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        order,
        isSavingStatus,
        isUploadingReport,
        uploadProgress,
        statusSavedMessage,
        uploadConfirmedMessage,
        actionError,
      ];
}
