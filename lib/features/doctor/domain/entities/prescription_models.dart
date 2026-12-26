import 'package:equatable/equatable.dart';

class PrescriptionVitals extends Equatable {
  const PrescriptionVitals({
    this.bp,
    this.temperature,
    this.pulse,
    this.weightKg,
  });

  final String? bp;
  final String? temperature;
  final String? pulse;
  final double? weightKg;

  bool get isEmpty =>
      (bp == null || bp!.isEmpty) &&
      (temperature == null || temperature!.isEmpty) &&
      (pulse == null || pulse!.isEmpty) &&
      weightKg == null;

  Map<String, dynamic> toJson() => <String, dynamic>{
        if (bp != null && bp!.trim().isNotEmpty) 'bp': bp!.trim(),
        if (temperature != null && temperature!.trim().isNotEmpty)
          'temperature': temperature!.trim(),
        if (pulse != null && pulse!.trim().isNotEmpty) 'pulse': pulse!.trim(),
        if (weightKg != null) 'weightKg': weightKg,
      };

  @override
  List<Object?> get props => [bp, temperature, pulse, weightKg];
}

class PrescriptionMedicine extends Equatable {
  const PrescriptionMedicine({
    required this.name,
    this.dosage,
    this.frequency,
    this.durationDays,
    this.quantity,
    this.instructions,
  });

  final String name;
  final String? dosage;
  final String? frequency;
  final int? durationDays;
  final int? quantity;
  final String? instructions;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'name': name.trim(),
        if (dosage != null && dosage!.trim().isNotEmpty) 'dosage': dosage!.trim(),
        if (frequency != null && frequency!.trim().isNotEmpty)
          'frequency': frequency!.trim(),
        if (durationDays != null) 'durationDays': durationDays,
        if (quantity != null) 'quantity': quantity,
        if (instructions != null && instructions!.trim().isNotEmpty)
          'instructions': instructions!.trim(),
      };

  @override
  List<Object?> get props => [
        name,
        dosage,
        frequency,
        durationDays,
        quantity,
        instructions,
      ];
}

class PrescriptionLabTest extends Equatable {
  const PrescriptionLabTest({
    required this.testName,
    this.urgency = 'ROUTINE',
    this.instructions,
  });

  final String testName;
  final String urgency;
  final String? instructions;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'testName': testName.trim(),
        'urgency': urgency == 'URGENT' ? 'URGENT' : 'ROUTINE',
        if (instructions != null && instructions!.trim().isNotEmpty)
          'instructions': instructions!.trim(),
      };

  @override
  List<Object?> get props => [testName, urgency, instructions];
}

class PrescriptionRecord extends Equatable {
  const PrescriptionRecord({
    required this.id,
    this.appointmentId,
    this.doctorId,
    this.doctorName,
    this.patientName,
    this.patientPhone,
    this.chiefComplaints = const <String>[],
    this.diagnosis,
    this.vitals,
    this.medicines = const <PrescriptionMedicine>[],
    this.labTests = const <PrescriptionLabTest>[],
    this.voiceTranscript,
    this.followUpDays,
    this.notes,
    this.createdAt,
  });

  final String id;
  final String? appointmentId;
  final String? doctorId;
  final String? doctorName;
  final String? patientName;
  final String? patientPhone;
  final List<String> chiefComplaints;
  final String? diagnosis;
  final PrescriptionVitals? vitals;
  final List<PrescriptionMedicine> medicines;
  final List<PrescriptionLabTest> labTests;
  final String? voiceTranscript;
  final int? followUpDays;
  final String? notes;
  final String? createdAt;

  @override
  List<Object?> get props => [
        id,
        appointmentId,
        doctorId,
        doctorName,
        patientName,
        patientPhone,
        chiefComplaints,
        diagnosis,
        vitals,
        medicines,
        labTests,
        voiceTranscript,
        followUpDays,
        notes,
        createdAt,
      ];
}

