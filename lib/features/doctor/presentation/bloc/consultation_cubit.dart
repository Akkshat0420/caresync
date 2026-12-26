import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/consultation_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConsultationCubit extends Cubit<ConsultationState> {
  ConsultationCubit({
    required DoctorRepository repository,
    required DoctorQueuePatient initialPatient,
  })  : _repository = repository,
        super(ConsultationState(patient: initialPatient));

  final DoctorRepository _repository;

  Future<void> loadPatientContext() async {
    emit(state.copyWith(isLoadingContext: true, clearActionError: true));
    try {
      final phone = state.patient.patientPhone;
      final futures = await Future.wait(<Future<dynamic>>[
        if (phone != null && phone.trim().isNotEmpty)
          _repository.fetchPrescriptions(patientPhone: phone.trim())
        else
          Future<List<PrescriptionRecord>>.value(const <PrescriptionRecord>[]),
        _repository.fetchAuthorizedLabOrders(),
      ]);

      final history = futures[0] as List<PrescriptionRecord>;
      final allLabs = futures[1] as List<PatientLabReportOrder>;
      final patientLabs = allLabs.where((order) {
        if (order.appointmentId != null &&
            order.appointmentId == state.patient.appointmentId) {
          return true;
        }
        if (phone != null &&
            phone.trim().isNotEmpty &&
            order.patientPhone == phone.trim()) {
          return true;
        }
        return false;
      }).toList();

      emit(
        state.copyWith(
          isLoadingContext: false,
          previousPrescriptions: history,
          patientLabOrders: patientLabs,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isLoadingContext: false,
          actionError: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoadingContext: false,
          actionError: 'Unable to load patient clinical history.',
        ),
      );
    }
  }

  Future<void> startVisit() async {
    emit(state.copyWith(isUpdatingVisit: true, clearActionError: true));
    try {
      await _repository.startConsultation(state.patient.appointmentId);
      final current = state.patient;
      emit(
        state.copyWith(
          isUpdatingVisit: false,
          patient: DoctorQueuePatient(
            appointmentId: current.appointmentId,
            doctorId: current.doctorId,
            patientName: current.patientName,
            patientPhone: current.patientPhone,
            patientAge: current.patientAge,
            patientGender: current.patientGender,
            tokenNumber: current.tokenNumber,
            slotTime: current.slotTime,
            appointmentDate: current.appointmentDate,
            status: 'IN_CONSULTATION',
            source: current.source,
            notes: current.notes,
          ),
        ),
      );
    } on Failure catch (failure) {
      emit(state.copyWith(isUpdatingVisit: false, actionError: failure.message));
    } catch (_) {
      emit(
        state.copyWith(
          isUpdatingVisit: false,
          actionError: 'Failed to start consultation.',
        ),
      );
    }
  }

  Future<bool> completeVisit() async {
    emit(state.copyWith(isUpdatingVisit: true, clearActionError: true));
    try {
      await _repository.completeConsultation(state.patient.appointmentId);
      final current = state.patient;
      emit(
        state.copyWith(
          isUpdatingVisit: false,
          patient: DoctorQueuePatient(
            appointmentId: current.appointmentId,
            doctorId: current.doctorId,
            patientName: current.patientName,
            patientPhone: current.patientPhone,
            patientAge: current.patientAge,
            patientGender: current.patientGender,
            tokenNumber: current.tokenNumber,
            slotTime: current.slotTime,
            appointmentDate: current.appointmentDate,
            status: 'COMPLETED',
            source: current.source,
            notes: current.notes,
          ),
        ),
      );
      return true;
    } on Failure catch (failure) {
      emit(state.copyWith(isUpdatingVisit: false, actionError: failure.message));
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          isUpdatingVisit: false,
          actionError: 'Failed to complete consultation.',
        ),
      );
      return false;
    }
  }

  Future<void> parseVoiceTranscript(String transcript) async {
    if (transcript.trim().length < 3) {
      emit(
        state.copyWith(
          voiceParseError:
              'Enter or dictate at least a short clinical note before parsing.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isParsingVoice: true,
        clearVoiceError: true,
        clearPendingVoice: true,
      ),
    );
    try {
      final parsed = await _repository.parseVoiceTranscript(transcript.trim());
      emit(
        state.copyWith(
          isParsingVoice: false,
          pendingVoiceParsed: parsed,
          lastVoiceTranscript: transcript.trim(),
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isParsingVoice: false,
          voiceParseError: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isParsingVoice: false,
          voiceParseError: 'Voice transcript parsing failed.',
        ),
      );
    }
  }

  void clearPendingVoiceReview() {
    emit(state.copyWith(clearPendingVoice: true, clearVoiceError: true));
  }

  Future<void> searchMedicines(String query) async {
    if (query.trim().length < 2) {
      emit(
        state.copyWith(
          medicineSuggestions: const <MedicineSuggestion>[],
          isSearchingMedicines: false,
        ),
      );
      return;
    }
    emit(state.copyWith(isSearchingMedicines: true));
    final items = await _repository.searchMedicines(query);
    emit(
      state.copyWith(
        isSearchingMedicines: false,
        medicineSuggestions: items,
      ),
    );
  }

  Future<bool> submitPrescription(CreatePrescriptionPayload payload) async {
    emit(state.copyWith(isSubmittingParcha: true, clearActionError: true));
    try {
      final record = await _repository.createPrescription(payload);
      emit(
        state.copyWith(
          isSubmittingParcha: false,
          submittedPrescription: record ??
              PrescriptionRecord(
                id: 'submitted-${DateTime.now().millisecondsSinceEpoch}',
                appointmentId: payload.appointmentId,
                diagnosis: payload.diagnosis,
                medicines: payload.medicines,
                labTests: payload.labTests,
                followUpDays: payload.followUpDays,
                notes: payload.notes,
              ),
        ),
      );
      return true;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isSubmittingParcha: false,
          actionError: failure.message,
        ),
      );
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          isSubmittingParcha: false,
          actionError: 'Failed to save digital parcha.',
        ),
      );
      return false;
    }
  }
}
