import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/reception/data/datasources/reception_remote_datasource.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/domain/repositories/reception_repository.dart';

class ReceptionRepositoryImpl implements ReceptionRepository {
  const ReceptionRepositoryImpl({
    required ReceptionRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  final ReceptionRemoteDataSource _remoteDataSource;

  @override
  Future<List<DoctorOption>> fetchDoctors() async {
    try {
      return await _remoteDataSource.fetchDoctors();
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<List<ReceptionAppointment>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
    String? patientPhone,
  }) async {
    try {
      return await _remoteDataSource.fetchAppointments(
        doctorId: doctorId,
        date: date,
        status: status,
        patientPhone: patientPhone,
      );
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<List<AppointmentSlotOption>> fetchAvailableSlots({
    required String doctorId,
    required String date,
  }) async {
    try {
      return await _remoteDataSource.fetchAvailableSlots(
        doctorId: doctorId,
        date: date,
      );
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<ReceptionLiveQueueSnapshot?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async {
    try {
      return await _remoteDataSource.fetchLiveQueue(
        doctorId: doctorId,
        date: date,
      );
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<ReceptionAppointment?> bookAppointment(
    BookAppointmentInput input,
  ) async {
    try {
      return await _remoteDataSource.bookAppointment(input);
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<void> cancelAppointment(String appointmentId) async {
    try {
      await _remoteDataSource.cancelAppointment(appointmentId);
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<QrCheckInOutcome> submitQrCheckIn(QrCheckInInput input) async {
    try {
      return await _remoteDataSource.submitQrCheckIn(input);
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<List<BillingTransactionItem>> fetchTransactions({
    String? paymentStatus,
    String? referenceType,
  }) async {
    try {
      return await _remoteDataSource.fetchTransactions(
        paymentStatus: paymentStatus,
        referenceType: referenceType,
      );
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<CreatedPaymentOutcome> createPayment(CreatePaymentInput input) async {
    try {
      return await _remoteDataSource.createPayment(input);
    } on AppException catch (err) {
      throw Failure.fromException(err);
    }
  }
}
