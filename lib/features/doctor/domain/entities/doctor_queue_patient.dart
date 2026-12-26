import 'package:equatable/equatable.dart';

class DoctorQueuePatient extends Equatable {
  const DoctorQueuePatient({
    required this.appointmentId,
    required this.patientName,
    required this.status,
    this.doctorId,
    this.patientPhone,
    this.patientAge,
    this.patientGender,
    this.tokenNumber,
    this.slotTime,
    this.appointmentDate,
    this.source,
    this.notes,
  });

  final String appointmentId;
  final String? doctorId;
  final String patientName;
  final String? patientPhone;
  final int? patientAge;
  final String? patientGender;
  final String? tokenNumber;
  final String? slotTime;
  final String? appointmentDate;
  final String status;
  final String? source;
  final String? notes;

  @override
  List<Object?> get props => [
        appointmentId,
        doctorId,
        patientName,
        patientPhone,
        patientAge,
        patientGender,
        tokenNumber,
        slotTime,
        appointmentDate,
        status,
        source,
        notes,
      ];
}

class LiveQueueSummary extends Equatable {
  const LiveQueueSummary({
    required this.doctorId,
    required this.waitingCount,
    this.date,
    this.currentToken,
    this.estimatedWaitMinutes,
    this.avgPaceMinutes,
  });

  final String doctorId;
  final String? date;
  final String? currentToken;
  final int waitingCount;
  final int? estimatedWaitMinutes;
  final int? avgPaceMinutes;

  @override
  List<Object?> get props => [
        doctorId,
        date,
        currentToken,
        waitingCount,
        estimatedWaitMinutes,
        avgPaceMinutes,
      ];
}
