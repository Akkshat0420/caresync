import 'package:equatable/equatable.dart';

class PathologyTestItem extends Equatable {
  const PathologyTestItem({
    required this.testName,
    required this.status,
    required this.isAbnormal,
    this.urgency,
    this.instructions,
    this.resultValue,
    this.referenceRange,
  });

  final String testName;
  final String? urgency;
  final String? instructions;
  final String status;
  final String? resultValue;
  final String? referenceRange;
  final bool isAbnormal;

  Map<String, dynamic> toUpdateJson() => <String, dynamic>{
        'testName': testName,
        'status': status,
        if (resultValue != null && resultValue!.trim().isNotEmpty)
          'resultValue': resultValue!.trim(),
        if (referenceRange != null && referenceRange!.trim().isNotEmpty)
          'referenceRange': referenceRange!.trim(),
        'isAbnormal': isAbnormal,
      };

  @override
  List<Object?> get props => [
        testName,
        urgency,
        instructions,
        status,
        resultValue,
        referenceRange,
        isAbnormal,
      ];
}

class PathologyOrder extends Equatable {
  const PathologyOrder({
    required this.id,
    required this.patientName,
    required this.overallStatus,
    required this.tests,
    required this.hasAbnormal,
    this.prescriptionId,
    this.appointmentId,
    this.patientPhone,
    this.doctorName,
    this.reportFilename,
    this.reportUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String? prescriptionId;
  final String? appointmentId;
  final String patientName;
  final String? patientPhone;
  final String? doctorName;
  final String overallStatus;
  final List<PathologyTestItem> tests;
  final String? reportFilename;
  final String? reportUrl;
  final bool hasAbnormal;
  final String? createdAt;
  final String? updatedAt;

  bool get hasReportPdf =>
      reportFilename != null && reportFilename!.trim().isNotEmpty;

  @override
  List<Object?> get props => [
        id,
        prescriptionId,
        appointmentId,
        patientName,
        patientPhone,
        doctorName,
        overallStatus,
        tests,
        reportFilename,
        reportUrl,
        hasAbnormal,
        createdAt,
        updatedAt,
      ];
}

class UpdatePathologyOrderInput extends Equatable {
  const UpdatePathologyOrderInput({
    required this.overallStatus,
    required this.tests,
  });

  final String overallStatus;
  final List<PathologyTestItem> tests;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'overallStatus': overallStatus,
        'tests': tests.map((t) => t.toUpdateJson()).toList(),
      };

  @override
  List<Object?> get props => [overallStatus, tests];
}
