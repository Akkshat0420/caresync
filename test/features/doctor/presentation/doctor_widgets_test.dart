import 'dart:async';
import 'dart:convert';

import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/storage/onboarding_storage.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:caresync_staff/features/doctor/presentation/pages/doctor_consultation_page.dart';
import 'package:caresync_staff/features/doctor/presentation/utils/parcha_pdf_exporter.dart';
import 'package:caresync_staff/features/doctor/presentation/widgets/digital_writing_board.dart';
import 'package:caresync_staff/features/doctor/presentation/widgets/parcha_preview_sheet.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:caresync_staff/features/profile/domain/repositories/profile_repository.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeConnectivity implements ConnectivityService {
  final _c = StreamController<bool>.broadcast();
  @override
  Future<bool> hasNetworkConnection() async => true;
  @override
  Stream<bool> get onStatusChanged => _c.stream;
  Future<void> dispose() => _c.close();
}

class _FakeTokenStorage implements TokenStorage {
  @override
  Future<void> clearTokens() async {}
  @override
  Future<String?> readAccessToken() async => 'acc';
  @override
  Future<String?> readRefreshToken() async => 'ref';
  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'acc', refreshToken: 'ref');
  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _FakeOnboarding implements OnboardingStorage {
  @override
  Future<bool> hasCompletedOnboarding() async => true;
  @override
  Future<void> markOnboardingCompleted() async {}
}

class _FakeAuthRepo implements AuthRepository {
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
  Future<ClinicProfile> fetchClinicProfile() async => const ClinicProfile(
        name: 'Aarogya Clinic',
        phone: '011-40001234',
        workingHoursOpen: '09:00',
        workingHoursClose: '21:00',
      );
}

class _FakeDoctorRepo implements DoctorRepository {
  CreatePrescriptionPayload? lastSubmitted;

  @override
  Future<void> completeConsultation(String appointmentId) async {}

  @override
  Future<PrescriptionRecord?> createPrescription(
    CreatePrescriptionPayload payload,
  ) async {
    lastSubmitted = payload;
    return PrescriptionRecord(id: 'rx_99', appointmentId: payload.appointmentId);
  }

  @override
  Future<List<DoctorQueuePatient>> fetchAppointments({
    String? doctorId,
    String? date,
    String? status,
  }) async =>
      const <DoctorQueuePatient>[];

  @override
  Future<List<PatientLabReportOrder>> fetchAuthorizedLabOrders() async =>
      const <PatientLabReportOrder>[
        PatientLabReportOrder(
          id: 'lab_1',
          appointmentId: 'apt_1',
          patientName: 'Suresh',
          overallStatus: 'COMPLETED',
          hasAbnormal: true,
          tests: <PatientLabTestSummary>[
            PatientLabTestSummary(
              testName: 'HbA1c',
              status: 'COMPLETED',
              isAbnormal: true,
              resultValue: '8.2%',
              referenceRange: '<5.7%',
            ),
          ],
        ),
      ];

  @override
  Future<List<DoctorQueuePatient>> fetchDoctorQueue({
    String? doctorId,
    String? date,
  }) async =>
      const <DoctorQueuePatient>[];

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
      const <PrescriptionRecord>[
        PrescriptionRecord(
          id: 'rx_prev',
          diagnosis: 'Mild Gastritis',
          chiefComplaints: <String>['Acidity'],
        ),
      ];

  @override
  Future<ParsedVoicePrescription> parseVoiceTranscript(String transcript) async =>
      const ParsedVoicePrescription(
        chiefComplaints: <String>['Fever 3 days'],
        diagnosis: 'Viral Pyrexia',
        medicines: <PrescriptionMedicine>[
          PrescriptionMedicine(
            name: 'Paracetamol 650mg',
            dosage: '650mg',
            frequency: 'BD',
            durationDays: 5,
          ),
        ],
      );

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

