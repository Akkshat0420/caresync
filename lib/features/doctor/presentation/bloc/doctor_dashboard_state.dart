import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:equatable/equatable.dart';

enum DoctorDashboardStatus { initial, loading, loaded, error }

enum DoctorQueueFilter { pendingArrived, inConsultation, completed, all }

class DoctorDashboardState extends Equatable {
  const DoctorDashboardState({
    this.status = DoctorDashboardStatus.initial,
    this.filter = DoctorQueueFilter.pendingArrived,
    this.queuePatients = const <DoctorQueuePatient>[],
    this.appointments = const <DoctorQueuePatient>[],
    this.liveQueue,
    this.labOrders = const <PatientLabReportOrder>[],
    this.actionAppointmentId,
    this.errorMessage,
    this.actionError,
  });

  final DoctorDashboardStatus status;
  final DoctorQueueFilter filter;
  final List<DoctorQueuePatient> queuePatients;
  final List<DoctorQueuePatient> appointments;
  final LiveQueueSummary? liveQueue;
  final List<PatientLabReportOrder> labOrders;
  final String? actionAppointmentId;
  final String? errorMessage;
  final String? actionError;

  /// Merges `/prescriptions/queue` and today's `/appointments` without duplicates.
  List<DoctorQueuePatient> get mergedRoster {
    final byId = <String, DoctorQueuePatient>{};
    for (final item in appointments) {
      byId[item.appointmentId] = item;
    }
    for (final item in queuePatients) {
      byId[item.appointmentId] = item;
    }
    return byId.values.toList();
  }

  List<DoctorQueuePatient> get filteredRoster {
    final list = mergedRoster;
    switch (filter) {
      case DoctorQueueFilter.pendingArrived:
        return list
            .where(
              (p) =>
                  p.status.toUpperCase() == 'ARRIVED' ||
                  p.status.toUpperCase() == 'BOOKED' ||
                  p.status.toUpperCase() == 'IN_CONSULTATION',
            )
            .toList();
      case DoctorQueueFilter.inConsultation:
        return list
            .where((p) => p.status.toUpperCase() == 'IN_CONSULTATION')
            .toList();
      case DoctorQueueFilter.completed:
        return list
            .where((p) => p.status.toUpperCase() == 'COMPLETED')
            .toList();
      case DoctorQueueFilter.all:
        return list;
    }
  }

  int get totalTodayCount => mergedRoster.length;

  int get pendingArrivedCount => mergedRoster
      .where(
        (p) =>
            p.status.toUpperCase() == 'ARRIVED' ||
            p.status.toUpperCase() == 'BOOKED',
      )
      .length;

  int get inConsultationCount => mergedRoster
      .where((p) => p.status.toUpperCase() == 'IN_CONSULTATION')
      .length;

  int get completedCount =>
      mergedRoster.where((p) => p.status.toUpperCase() == 'COMPLETED').length;

  List<PatientLabReportOrder> get abnormalLabAlerts =>
      labOrders.where((o) => o.hasAbnormal).toList();

  DoctorDashboardState copyWith({
    DoctorDashboardStatus? status,
    DoctorQueueFilter? filter,
    List<DoctorQueuePatient>? queuePatients,
    List<DoctorQueuePatient>? appointments,
    LiveQueueSummary? liveQueue,
    List<PatientLabReportOrder>? labOrders,
    String? actionAppointmentId,
    bool clearActionId = false,
    String? errorMessage,
    bool clearError = false,
    String? actionError,
    bool clearActionError = false,
  }) {
    return DoctorDashboardState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      queuePatients: queuePatients ?? this.queuePatients,
      appointments: appointments ?? this.appointments,
      liveQueue: liveQueue ?? this.liveQueue,
      labOrders: labOrders ?? this.labOrders,
      actionAppointmentId: clearActionId
          ? null
          : (actionAppointmentId ?? this.actionAppointmentId),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionError:
          clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        status,
        filter,
        queuePatients,
        appointments,
        liveQueue,
        labOrders,
        actionAppointmentId,
        errorMessage,
        actionError,
      ];
}
