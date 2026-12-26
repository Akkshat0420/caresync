import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/doctor/data/datasources/doctor_remote_datasource.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';

class DoctorRepositoryImpl implements DoctorRepository {
  const DoctorRepositoryImpl({required DoctorRemoteDataSource remoteDataSource})
      : _remote = remoteDataSource;

  final DoctorRemoteDataSource _remote;

  @override
  Future<List<DoctorQueuePatient>> fetchDoctorQueue({
    String? doctorId,
    String? date,
  }) =>
      _guard(() => _remote.fetchDoctorQueue(doctorId: doctorId, date: date));

  @override
  Future<List<DoctorQueuePatient>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
  }) =>
      _guard(
        () => _remote.fetchAppointments(
          doctorId: doctorId,
          date: date,
          status: status,
        ),
      );

  @override
  Future<LiveQueueSummary?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async {
    try {
      return await _remote.fetchLiveQueue(doctorId: doctorId, date: date);
    } catch (_) {
      // Live queue summary fails softly if doctor has no queue initialized yet.
      return null;
    }
  }

  @override
  Future<void> startConsultation(String appointmentId) =>
      _guard(() => _remote.startConsultation(appointmentId));

  @override
  Future<void> completeConsultation(String appointmentId) =>
      _guard(() => _remote.completeConsultation(appointmentId));

  @override
  Future<ParsedVoicePrescription> parseVoiceTranscript(String transcript) =>
      _guard(() => _remote.parseVoiceTranscript(transcript));

  @override
  Future<PrescriptionRecord?> createPrescription(
    CreatePrescriptionPayload payload,
  ) =>
      _guard(() => _remote.createPrescription(payload));

  @override
  Future<List<PrescriptionRecord>> fetchPrescriptions({
    String? doctorId,
    String? patientPhone,
  }) =>
      _guard(
        () => _remote.fetchPrescriptions(
          doctorId: doctorId,
          patientPhone: patientPhone,
        ),
      );

  @override
  Future<List<MedicineSuggestion>> searchMedicines(String query) async {
    try {
      return await _remote.searchMedicines(query);
    } catch (_) {
      // Soft fallback if pharmacy inventory search is restricted for DOCTOR role.
      return const <MedicineSuggestion>[];
    }
  }

  @override
  Future<List<PatientLabReportOrder>> fetchAuthorizedLabOrders() async {
    try {
      return await _remote.fetchPathologyOrders();
    } catch (_) {
      // Soft fallback if backend restricts pathology reads for DOCTOR role.
      return const <PatientLabReportOrder>[];
    }
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppException catch (err) {
      throw Failure.fromException(err);
    } catch (err) {
      throw Failure.fromException(err);
    }
  }
}
