import 'dart:async';
import 'dart:typed_data';

import 'package:caresync_staff/app/app.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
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
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/domain/repositories/reception_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _TestTokenStorage implements TokenStorage {
  AuthTokens? _tokens;

  @override
  Future<void> clearTokens() async => _tokens = null;

  @override
  Future<String?> readAccessToken() async => _tokens?.accessToken;

  @override
  Future<String?> readRefreshToken() async => _tokens?.refreshToken;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(AuthTokens tokens) async => _tokens = tokens;
}

class _TestOnboardingStorage implements OnboardingStorage {
  _TestOnboardingStorage({this.completed = false});

  bool completed;

  @override
  Future<bool> hasCompletedOnboarding() async => completed;

  @override
  Future<void> markOnboardingCompleted() async => completed = true;
}

class _TestConnectivityService implements ConnectivityService {
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> hasNetworkConnection() async => true;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  void setOnline(bool online) => _controller.add(online);

  Future<void> dispose() => _controller.close();
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.restoredUser});

  StaffUser? restoredUser;
  bool shouldFailLogin = false;

  @override
  Future<StaffUser> login({
    required String email,
    required String password,
  }) async {
    if (shouldFailLogin) {
      throw const Failure(
        code: 'UNAUTHORIZED',
        statusCode: 401,
        message: 'Invalid clinic credentials',
      );
    }
    if (email.startsWith('admin')) {
      return const StaffUser(
        id: 'adm_1',
        name: 'Clinic Admin',
        email: 'admin@clinic.in',
        role: StaffRole.admin,
      );
    }
    return const StaffUser(
      id: 'doc_1',
      name: 'Dr. Mehta',
      email: 'mehta@clinic.in',
      role: StaffRole.doctor,
      specialization: 'General Medicine',
    );
  }

  @override
  Future<void> logout() async {
    restoredUser = null;
  }

  @override
  Future<StaffUser?> restoreSession() async => restoredUser;
}

class _FakeProfileRepository implements ProfileRepository {
  @override
  Future<ClinicProfile> fetchClinicProfile() async => const ClinicProfile(
        id: 'cl_1',
        name: 'Aarogya Care Clinic',
        phone: '011-40001234',
        address: 'Sector 14, Gurugram',
        defaultConsultationFee: 600,
        avgConsultationMinutes: 15,
        workingHoursOpen: '09:00',
        workingHoursClose: '21:00',
      );
}

class _FakeNotificationsRepository implements NotificationsRepository {
  @override
  Future<List<NotificationLogEntry>> fetchNotificationLogs({
    int limit = 50,
  }) async =>
      const <NotificationLogEntry>[
        NotificationLogEntry(
          id: 'log_1',
          recipientPhone: '9876543210',
          channel: 'WHATSAPP',
          templateName: 'BOOKING_CONFIRMATION',
          status: 'SENT',
          attemptsMade: 1,
        ),
        NotificationLogEntry(
          id: 'log_2',
          recipientPhone: '9123456789',
          channel: 'SMS',
          templateName: 'LAB_REPORT_READY',
          status: 'FAILED',
          errorMessage: 'Carrier unavailable',
          attemptsMade: 2,
        ),
      ];
}

class _FakeDoctorRepository implements DoctorRepository {
  @override
  Future<void> completeConsultation(String appointmentId) async {}

  @override
  Future<PrescriptionRecord?> createPrescription(
    CreatePrescriptionPayload payload,
  ) async =>
      PrescriptionRecord(id: 'rx_1', appointmentId: payload.appointmentId);

