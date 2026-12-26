import 'dart:async';
import 'dart:typed_data';

import 'package:caresync_staff/app/app.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/socket/realtime_sync_cubit.dart';
import 'package:caresync_staff/core/storage/onboarding_storage.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';
import 'package:caresync_staff/features/notifications/domain/entities/notification_log_entry.dart';
import 'package:caresync_staff/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:caresync_staff/features/profile/domain/repositories/profile_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> readAccessToken() async => 'jwt-doc';
  @override
  Future<String?> readRefreshToken() async => 'ref-doc';
  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'jwt-doc', refreshToken: 'ref-doc');
  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _DoneOnboarding implements OnboardingStorage {
  @override
  Future<bool> hasCompletedOnboarding() async => true;
  @override
  Future<void> markOnboardingCompleted() async {}
}

class _OnlineService implements ConnectivityService {
  final _c = StreamController<bool>.broadcast();
  @override
  Future<bool> hasNetworkConnection() async => true;
  @override
  Stream<bool> get onStatusChanged => _c.stream;
  Future<void> dispose() => _c.close();
}

class _DoctorAuthRepo implements AuthRepository {
  @override
  Future<StaffUser> login({required String email, required String password}) =>
      throw UnimplementedError();
  @override
  Future<void> logout() async {}
  @override
  Future<StaffUser?> restoreSession() async => const StaffUser(
        id: 'doc_1',
        name: 'Dr. Mehta',
        email: 'mehta@clinic.in',
        role: StaffRole.doctor,
      );
}

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<ClinicProfile> fetchClinicProfile() async =>
      const ClinicProfile(name: 'Aarogya Clinic');
}

class _FakeNotificationsRepo implements NotificationsRepository {
  @override
  Future<List<NotificationLogEntry>> fetchNotificationLogs({int limit = 50}) async =>
      const <NotificationLogEntry>[];
}

class _FakeLabRepo implements PathologyRepository {
  @override
  Future<List<PathologyOrder>> fetchOrders({String? status}) async =>
      const <PathologyOrder>[];
  @override
  Future<PathologyOrder?> updateOrderStatus({
    required String orderId,
    required UpdatePathologyOrderInput input,
  }) async =>
      null;
  @override
  Future<PathologyOrder?> uploadReportPdf({
    required String orderId,
    required String filename,
    required Uint8List bytes,
    void Function(int sent, int total)? onSendProgress,
  }) async =>
      null;
}

class _FakePharmRepo implements PharmacyRepository {
  @override
  Future<PharmacyOrder?> dispenseOrder({
    required String orderId,
    required DispenseOrderInput input,
  }) async =>
      null;
  @override
  Future<List<MedicineInventoryItem>> fetchInventory({String? search}) async =>
      const <MedicineInventoryItem>[];
  @override
  Future<List<PharmacyOrder>> fetchOrders({String? status}) async =>
      const <PharmacyOrder>[];
  @override
  Future<MedicineInventoryItem?> saveInventoryItem(SaveInventoryInput input) async =>
      null;
}

class _DynamicDoctorRepo implements DoctorRepository {
  List<DoctorQueuePatient> queue = const <DoctorQueuePatient>[
    DoctorQueuePatient(
      appointmentId: 'apt_1',
      patientName: 'Suresh',
      tokenNumber: '1',
      status: 'ARRIVED',
    ),
  ];

  @override
  Future<void> completeConsultation(String appointmentId) async {}
  @override
  Future<PrescriptionRecord?> createPrescription(CreatePrescriptionPayload p) async =>
      null;
  @override
  Future<List<DoctorQueuePatient>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
  }) async =>
      queue;
  @override
  Future<List<PatientLabReportOrder>> fetchAuthorizedLabOrders() async =>
      const <PatientLabReportOrder>[];
  @override
  Future<List<DoctorQueuePatient>> fetchDoctorQueue({
    String? doctorId,
    String? date,
  }) async =>
      queue;
  @override
  Future<LiveQueueSummary?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async =>
      null;
  @override
  Future<List<PrescriptionRecord>> fetchPrescriptions({
    String? doctorId,
    String? patientPhone,
  }) async =>
      const <PrescriptionRecord>[];
  @override
  Future<ParsedVoicePrescription> parseVoiceTranscript(String transcript) async =>
      const ParsedVoicePrescription();
  @override
  Future<List<MedicineSuggestion>> searchMedicines(String query) async =>
      const <MedicineSuggestion>[];
  @override
  Future<void> startConsultation(String appointmentId) async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('detects new queue arrivals during sync, badges Notifications tab, and shows Live Operational Alerts', (
    tester,
  ) async {
    final connectivity = _OnlineService();
    addTearDown(connectivity.dispose);
    final doctorRepo = _DynamicDoctorRepo();

    await tester.pumpWidget(
      CareSyncStaffApp(
        tokenStorage: _MemTokens(),
        onboardingStorage: _DoneOnboarding(),
        authRepository: _DoctorAuthRepo(),
        profileRepository: _FakeProfileRepo(),
        notificationsRepository: _FakeNotificationsRepo(),
        doctorRepository: doctorRepo,
        pathologyRepository: _FakeLabRepo(),
        pharmacyRepository: _FakePharmRepo(),
        connectivityService: connectivity,
        enablePeriodicSync: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Auto-Refresh'), findsOneWidget);

    // Simulate second patient arriving on next sync tick.
    doctorRepo.queue = const <DoctorQueuePatient>[
      DoctorQueuePatient(
        appointmentId: 'apt_1',
        patientName: 'Suresh',
        tokenNumber: '1',
        status: 'ARRIVED',
      ),
      DoctorQueuePatient(
        appointmentId: 'apt_2',
        patientName: 'Anjali Verma',
        tokenNumber: '2',
        status: 'ARRIVED',
      ),
    ];

    final cubit = tester.element(find.text('Doctor Console')).read<RealtimeSyncCubit>();
    await cubit.triggerSyncNow();
    await tester.pumpAndSettle();

    expect(find.text('1'), findsWidgets); // Badge count on Notifications tab

    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();

    expect(find.text('Recent Clinic Alerts'), findsOneWidget);
    expect(find.text('Patient Added to Queue'), findsOneWidget);
    expect(find.text('Anjali Verma (ARRIVED)'), findsOneWidget);
  });
}
