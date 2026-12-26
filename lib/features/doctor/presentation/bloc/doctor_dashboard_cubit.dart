import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/doctor_dashboard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DoctorDashboardCubit extends Cubit<DoctorDashboardState> {
  DoctorDashboardCubit({required DoctorRepository repository})
      : _repository = repository,
        super(const DoctorDashboardState());

  final DoctorRepository _repository;

  Future<void> loadDashboard({
    required String doctorId,
    String? date,
  }) async {
    final targetDate = date ?? AppFormatters.formatDateIso(DateTime.now());
    emit(
      state.copyWith(
        status: DoctorDashboardStatus.loading,
        clearError: true,
        clearActionError: true,
      ),
    );

    try {
      final results = await Future.wait(<Future<dynamic>>[
        _repository.fetchDoctorQueue(doctorId: doctorId, date: targetDate),
        _repository.fetchAppointments(doctorId: doctorId, date: targetDate),
        _repository.fetchLiveQueue(doctorId: doctorId, date: targetDate),
        _repository.fetchAuthorizedLabOrders(),
      ]);

      emit(
        state.copyWith(
          status: DoctorDashboardStatus.loaded,
          queuePatients: results[0] as List<DoctorQueuePatient>,
          appointments: results[1] as List<DoctorQueuePatient>,
          liveQueue: results[2] as LiveQueueSummary?,
          labOrders: results[3] as List<PatientLabReportOrder>,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: DoctorDashboardStatus.error,
          errorMessage: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: DoctorDashboardStatus.error,
          errorMessage: 'Unable to load doctor schedule and patient queue.',
        ),
      );
    }
  }

  void setFilter(DoctorQueueFilter filter) {
    emit(state.copyWith(filter: filter, clearActionError: true));
  }

  Future<bool> startConsultation({
    required String appointmentId,
    required String doctorId,
  }) async {
    emit(
      state.copyWith(
        actionAppointmentId: appointmentId,
        clearActionError: true,
      ),
    );
    try {
      await _repository.startConsultation(appointmentId);
      await loadDashboard(doctorId: doctorId);
      emit(state.copyWith(clearActionId: true));
      return true;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          clearActionId: true,
          actionError: failure.message,
        ),
      );
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          clearActionId: true,
          actionError: 'Unable to start consultation.',
        ),
      );
      return false;
    }
  }

  Future<bool> completeConsultation({
    required String appointmentId,
    required String doctorId,
  }) async {
    emit(
      state.copyWith(
        actionAppointmentId: appointmentId,
        clearActionError: true,
      ),
    );
    try {
      await _repository.completeConsultation(appointmentId);
      await loadDashboard(doctorId: doctorId);
      emit(state.copyWith(clearActionId: true));
      return true;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          clearActionId: true,
          actionError: failure.message,
        ),
      );
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          clearActionId: true,
          actionError: 'Unable to complete consultation.',
        ),
      );
      return false;
    }
  }

  void reset() {
    emit(const DoctorDashboardState());
  }
}