  @override
  Future<List<DoctorQueuePatient>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
  }) async =>
      const <DoctorQueuePatient>[
        DoctorQueuePatient(
          appointmentId: 'apt_1',
          patientName: 'Suresh',
          patientPhone: '9876543210',
          tokenNumber: '1',
          slotTime: '10:15',
          status: 'ARRIVED',
        ),
      ];

  @override
  Future<List<PatientLabReportOrder>> fetchAuthorizedLabOrders() async =>
      const <PatientLabReportOrder>[];

  @override
  Future<List<DoctorQueuePatient>> fetchDoctorQueue({
    String? doctorId,
    String? date,
  }) async =>
      const <DoctorQueuePatient>[
        DoctorQueuePatient(
          appointmentId: 'apt_1',
          patientName: 'Suresh',
          patientPhone: '9876543210',
          tokenNumber: '1',
          slotTime: '10:15',
          status: 'ARRIVED',
        ),
      ];

  @override
  Future<LiveQueueSummary?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async =>
      const LiveQueueSummary(
        doctorId: 'doc_1',
        currentToken: '1',
        waitingCount: 1,
        estimatedWaitMinutes: 10,
        avgPaceMinutes: 12,
      );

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

class _FakePathologyRepository implements PathologyRepository {
  @override
  Future<List<PathologyOrder>> fetchOrders({String? status}) async =>
      const <PathologyOrder>[
        PathologyOrder(
          id: 'ord_1',
          patientName: 'Sunita Devi',
          patientPhone: '9876543210',
          doctorName: 'Dr. Mehta',
          overallStatus: 'PENDING',
          hasAbnormal: false,
          tests: <PathologyTestItem>[
            PathologyTestItem(
              testName: 'CBC',
              urgency: 'URGENT',
              status: 'PENDING',
              isAbnormal: false,
            ),
          ],
        ),
      ];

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

class _FakePharmacyRepository implements PharmacyRepository {
  @override
  Future<PharmacyOrder?> dispenseOrder({
    required String orderId,
    required DispenseOrderInput input,
  }) async =>
      null;

  @override
  Future<List<MedicineInventoryItem>> fetchInventory({String? search}) async =>
      const <MedicineInventoryItem>[
        MedicineInventoryItem(
          id: 'm1',
          name: 'Paracetamol 650mg',
          mrp: 30,
          purchasePrice: 12,
          stockQuantity: 4,
          reorderLevel: 10,
          isLowStock: true,
        ),
      ];

  @override
  Future<List<PharmacyOrder>> fetchOrders({String? status}) async =>
      const <PharmacyOrder>[
        PharmacyOrder(
          id: 'rx_1',
          patientName: 'Meera Joshi',
          patientPhone: '9876543210',
          status: 'PENDING',
          items: <PharmacyOrderItem>[
            PharmacyOrderItem(name: 'Paracetamol 650mg', quantity: 2),
          ],
        ),
      ];

  @override
  Future<MedicineInventoryItem?> saveInventoryItem(SaveInventoryInput input) async =>
      null;
}

class _FakeReceptionRepository implements ReceptionRepository {
  @override
  Future<ReceptionAppointment?> bookAppointment(BookAppointmentInput input) async =>
      null;

  @override
  Future<void> cancelAppointment(String appointmentId) async {}

  @override
  Future<CreatedPaymentOutcome> createPayment(CreatePaymentInput input) async =>
      const CreatedPaymentOutcome(
        id: 'tx_1',
        referenceType: 'CONSULTATION',
        amount: 500,
        paymentMethod: 'CASH',
        paymentStatus: 'PAID',
      );

