import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';

abstract class DoctorRepository {
  Future<List<DoctorQueuePatient>> fetchDoctorQueue({
    String? doctorId,
    String? date,
  });

  Future<List<DoctorQueuePatient>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
  });

  Future<LiveQueueSummary?> fetchLiveQueue({
    required String doctorId,
    String? date,
  });

  Future<void> startConsultation(String appointmentId);
  Future<void> completeConsultation(String appointmentId);

  Future<ParsedVoicePrescription> parseVoiceTranscript(String transcript);
  Future<PrescriptionRecord?> createPrescription(
    CreatePrescriptionPayload payload,
  );

  Future<List<PrescriptionRecord>> fetchPrescriptions({
    String? doctorId,
    String? patientPhone,
  });

  Future<List<MedicineSuggestion>> searchMedicines(String query);

  /// Soft-fails returning an empty list if backend restricts pathology reads for DOCTOR role.
  Future<List<PatientLabReportOrder>> fetchAuthorizedLabOrders();
}
