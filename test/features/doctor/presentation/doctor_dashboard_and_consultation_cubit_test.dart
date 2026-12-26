import 'package:bloc_test/bloc_test.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/consultation_cubit.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/doctor_dashboard_cubit.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/doctor_dashboard_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockDoctorRepository extends Mock implements DoctorRepository {}

void main() {
  late MockDoctorRepository repo;

  const arrivedPatient = DoctorQueuePatient(
    appointmentId: 'apt_1',
    patientName: 'Suresh Nair',
    patientPhone: '9876543210',
    tokenNumber: '1',
    status: 'ARRIVED',
  );

  const completedPatient = DoctorQueuePatient(
    appointmentId: 'apt_2',
    patientName: 'Kavita Verma',
    patientPhone: '9111122222',
    tokenNumber: '2',
    status: 'COMPLETED',
  );

  setUpAll(() {
    registerFallbackValue(
      const CreatePrescriptionPayload(appointmentId: 'apt_1'),
    );
  });

  setUp(() {
    repo = MockDoctorRepository();
  });

  group('DoctorDashboardCubit', () {
    blocTest<DoctorDashboardCubit, DoctorDashboardState>(
      'loads queue, appointments, live pace, and abnormal lab alerts',
      build: () {
        when(() => repo.fetchDoctorQueue(doctorId: 'doc_1', date: any(named: 'date')))
            .thenAnswer((_) async => const <DoctorQueuePatient>[arrivedPatient]);
        when(() => repo.fetchAppointments(doctorId: 'doc_1', date: any(named: 'date')))
            .thenAnswer((_) async => const <DoctorQueuePatient>[
                  arrivedPatient,
                  completedPatient,
                ]);
        when(() => repo.fetchLiveQueue(doctorId: 'doc_1', date: any(named: 'date')))
            .thenAnswer((_) async => const LiveQueueSummary(
                  doctorId: 'doc_1',
                  currentToken: '1',
                  waitingCount: 1,
                  estimatedWaitMinutes: 10,
                  avgPaceMinutes: 12,
                ));
        when(() => repo.fetchAuthorizedLabOrders()).thenAnswer(
          (_) async => const <PatientLabReportOrder>[
            PatientLabReportOrder(
              id: 'lab_1',
              appointmentId: 'apt_1',
              patientName: 'Suresh Nair',
              overallStatus: 'COMPLETED',
              hasAbnormal: true,
              tests: <PatientLabTestSummary>[
                PatientLabTestSummary(
                  testName: 'HbA1c',
                  status: 'COMPLETED',
                  isAbnormal: true,
                  resultValue: '8.4%',
                  referenceRange: '<5.7%',
                ),
              ],
            ),
          ],
        );
        return DoctorDashboardCubit(repository: repo);
      },
      act: (cubit) => cubit.loadDashboard(doctorId: 'doc_1'),
      verify: (cubit) {
        expect(cubit.state.totalTodayCount, 2);
        expect(cubit.state.pendingArrivedCount, 1);
        expect(cubit.state.completedCount, 1);
        expect(cubit.state.abnormalLabAlerts.length, 1);
        expect(cubit.state.liveQueue?.currentToken, '1');
      },
    );
  });

  group('ConsultationCubit', () {
    test('loads patient context, parses voice safely, and submits parcha', () async {
      when(() => repo.fetchPrescriptions(patientPhone: '9876543210')).thenAnswer(
        (_) async => const <PrescriptionRecord>[
          PrescriptionRecord(id: 'rx_old', diagnosis: 'Seasonal allergy'),
        ],
      );
      when(() => repo.fetchAuthorizedLabOrders()).thenAnswer(
        (_) async => const <PatientLabReportOrder>[
          PatientLabReportOrder(
            id: 'lab_1',
            appointmentId: 'apt_1',
            patientName: 'Suresh Nair',
            overallStatus: 'COMPLETED',
            hasAbnormal: true,
          ),
        ],
      );
      when(() => repo.parseVoiceTranscript('Bukhar 3 din')).thenAnswer(
        (_) async => const ParsedVoicePrescription(diagnosis: 'Viral Fever'),
      );
      when(() => repo.createPrescription(any())).thenAnswer(
        (_) async => const PrescriptionRecord(id: 'rx_new', diagnosis: 'Viral Fever'),
      );

      final cubit = ConsultationCubit(
        repository: repo,
        initialPatient: arrivedPatient,
      );

      await cubit.loadPatientContext();
      expect(cubit.state.previousPrescriptions.length, 1);
      expect(cubit.state.hasAbnormalLabResults, isTrue);

      await cubit.parseVoiceTranscript('Bukhar 3 din');
      expect(cubit.state.pendingVoiceParsed?.diagnosis, 'Viral Fever');

      final submitted = await cubit.submitPrescription(
        const CreatePrescriptionPayload(
          appointmentId: 'apt_1',
          diagnosis: 'Viral Fever',
        ),
      );
      expect(submitted, isTrue);
      expect(cubit.state.submittedPrescription?.id, 'rx_new');

      await cubit.close();
    });
  });
}