  testWidgets('DigitalWritingBoard supports finger and stylus with palm rejection', (
    tester,
  ) async {
    final controller = DigitalBoardController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: DigitalWritingBoard(
              controller: controller,
              patientName: 'Suresh',
            ),
          ),
        ),
      ),
    );

    final box = find.byKey(const ValueKey<String>('digital_writing_canvas'));
    final topLeft = tester.getTopLeft(box) + const Offset(40, 60);

    // 1. Finger stroke draws in Finger + Stylus mode.
    final finger = await tester.startGesture(
      topLeft,
      kind: PointerDeviceKind.touch,
    );
    await finger.moveBy(const Offset(35, 18));
    await finger.up();
    await tester.pump();
    expect(controller.strokeCount, 1);

    // 2. Stylus / pen stroke also draws smoothly.
    final pen = await tester.startGesture(
      topLeft + const Offset(0, 40),
      kind: PointerDeviceKind.stylus,
    );
    await pen.moveBy(const Offset(45, 22));
    await pen.up();
    await tester.pump();
    expect(controller.strokeCount, 2);

    // 3. Enabling Stylus Palm Rejection ignores finger touches while allowing stylus!
    await tester.tap(find.text('Stylus Palm Rejection'));
    await tester.pump();

    final ignoredFinger = await tester.startGesture(
      topLeft + const Offset(10, 80),
      kind: PointerDeviceKind.touch,
    );
    await ignoredFinger.moveBy(const Offset(25, 10));
    await ignoredFinger.up();
    await tester.pump();
    expect(controller.strokeCount, 2);

    final acceptedPen = await tester.startGesture(
      topLeft + const Offset(10, 80),
      kind: PointerDeviceKind.stylus,
    );
    await acceptedPen.moveBy(const Offset(25, 10));
    await acceptedPen.up();
    await tester.pump();
    expect(controller.strokeCount, 3);

    // Undo and Clear controls.
    await tester.tap(find.byTooltip('Undo stroke'));
    await tester.pump();
    expect(controller.strokeCount, 2);

    await tester.tap(find.byTooltip('Clear board'));
    await tester.pump();
    expect(controller.strokeCount, 0);
  });

  testWidgets('ParchaPreviewView blocks submit until explicit doctor attestation', (
    tester,
  ) async {
    var submitted = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ParchaPreviewView(
              patient: const DoctorQueuePatient(
                appointmentId: 'apt_1',
                patientName: 'Suresh',
                status: 'IN_CONSULTATION',
              ),
              payload: const CreatePrescriptionPayload(
                appointmentId: 'apt_1',
                diagnosis: 'Viral Fever',
              ),
              digitalBoardStrokes: 2,
              isSubmitting: false,
              onSubmit: () => submitted = true,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Confirm & Route Digital Parcha'));
    await tester.pump();
    expect(submitted, isFalse);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Confirm & Route Digital Parcha'));
    await tester.pump();
    expect(submitted, isTrue);
  });

  testWidgets('DoctorConsultationPage composes Voice AI review + Board + Attested Submit', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final connectivity = _FakeConnectivity();
    addTearDown(connectivity.dispose);
    final doctorRepo = _FakeDoctorRepo();
    final authBloc = AuthBloc(
      authRepository: _FakeAuthRepo(),
      onboardingStorage: _FakeOnboarding(),
    )..add(const AuthStarted());
    addTearDown(authBloc.close);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: <RepositoryProvider<dynamic>>[
          RepositoryProvider<TokenStorage>.value(value: _FakeTokenStorage()),
          RepositoryProvider<DoctorRepository>.value(value: doctorRepo),
        ],
        child: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<ConnectivityCubit>(
              create: (_) =>
                  ConnectivityCubit(connectivityService: connectivity)
                    ..initialize(),
            ),
            BlocProvider<ClinicContextCubit>(
              create: (_) =>
                  ClinicContextCubit(profileRepository: _FakeProfileRepo())
                    ..loadClinic(),
            ),
          ],
          child: const MaterialApp(
            home: DoctorConsultationPage(
              patient: DoctorQueuePatient(
                appointmentId: 'apt_1',
                patientName: 'Suresh Nair',
                patientPhone: '9876543210',
                tokenNumber: '1',
                status: 'ARRIVED',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // History tab shows abnormal lab & previous rx.
    expect(find.textContaining('HbA1c: 8.2%'), findsOneWidget);
    expect(find.text('Mild Gastritis'), findsOneWidget);

    // Switch to Digital Parcha tab -> Board mode and draw horizontally with finger.
    await tester.tap(find.text('Digital Parcha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Board'));
    await tester.pumpAndSettle();

    final boardCanvas =
        find.byKey(const ValueKey<String>('digital_writing_canvas'));
    await tester.ensureVisible(boardCanvas);
    await tester.pumpAndSettle();
    final boardCenter = tester.getCenter(boardCanvas);
    final fingerStroke = await tester.startGesture(
      boardCenter + const Offset(60, 0),
      kind: PointerDeviceKind.touch,
    );
    await fingerStroke.moveBy(const Offset(-140, 8));
    await fingerStroke.up();
    await tester.pumpAndSettle();

    // Horizontal finger stroke must draw ink and NEVER swipe TabBarView away from Board.
    await tester.ensureVisible(find.text('1 stroke(s)'));
    await tester.pumpAndSettle();
    expect(find.text('Digital Prescription Pad'), findsOneWidget);
    expect(find.text('Aarogya Clinic'), findsOneWidget);
    expect(find.text('Dr. Mehta'), findsOneWidget);
    expect(find.text('Timings: 09:00 – 21:00'), findsOneWidget);
    expect(find.text('1 stroke(s)'), findsOneWidget);

    final builderList = find.descendant(
      of: find.byKey(const ValueKey<String>('doctor_builder_list')),
      matching: find.byType(Scrollable),
    ).first;

    // Optional Pharmacy & Lab selection directly inside Board mode.
    await tester.scrollUntilVisible(
      find.text('Needs Medicines (Pharmacy)'),
      250,
      scrollable: builderList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Needs Medicines (Pharmacy)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Paracetamol 650mg'),
      250,
      scrollable: builderList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Paracetamol 650mg'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Needs Lab Tests (Pathology)'),
      -200,
      scrollable: builderList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Needs Lab Tests (Pathology)'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('CBC'),
      250,
      scrollable: builderList,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('CBC'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Medicines (1) · Pharmacy'),
      -200,
      scrollable: builderList,
    );
    await tester.pumpAndSettle();
    expect(find.text('Medicines (1) · Pharmacy'), findsOneWidget);
    expect(find.text('Lab Tests (1) · Pathology'), findsOneWidget);

    // Scroll back to top of Builder ListView (avoiding the ink canvas) and switch to Voice AI mode.
    final listElement = tester.element(builderList) as StatefulElement;
    (listElement.state as ScrollableState).position.jumpTo(0);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voice AI'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField).first,
      'Bukhar 3 din se, Paracetamol 650mg',
    );
    await tester.ensureVisible(find.text('Parse Hinglish AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Parse Hinglish AI'));
    await tester.pumpAndSettle();

    // Verify AI suggestions require explicit Approve & Apply.
    expect(
      find.text('AI-Parsed Suggestions — Review Before Applying'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Approve & Apply'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Approve & Apply'));
    await tester.pumpAndSettle();
    expect(find.text('Viral Pyrexia'), findsOneWidget);

    // Go to Preview & Sign, verify ink preview & printable button, attest, and submit.
    await tester.tap(find.text('Preview & Sign'));
    await tester.pumpAndSettle();

    expect(find.byType(DigitalInkPreview), findsOneWidget);
    expect(find.text('Save / Print Parcha PDF'), findsOneWidget);

    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.ensureVisible(find.text('Confirm & Route Digital Parcha'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirm & Route Digital Parcha'));
    await tester.pumpAndSettle();

    expect(doctorRepo.lastSubmitted?.diagnosis, 'Viral Pyrexia');
    expect(
      doctorRepo.lastSubmitted?.medicines.any((m) => m.name == 'Paracetamol 650mg'),
      isTrue,
    );
    expect(
      doctorRepo.lastSubmitted?.labTests.any((t) => t.testName == 'CBC'),
      isTrue,
    );
    expect(find.text('Digital Parcha Saved & Auto-Routed'), findsOneWidget);
  });

  test('ParchaPdfExporter generates valid %PDF-1.4 printable Clinic Parcha bytes',
      () async {
    final pdf = await ParchaPdfExporter.buildPrintableParchaPdf(
      patient: const DoctorQueuePatient(
        appointmentId: 'apt_pdf_1',
        patientName: 'Suresh Nair',
        tokenNumber: '4',
        status: 'IN_CONSULTATION',
      ),
      payload: const CreatePrescriptionPayload(
        appointmentId: 'apt_pdf_1',
        diagnosis: 'Viral Pyrexia',
        medicines: <PrescriptionMedicine>[
          PrescriptionMedicine(name: 'Paracetamol 650mg', dosage: '650mg'),
        ],
        labTests: <PrescriptionLabTest>[
          PrescriptionLabTest(testName: 'CBC'),
        ],
      ),
      strokes: const <InkStroke>[
        InkStroke(
          points: <InkPoint>[
            InkPoint(offset: Offset(20, 40)),
            InkPoint(offset: Offset(120, 60)),
          ],
          color: Color(0xFF273330),
          baseWidth: 2.6,
          deviceKind: PointerDeviceKind.stylus,
        ),
      ],
      clinicName: 'Aarogya Clinic',
      clinicHours: '09:00 – 21:00',
      doctorName: 'Dr. Mehta',
      visitDate: '2026-12-19',
    );

    expect(ascii.decode(pdf.sublist(0, 5)), '%PDF-');
    expect(ascii.decode(pdf.sublist(pdf.length - 8)).trim(), endsWith('%%EOF'));
  });
}
