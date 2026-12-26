import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/domain/repositories/reception_repository.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ReceptionDashboardCubit extends Cubit<ReceptionDashboardState> {
  ReceptionDashboardCubit({required ReceptionRepository repository})
      : _repository = repository,
        super(
          ReceptionDashboardState(selectedDate: AppFormatters.todayIstIso()),
        );

  final ReceptionRepository _repository;

  Future<void> loadDashboard({
    String? doctorId,
    String? date,
  }) async {
    final targetDate =
        date ?? (state.selectedDate.isEmpty ? AppFormatters.todayIstIso() : state.selectedDate);

    if (state.status == ReceptionDashboardStatus.initial ||
        state.appointments.isEmpty) {
      emit(
        state.copyWith(
          status: ReceptionDashboardStatus.loading,
          selectedDate: targetDate,
          clearError: true,
        ),
      );
    }

    try {
      List<DoctorOption> doctors = state.doctors;
      try {
        doctors = await _repository.fetchDoctors();
      } catch (_) {
        // Retain prior list if doctor roster lookup temporarily fails.
      }

      final activeDocs = doctors.where((d) => d.isActive).toList();
      final queueDoctorId = doctorId ??
          state.selectedDoctorId ??
          (activeDocs.isNotEmpty ? activeDocs.first.id : null);

      final results = await Future.wait<dynamic>(<Future<dynamic>>[
        _repository.fetchAppointments(
          doctorId: state.selectedDoctorId,
          date: targetDate,
        ),
        _repository.fetchTransactions(),
        if (queueDoctorId != null)
          _repository
              .fetchLiveQueue(doctorId: queueDoctorId, date: targetDate)
              .catchError((_) => null)
        else
          Future<ReceptionLiveQueueSnapshot?>.value(null),
      ]);

      emit(
        state.copyWith(
          status: ReceptionDashboardStatus.loaded,
          doctors: doctors,
          selectedDoctorId: state.selectedDoctorId,
          selectedDate: targetDate,
          appointments: results[0] as List<ReceptionAppointment>,
          transactions: results[1] as List<BillingTransactionItem>,
          liveQueue: results[2] as ReceptionLiveQueueSnapshot?,
          clearLiveQueue: results[2] == null,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: ReceptionDashboardStatus.error,
          errorMessage: failure.message,
        ),
      );
    }
  }

  Future<void> selectDoctor(String? doctorId) async {
    emit(
      state.copyWith(
        selectedDoctorId: doctorId,
        clearSelectedDoctor: doctorId == null || doctorId.isEmpty,
      ),
    );
    await loadDashboard(doctorId: doctorId);
  }

  Future<void> setDate(String date) async {
    emit(state.copyWith(selectedDate: date));
    await loadDashboard(date: date);
  }

  void setStatusFilter(String status) {
    emit(state.copyWith(statusFilter: status));
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void setPaymentStatusFilter(String status) {
    emit(state.copyWith(paymentStatusFilter: status));
  }

  Future<List<AppointmentSlotOption>> loadSlots({
    required String doctorId,
    required String date,
  }) {
    return _repository.fetchAvailableSlots(doctorId: doctorId, date: date);
  }

  Future<ReceptionAppointment?> bookAppointment(
    BookAppointmentInput input,
  ) async {
    emit(
      state.copyWith(
        isActionSubmitting: true,
        clearActionError: true,
        clearActionMessage: true,
      ),
    );
    try {
      final created = await _repository.bookAppointment(input);
      await loadDashboard(date: input.appointmentDate);
      final tokenMsg = created?.tokenNumber != null
          ? ' (Token #${created!.tokenNumber})'
          : '';
      emit(
        state.copyWith(
          isActionSubmitting: false,
          actionMessage:
              'Appointment booked for ${input.patientName}$tokenMsg.',
        ),
      );
      return created;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isActionSubmitting: false,
          actionError: failure.message,
        ),
      );
      return null;
    }
  }

  Future<bool> cancelAppointment(String appointmentId) async {
    emit(
      state.copyWith(
        isActionSubmitting: true,
        clearActionError: true,
        clearActionMessage: true,
      ),
    );
    try {
      await _repository.cancelAppointment(appointmentId);
      await loadDashboard();
      emit(
        state.copyWith(
          isActionSubmitting: false,
          actionMessage: 'Appointment cancelled.',
        ),
      );
      return true;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isActionSubmitting: false,
          actionError: failure.message,
        ),
      );
      return false;
    }
  }

  Future<QrCheckInOutcome?> submitQrCheckIn(QrCheckInInput input) async {
    emit(
      state.copyWith(
        isActionSubmitting: true,
        clearActionError: true,
        clearActionMessage: true,
      ),
    );
    try {
      final outcome = await _repository.submitQrCheckIn(input);
      await loadDashboard();
      emit(
        state.copyWith(
          isActionSubmitting: false,
          actionMessage: outcome.tokenNumber != null
              ? '${outcome.message} Token #${outcome.tokenNumber}.'
              : outcome.message,
        ),
      );
      return outcome;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isActionSubmitting: false,
          actionError: failure.message,
        ),
      );
      return null;
    }
  }

  Future<CreatedPaymentOutcome?> createPayment(CreatePaymentInput input) async {
    emit(
      state.copyWith(
        isActionSubmitting: true,
        clearActionError: true,
        clearActionMessage: true,
        clearPaymentOutcome: true,
      ),
    );
    try {
      final outcome = await _repository.createPayment(input);
      await loadDashboard();
      emit(
        state.copyWith(
          isActionSubmitting: false,
          latestPaymentOutcome: outcome,
          actionMessage:
              'Payment recorded (${outcome.paymentStatus}).',
        ),
      );
      return outcome;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isActionSubmitting: false,
          actionError: failure.message,
        ),
      );
      return null;
    }
  }

  void clearFeedback() {
    emit(
      state.copyWith(
        clearActionError: true,
        clearActionMessage: true,
        clearPaymentOutcome: true,
      ),
    );
  }

  void reset() {
    emit(ReceptionDashboardState(selectedDate: AppFormatters.todayIstIso()));
  }
}
