import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:equatable/equatable.dart';

enum ReceptionDashboardStatus { initial, loading, loaded, error }

class ReceptionDashboardState extends Equatable {
  const ReceptionDashboardState({
    this.status = ReceptionDashboardStatus.initial,
    this.doctors = const <DoctorOption>[],
    this.appointments = const <ReceptionAppointment>[],
    this.transactions = const <BillingTransactionItem>[],
    this.liveQueue,
    this.selectedDoctorId,
    this.selectedDate = '',
    this.statusFilter = 'ALL',
    this.searchQuery = '',
    this.paymentStatusFilter = 'ALL',
    this.isActionSubmitting = false,
    this.errorMessage,
    this.actionError,
    this.actionMessage,
    this.latestPaymentOutcome,
  });

  final ReceptionDashboardStatus status;
  final List<DoctorOption> doctors;
  final List<ReceptionAppointment> appointments;
  final List<BillingTransactionItem> transactions;
  final ReceptionLiveQueueSnapshot? liveQueue;
  final String? selectedDoctorId;
  final String selectedDate;
  final String statusFilter;
  final String searchQuery;
  final String paymentStatusFilter;
  final bool isActionSubmitting;
  final String? errorMessage;
  final String? actionError;
  final String? actionMessage;
  final CreatedPaymentOutcome? latestPaymentOutcome;

  List<DoctorOption> get activeDoctors =>
      doctors.where((d) => d.isActive).toList();

  List<ReceptionAppointment> get filteredAppointments {
    final q = searchQuery.trim().toLowerCase();
    return appointments.where((appt) {
      if (statusFilter != 'ALL' &&
          appt.status.toUpperCase() != statusFilter.toUpperCase()) {
        return false;
      }
      if (q.isNotEmpty) {
        final matchName = appt.patientName.toLowerCase().contains(q);
        final matchPhone =
            (appt.patientPhone ?? '').toLowerCase().contains(q);
        final matchToken = (appt.tokenNumber ?? '').toLowerCase().contains(q);
        if (!matchName && !matchPhone && !matchToken) return false;
      }
      return true;
    }).toList();
  }

  List<BillingTransactionItem> get filteredTransactions {
    if (paymentStatusFilter == 'ALL') return transactions;
    return transactions
        .where(
          (tx) =>
              tx.paymentStatus.toUpperCase() ==
              paymentStatusFilter.toUpperCase(),
        )
        .toList();
  }

  int get bookedOrArrivedCount => appointments.where((a) {
        final upper = a.status.toUpperCase();
        return upper == 'BOOKED' ||
            upper == 'ARRIVED' ||
            upper == 'IN_CONSULTATION';
      }).length;

  int get paidTransactionsCount => transactions
      .where((tx) => tx.paymentStatus.toUpperCase() == 'PAID')
      .length;

  ReceptionDashboardState copyWith({
    ReceptionDashboardStatus? status,
    List<DoctorOption>? doctors,
    List<ReceptionAppointment>? appointments,
    List<BillingTransactionItem>? transactions,
    ReceptionLiveQueueSnapshot? liveQueue,
    bool clearLiveQueue = false,
    String? selectedDoctorId,
    bool clearSelectedDoctor = false,
    String? selectedDate,
    String? statusFilter,
    String? searchQuery,
    String? paymentStatusFilter,
    bool? isActionSubmitting,
    String? errorMessage,
    bool clearError = false,
    String? actionError,
    bool clearActionError = false,
    String? actionMessage,
    bool clearActionMessage = false,
    CreatedPaymentOutcome? latestPaymentOutcome,
    bool clearPaymentOutcome = false,
  }) {
    return ReceptionDashboardState(
      status: status ?? this.status,
      doctors: doctors ?? this.doctors,
      appointments: appointments ?? this.appointments,
      transactions: transactions ?? this.transactions,
      liveQueue: clearLiveQueue ? null : (liveQueue ?? this.liveQueue),
      selectedDoctorId: clearSelectedDoctor
          ? null
          : (selectedDoctorId ?? this.selectedDoctorId),
      selectedDate: selectedDate ?? this.selectedDate,
      statusFilter: statusFilter ?? this.statusFilter,
      searchQuery: searchQuery ?? this.searchQuery,
      paymentStatusFilter: paymentStatusFilter ?? this.paymentStatusFilter,
      isActionSubmitting: isActionSubmitting ?? this.isActionSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionError:
          clearActionError ? null : (actionError ?? this.actionError),
      actionMessage:
          clearActionMessage ? null : (actionMessage ?? this.actionMessage),
      latestPaymentOutcome: clearPaymentOutcome
          ? null
          : (latestPaymentOutcome ?? this.latestPaymentOutcome),
    );
  }

  @override
  List<Object?> get props => [
        status,
        doctors,
        appointments,
        transactions,
        liveQueue,
        selectedDoctorId,
        selectedDate,
        statusFilter,
        searchQuery,
        paymentStatusFilter,
        isActionSubmitting,
        errorMessage,
        actionError,
        actionMessage,
        latestPaymentOutcome,
      ];
}
