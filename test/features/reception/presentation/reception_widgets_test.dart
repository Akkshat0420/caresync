import 'package:caresync_staff/app/theme/app_theme.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/storage/onboarding_storage.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:caresync_staff/features/profile/domain/repositories/profile_repository.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/domain/repositories/reception_repository.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_cubit.dart';
import 'package:caresync_staff/features/reception/presentation/pages/reception_desk_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeConnectivity implements ConnectivityService {
  @override
  Future<bool> hasNetworkConnection() async => true;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

class _FakeOnboarding implements OnboardingStorage {
  @override
  Future<bool> hasCompletedOnboarding() async => true;

  @override
  Future<void> markOnboardingCompleted() async {}
}

class _FakeAuthRepo implements AuthRepository {
  @override
  Future<StaffUser> login({
    required String email,
    required String password,
  }) async =>
      _recUser;

  @override
  Future<void> logout() async {}

  @override
  Future<StaffUser?> restoreSession() async => _recUser;

  static const _recUser = StaffUser(
    id: 'rec_1',
    name: 'Pooja Deshmukh',
    email: 'pooja@clinic.in',
    role: StaffRole.receptionist,
  );
}

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<ClinicProfile> fetchClinicProfile() async => const ClinicProfile(
        id: 'clinic_1',
        name: 'CareSync Medical',
        defaultConsultationFee: 500,
        qrSecret: 'gate-qr-99',
      );
}

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'rec-jwt';

  @override
  Future<String?> readRefreshToken() async => 'ref';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'rec-jwt', refreshToken: 'ref');

  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _FakeReceptionRepo implements ReceptionRepository {
  final List<ReceptionAppointment> appointments = <ReceptionAppointment>[
    const ReceptionAppointment(
      id: 'apt_1',
      doctorId: 'doc_1',
      doctorName: 'Dr. Sharma',
      patientName: 'Riya Mehta',
      patientPhone: '9876543210',
      slotTime: '10:00',
      tokenNumber: '1',
      status: 'BOOKED',
    ),
  ];

  final List<BillingTransactionItem> transactions = <BillingTransactionItem>[
    const BillingTransactionItem(
      id: 'tx_1',
      referenceType: 'CONSULTATION',
      patientName: 'Riya Mehta',
      patientPhone: '9876543210',
      amount: 500,
      paymentMethod: 'CASH',
      paymentStatus: 'PAID',
    ),
  ];

  String? cancelledId;
  BookAppointmentInput? lastBooked;
  QrCheckInInput? lastQr;
  CreatePaymentInput? lastPayment;

  @override
  Future<List<DoctorOption>> fetchDoctors() async => const <DoctorOption>[
        DoctorOption(
          id: 'doc_1',
          name: 'Dr. Sharma',
          specialization: 'Physician',
          isActive: true,
        ),
      ];

  @override
  Future<List<ReceptionAppointment>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
    String? patientPhone,
  }) async =>
      List<ReceptionAppointment>.from(appointments);

  @override
  Future<List<AppointmentSlotOption>> fetchAvailableSlots({
    required String doctorId,
    required String date,
  }) async =>
      const <AppointmentSlotOption>[
        AppointmentSlotOption(
          slotTime: '10:30',
          available: true,
          remainingCapacity: 2,
        ),
      ];

  @override
  Future<ReceptionLiveQueueSnapshot?> fetchLiveQueue({
    required String doctorId,
    String? date,
  }) async =>
      const ReceptionLiveQueueSnapshot(
        doctorId: 'doc_1',
        currentToken: '1',
        waitingCount: 2,
        estimatedWaitMinutes: 12,
        entries: <ReceptionAppointment>[
          ReceptionAppointment(
            id: 'apt_1',
            patientName: 'Riya Mehta',
            tokenNumber: '1',
            slotTime: '10:00',
            status: 'ARRIVED',
          ),
        ],
      );

  @override
  Future<ReceptionAppointment?> bookAppointment(
    BookAppointmentInput input,
  ) async {
    lastBooked = input;
    final added = ReceptionAppointment(
      id: 'apt_2',
      doctorId: input.doctorId,
      doctorName: 'Dr. Sharma',
      patientName: input.patientName,
      patientPhone: input.patientPhone,
      slotTime: input.slotTime,
      tokenNumber: '2',
      status: 'BOOKED',
    );
    appointments.add(added);
    return added;
  }

  @override
  Future<void> cancelAppointment(String appointmentId) async {
    cancelledId = appointmentId;
  }

  @override
  Future<QrCheckInOutcome> submitQrCheckIn(QrCheckInInput input) async {
    lastQr = input;
    return const QrCheckInOutcome(
      message: 'Checked in successfully.',
      appointmentId: 'apt_1',
      tokenNumber: '1',
      status: 'ARRIVED',
    );
  }

  @override
  Future<List<BillingTransactionItem>> fetchTransactions({
    String? paymentStatus,
    String? referenceType,
  }) async =>
      List<BillingTransactionItem>.from(transactions);

  @override
  Future<CreatedPaymentOutcome> createPayment(CreatePaymentInput input) async {
    lastPayment = input;
    return CreatedPaymentOutcome(
      id: 'tx_2',
      referenceType: input.referenceType,
      referenceId: input.referenceId,
      patientName: input.patientName,
      patientPhone: input.patientPhone,
      amount: input.amount,
      paymentMethod: input.paymentMethod,
      paymentStatus: 'PENDING',
      upiQrPayload: 'upi://pay?pa=clinic@upi&am=${input.amount}',
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'ReceptionDeskPage books appointment, checks live queue, runs QR check-in, records payment, and confirms cancel',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repo = _FakeReceptionRepo();
    final authBloc = AuthBloc(
      authRepository: _FakeAuthRepo(),
      onboardingStorage: _FakeOnboarding(),
    )..add(const AuthStarted());
    addTearDown(authBloc.close);

    final connectivity = ConnectivityCubit(
      connectivityService: _FakeConnectivity(),
    )..initialize();
    addTearDown(connectivity.close);

    final clinicCubit = ClinicContextCubit(
      profileRepository: _FakeProfileRepo(),
    )..loadClinic();
    addTearDown(clinicCubit.close);

    final receptionCubit = ReceptionDashboardCubit(repository: repo)
      ..loadDashboard();
    addTearDown(receptionCubit.close);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: <RepositoryProvider<dynamic>>[
          RepositoryProvider<TokenStorage>.value(value: _FakeTokenStorage()),
          RepositoryProvider<ReceptionRepository>.value(value: repo),
        ],
        child: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<ConnectivityCubit>.value(value: connectivity),
            BlocProvider<ClinicContextCubit>.value(value: clinicCubit),
            BlocProvider<ReceptionDashboardCubit>.value(value: receptionCubit),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const ReceptionDeskPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Reception Desk'), findsOneWidget);
    expect(find.text('Riya Mehta'), findsOneWidget);

    // Book Appointment flow
    await tester.tap(find.text('Book Appointment'));
    await tester.pumpAndSettle();
    expect(find.text('10:30 (2)'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full name'),
      'Kabir Nair',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, '10-digit mobile number'),
      '9988776655',
    );
    await tester.ensureVisible(find.text('Confirm Booking'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm Booking'));
    await tester.pumpAndSettle();
    expect(repo.lastBooked?.patientName, 'Kabir Nair');
    final verticalList = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    ).first;
    await tester.scrollUntilVisible(
      find.text('Kabir Nair'),
      200,
      scrollable: verticalList,
    );
    expect(find.text('Kabir Nair'), findsOneWidget);

    // QR Check-in flow from appointment card
    await tester.ensureVisible(find.text('Check In').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check In').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Mark Patient Arrived'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark Patient Arrived'));
    await tester.pumpAndSettle();
    expect(repo.lastQr?.qrSecret, 'gate-qr-99');

    // Cancel requires confirmation dialog
    await tester.ensureVisible(find.text('Cancel').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel').first);
    await tester.pumpAndSettle();
    expect(find.text('Cancel Appointment?'), findsOneWidget);
    await tester.tap(find.text('Cancel Visit'));
    await tester.pumpAndSettle();
    expect(repo.cancelledId, 'apt_1');

    // Switch to Live Queue tab
    await tester.tap(find.text('Live Queue'));
    await tester.pumpAndSettle();
    expect(find.text('Live Smart Queue'), findsOneWidget);
    expect(find.text('~12m'), findsOneWidget);

    // Switch to Billing & QR tab & create UPI payment
    await tester.tap(find.text('Billing & QR'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Collect Payment'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Appointment or Order ID'),
      'apt_1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Patient full name'),
      'Riya Mehta',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile number'),
      '9876543210',
    );
    await tester.tap(find.widgetWithText(ChoiceChip, 'UPI'));
    await tester.pump();
    await tester.ensureVisible(find.text('Generate Bill / Record Payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Generate Bill / Record Payment'));
    await tester.pumpAndSettle();
    expect(repo.lastPayment?.paymentMethod, 'UPI');
    expect(find.text('Payment Details'), findsOneWidget);
  });
}