class ParsedVoicePrescription extends Equatable {
  const ParsedVoicePrescription({
    this.chiefComplaints = const <String>[],
    this.diagnosis,
    this.vitals,
    this.medicines = const <PrescriptionMedicine>[],
    this.labTests = const <PrescriptionLabTest>[],
    this.notes,
  });

  final List<String> chiefComplaints;
  final String? diagnosis;
  final PrescriptionVitals? vitals;
  final List<PrescriptionMedicine> medicines;
  final List<PrescriptionLabTest> labTests;
  final String? notes;

  @override
  List<Object?> get props => [
        chiefComplaints,
        diagnosis,
        vitals,
        medicines,
        labTests,
        notes,
      ];
}

class CreatePrescriptionPayload extends Equatable {
  const CreatePrescriptionPayload({
    required this.appointmentId,
    this.chiefComplaints = const <String>[],
    this.diagnosis,
    this.vitals,
    this.medicines = const <PrescriptionMedicine>[],
    this.labTests = const <PrescriptionLabTest>[],
    this.voiceTranscript,
    this.followUpDays = 5,
    this.notes,
  });

  final String appointmentId;
  final List<String> chiefComplaints;
  final String? diagnosis;
  final PrescriptionVitals? vitals;
  final List<PrescriptionMedicine> medicines;
  final List<PrescriptionLabTest> labTests;
  final String? voiceTranscript;
  final int followUpDays;
  final String? notes;

  Map<String, dynamic> toJson() {
    final cleanComplaints = chiefComplaints
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    return <String, dynamic>{
      'appointmentId': appointmentId,
      if (cleanComplaints.isNotEmpty) 'chiefComplaints': cleanComplaints,
      if (diagnosis != null && diagnosis!.trim().isNotEmpty)
        'diagnosis': diagnosis!.trim(),
      if (vitals != null && !vitals!.isEmpty) 'vitals': vitals!.toJson(),
      if (medicines.isNotEmpty)
        'medicines': medicines.map((m) => m.toJson()).toList(),
      if (labTests.isNotEmpty)
        'labTests': labTests.map((t) => t.toJson()).toList(),
      if (voiceTranscript != null && voiceTranscript!.trim().isNotEmpty)
        'voiceTranscript': voiceTranscript!.trim(),
      'followUpDays': followUpDays,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }

  @override
  List<Object?> get props => [
        appointmentId,
        chiefComplaints,
        diagnosis,
        vitals,
        medicines,
        labTests,
        voiceTranscript,
        followUpDays,
        notes,
      ];
}

class MedicineSuggestion extends Equatable {
  const MedicineSuggestion({
    required this.id,
    required this.name,
    this.genericName,
    this.stockQuantity,
  });

  final String id;
  final String name;
  final String? genericName;
  final int? stockQuantity;

  @override
  List<Object?> get props => [id, name, genericName, stockQuantity];
}

class PatientLabTestSummary extends Equatable {
  const PatientLabTestSummary({
    required this.testName,
    required this.status,
    required this.isAbnormal,
    this.resultValue,
    this.referenceRange,
    this.urgency,
  });

  final String testName;
  final String status;
  final bool isAbnormal;
  final String? resultValue;
  final String? referenceRange;
  final String? urgency;

  @override
  List<Object?> get props => [
        testName,
        status,
        isAbnormal,
        resultValue,
        referenceRange,
        urgency,
      ];
}

class PatientLabReportOrder extends Equatable {
  const PatientLabReportOrder({
    required this.id,
    required this.patientName,
    required this.overallStatus,
    required this.hasAbnormal,
    this.appointmentId,
    this.patientPhone,
    this.tests = const <PatientLabTestSummary>[],
    this.reportFilename,
    this.createdAt,
  });

  final String id;
  final String? appointmentId;
  final String patientName;
  final String? patientPhone;
  final String overallStatus;
  final bool hasAbnormal;
  final List<PatientLabTestSummary> tests;
  final String? reportFilename;
  final String? createdAt;

  @override
  List<Object?> get props => [
        id,
        appointmentId,
        patientName,
        patientPhone,
        overallStatus,
        hasAbnormal,
        tests,
        reportFilename,
        createdAt,
      ];
}