  @override
  Future<List<ReceptionAppointment>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
    String? patientPhone,
  }) async =>
      const <ReceptionAppointment>[
        ReceptionAppointment(
          id: 'apt_rec_1',
          patientName: 'Ananya Verma',
          patientPhone: '9876543210',
          slotTime: '11:00',
          tokenNumber: '7',
          status: 'BOOKED',
        ),
      ];

  @override
  Future<List<AppointmentSlotOption>> fetchAvailableSlots({
    required String doctorId,
    required String date,
  }) async =>
      const <AppointmentSlotOption>[];

  @override
  Future<List<DoctorOption>> fetchDoctors() async => const <DoctorOption>[
        DoctorOption(id: 'doc_1', name: 'Dr. Mehta', isActive: true),
      ];

  @override
  Future<ReceptionLiveQueueSnapshot?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async =>
      const ReceptionLiveQueueSnapshot(
        doctorId: 'doc_1',
        currentToken: '6',
        waitingCount: 3,
        estimatedWaitMinutes: 15,
      );

  @override
  Future<List<BillingTransactionItem>> fetchTransactions({
    String? paymentStatus,
    String? referenceType,
  }) async =>
      const <BillingTransactionItem>[];

  @override
  Future<QrCheckInOutcome> submitQrCheckIn(QrCheckInInput input) async =>
      const QrCheckInOutcome(message: 'Checked in');
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'walks through onboarding, validates login, handles 401, renders Doctor Console, navigates bottom tabs, and logs out',
    (tester) async {
      final connectivity = _TestConnectivityService();
      addTearDown(connectivity.dispose);
      final authRepo = _FakeAuthRepository()..shouldFailLogin = true;
      final onboarding = _TestOnboardingStorage(completed: false);

      await tester.pumpWidget(
        CareSyncStaffApp(
          tokenStorage: _TestTokenStorage(),
          onboardingStorage: onboarding,
          authRepository: authRepo,
          profileRepository: _FakeProfileRepository(),
          notificationsRepository: _FakeNotificationsRepository(),
          doctorRepository: _FakeDoctorRepository(),
          pathologyRepository: _FakePathologyRepository(),
          pharmacyRepository: _FakePharmacyRepository(),
          connectivityService: connectivity,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Consult & Write Your Way'), findsOneWidget);
      await tester.tap(find.text('Skip'));
      await tester.pumpAndSettle();

      expect(find.text('Staff Sign In'), findsOneWidget);
      await tester.tap(find.text('Sign In to CareSync'));
      await tester.pumpAndSettle();
      expect(find.text('Email address is required.'), findsOneWidget);

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'mehta@clinic.in');
      await tester.enterText(fields.at(1), 'StrongPass1!');
      await tester.tap(find.text('Sign In to CareSync'));
      await tester.pumpAndSettle();
      expect(find.text('Invalid clinic credentials'), findsOneWidget);

      authRepo.shouldFailLogin = false;
      await tester.tap(find.text('Sign In to CareSync'));
      await tester.pumpAndSettle();

      expect(find.text('Doctor Console'), findsOneWidget);
      expect(find.text('Aarogya Care Clinic'), findsOneWidget);
      expect(find.text('Live OPD Queue Pace'), findsOneWidget);

      // Navigate via bottom shell to Notifications tab.
      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();
      expect(find.text('Notifications & Alerts'), findsOneWidget);
      expect(find.text('BOOKING_CONFIRMATION'), findsOneWidget);
      expect(find.text('••••3210'), findsOneWidget);

      // Filter by SMS channel.
      await tester.tap(find.widgetWithText(ChoiceChip, 'SMS'));
      await tester.pumpAndSettle();
      expect(find.text('BOOKING_CONFIRMATION'), findsNothing);
      expect(find.text('LAB_REPORT_READY'), findsOneWidget);

      // Navigate via bottom shell to Profile tab and verify Clinic details + Logout.
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Assigned Clinic'), findsOneWidget);
      expect(find.text('09:00 – 21:00'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Sign Out'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sign Out').last);
      await tester.pumpAndSettle();

      expect(find.text('Staff Sign In'), findsOneWidget);
      expect(find.text('You have been signed out securely.'), findsOneWidget);
    },
  );

  testWidgets('routes ADMIN user to Web Portal Role notice screen', (
    tester,
  ) async {
    final connectivity = _TestConnectivityService();
    addTearDown(connectivity.dispose);
    final authRepo = _FakeAuthRepository();

    await tester.pumpWidget(
      CareSyncStaffApp(
        tokenStorage: _TestTokenStorage(),
        onboardingStorage: _TestOnboardingStorage(completed: true),
        authRepository: authRepo,
        profileRepository: _FakeProfileRepository(),
        notificationsRepository: _FakeNotificationsRepository(),
        doctorRepository: _FakeDoctorRepository(),
        pathologyRepository: _FakePathologyRepository(),
        pharmacyRepository: _FakePharmacyRepository(),
        connectivityService: connectivity,
        enablePeriodicSync: false,
      ),
    );
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'admin@clinic.in');
    await tester.enterText(fields.at(1), 'StrongPass1!');
    await tester.tap(find.text('Sign In to CareSync'));
    await tester.pumpAndSettle();

    expect(find.text('Use CareSync Web Portal'), findsOneWidget);
    expect(find.textContaining('ADMIN'), findsOneWidget);
  });

  testWidgets('restores LAB_TECH session on cold launch directly to Lab Portal', (
    tester,
  ) async {
    final connectivity = _TestConnectivityService();
    addTearDown(connectivity.dispose);
    final authRepo = _FakeAuthRepository(
      restoredUser: const StaffUser(
        id: 'lab_1',
        name: 'Priya Verma',
        email: 'priya@clinic.in',
        role: StaffRole.labTech,
      ),
    );

    await tester.pumpWidget(
      CareSyncStaffApp(
        tokenStorage: _TestTokenStorage(),
        onboardingStorage: _TestOnboardingStorage(completed: true),
        authRepository: authRepo,
        profileRepository: _FakeProfileRepository(),
        notificationsRepository: _FakeNotificationsRepository(),
        doctorRepository: _FakeDoctorRepository(),
        pathologyRepository: _FakePathologyRepository(),
        pharmacyRepository: _FakePharmacyRepository(),
        connectivityService: connectivity,
        enablePeriodicSync: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pathology Portal'), findsOneWidget);
    expect(find.textContaining('Priya Verma'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sunita Devi'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sunita Devi'), findsOneWidget);
  });

  testWidgets('restores PHARMACIST session directly to Pharmacy Desk', (
    tester,
  ) async {
    final connectivity = _TestConnectivityService();
    addTearDown(connectivity.dispose);
    final authRepo = _FakeAuthRepository(
      restoredUser: const StaffUser(
        id: 'ph_1',
        name: 'Vikram Singh',
        email: 'vikram@clinic.in',
        role: StaffRole.pharmacist,
      ),
    );

    await tester.pumpWidget(
      CareSyncStaffApp(
        tokenStorage: _TestTokenStorage(),
        onboardingStorage: _TestOnboardingStorage(completed: true),
        authRepository: authRepo,
        profileRepository: _FakeProfileRepository(),
        notificationsRepository: _FakeNotificationsRepository(),
        doctorRepository: _FakeDoctorRepository(),
        pathologyRepository: _FakePathologyRepository(),
        pharmacyRepository: _FakePharmacyRepository(),
        connectivityService: connectivity,
        enablePeriodicSync: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pharmacy Desk'), findsOneWidget);
    expect(find.textContaining('Vikram Singh'), findsOneWidget);
    expect(find.text('Meera Joshi'), findsOneWidget);
  });

  testWidgets('restores RECEPTIONIST session directly to Reception Desk', (
    tester,
  ) async {
    final connectivity = _TestConnectivityService();
    addTearDown(connectivity.dispose);
    final authRepo = _FakeAuthRepository(
      restoredUser: const StaffUser(
        id: 'rec_1',
        name: 'Pooja Deshmukh',
        email: 'pooja@clinic.in',
        role: StaffRole.receptionist,
      ),
    );

    await tester.pumpWidget(
      CareSyncStaffApp(
        tokenStorage: _TestTokenStorage(),
        onboardingStorage: _TestOnboardingStorage(completed: true),
        authRepository: authRepo,
        profileRepository: _FakeProfileRepository(),
        notificationsRepository: _FakeNotificationsRepository(),
        doctorRepository: _FakeDoctorRepository(),
        pathologyRepository: _FakePathologyRepository(),
        pharmacyRepository: _FakePharmacyRepository(),
        receptionRepository: _FakeReceptionRepository(),
        connectivityService: connectivity,
        enablePeriodicSync: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reception Desk'), findsOneWidget);
    expect(find.textContaining('Pooja Deshmukh'), findsOneWidget);
    final verticalList = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ).first;
    await tester.scrollUntilVisible(
      find.text('Ananya Verma'),
      200,
      scrollable: verticalList,
    );
    expect(find.text('Ananya Verma'), findsOneWidget);
  });
}
