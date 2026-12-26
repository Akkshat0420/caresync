import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:equatable/equatable.dart';

class ConsultationState extends Equatable {
  const ConsultationState({
    required this.patient,
    this.isLoadingContext = false,
    this.previousPrescriptions = const <PrescriptionRecord>[],
    this.patientLabOrders = const <PatientLabReportOrder>[],
    this.medicineSuggestions = const <MedicineSuggestion>[],
    this.isSearchingMedicines = false,
    this.isParsingVoice = false,
    this.pendingVoiceParsed,
    this.lastVoiceTranscript,
    this.voiceParseError,
    this.isUpdatingVisit = false,
    this.isSubmittingParcha = false,
    this.submittedPrescription,
    this.actionError,
  });

  final DoctorQueuePatient patient;
  final bool isLoadingContext;
  final List<PrescriptionRecord> previousPrescriptions;
  final List<PatientLabReportOrder> patientLabOrders;
  final List<MedicineSuggestion> medicineSuggestions;
  final bool isSearchingMedicines;
  final bool isParsingVoice;
  final ParsedVoicePrescription? pendingVoiceParsed;
  final String? lastVoiceTranscript;
  final String? voiceParseError;
  final bool isUpdatingVisit;
  final bool isSubmittingParcha;
  final PrescriptionRecord? submittedPrescription;
  final String? actionError;

  bool get hasAbnormalLabResults =>
      patientLabOrders.any((o) => o.hasAbnormal);

  ConsultationState copyWith({
    DoctorQueuePatient? patient,
    bool? isLoadingContext,
    List<PrescriptionRecord>? previousPrescriptions,
    List<PatientLabReportOrder>? patientLabOrders,
    List<MedicineSuggestion>? medicineSuggestions,
    bool? isSearchingMedicines,
    bool? isParsingVoice,
    ParsedVoicePrescription? pendingVoiceParsed,
    bool clearPendingVoice = false,
    String? lastVoiceTranscript,
    String? voiceParseError,
    bool clearVoiceError = false,
    bool? isUpdatingVisit,
    bool? isSubmittingParcha,
    PrescriptionRecord? submittedPrescription,
    String? actionError,
    bool clearActionError = false,
  }) {
    return ConsultationState(
      patient: patient ?? this.patient,
      isLoadingContext: isLoadingContext ?? this.isLoadingContext,
      previousPrescriptions:
          previousPrescriptions ?? this.previousPrescriptions,
      patientLabOrders: patientLabOrders ?? this.patientLabOrders,
      medicineSuggestions: medicineSuggestions ?? this.medicineSuggestions,
      isSearchingMedicines: isSearchingMedicines ?? this.isSearchingMedicines,
      isParsingVoice: isParsingVoice ?? this.isParsingVoice,
      pendingVoiceParsed: clearPendingVoice
          ? null
          : (pendingVoiceParsed ?? this.pendingVoiceParsed),
      lastVoiceTranscript: lastVoiceTranscript ?? this.lastVoiceTranscript,
      voiceParseError:
          clearVoiceError ? null : (voiceParseError ?? this.voiceParseError),
      isUpdatingVisit: isUpdatingVisit ?? this.isUpdatingVisit,
      isSubmittingParcha: isSubmittingParcha ?? this.isSubmittingParcha,
      submittedPrescription:
          submittedPrescription ?? this.submittedPrescription,
      actionError:
          clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        patient,
        isLoadingContext,
        previousPrescriptions,
        patientLabOrders,
        medicineSuggestions,
        isSearchingMedicines,
        isParsingVoice,
        pendingVoiceParsed,
        lastVoiceTranscript,
        voiceParseError,
        isUpdatingVisit,
        isSubmittingParcha,
        submittedPrescription,
        actionError,
      ];
}
