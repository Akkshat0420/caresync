import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';

abstract class ReceptionRepository {
  Future<List<DoctorOption>> fetchDoctors();

  Future<List<ReceptionAppointment>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
    String? patientPhone,
  });

  Future<List<AppointmentSlotOption>> fetchAvailableSlots({
    required String doctorId,
    required String date,
  });

  Future<ReceptionLiveQueueSnapshot?> fetchLiveQueue({
    required String doctorId,
    String? date,
  });

  Future<ReceptionAppointment?> bookAppointment(BookAppointmentInput input);

  Future<void> cancelAppointment(String appointmentId);

  Future<QrCheckInOutcome> submitQrCheckIn(QrCheckInInput input);

  Future<List<BillingTransactionItem>> fetchTransactions({
    String? paymentStatus,
    String? referenceType,
  });

  Future<CreatedPaymentOutcome> createPayment(CreatePaymentInput input);
}
