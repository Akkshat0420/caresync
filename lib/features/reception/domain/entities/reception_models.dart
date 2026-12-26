import 'package:equatable/equatable.dart';

class DoctorOption extends Equatable {
  const DoctorOption({
    required this.id,
    required this.name,
    this.specialization,
    this.isActive = true,
  });

  final String id;
  final String name;
  final String? specialization;
  final bool isActive;

  @override
  List<Object?> get props => [id, name, specialization, isActive];
}

class AppointmentSlotOption extends Equatable {
  const AppointmentSlotOption({
    required this.slotTime,
    required this.available,
    this.remainingCapacity,
    this.bookedCount,
    this.maxPatientsPerSlot,
  });

  final String slotTime;
  final bool available;
  final int? remainingCapacity;
  final int? bookedCount;
  final int? maxPatientsPerSlot;

  @override
  List<Object?> get props => [
        slotTime,
        available,
        remainingCapacity,
        bookedCount,
        maxPatientsPerSlot,
      ];
}

class ReceptionAppointment extends Equatable {
  const ReceptionAppointment({
    required this.id,
    required this.patientName,
    required this.status,
    this.doctorId,
    this.doctorName,
    this.patientPhone,
    this.patientAge,
    this.patientGender,
    this.appointmentDate,
    this.slotTime,
    this.tokenNumber,
    this.source,
    this.notes,
  });

  final String id;
  final String? doctorId;
  final String? doctorName;
  final String patientName;
  final String? patientPhone;
  final int? patientAge;
  final String? patientGender;
  final String? appointmentDate;
  final String? slotTime;
  final String? tokenNumber;
  final String status;
  final String? source;
  final String? notes;

  bool get canCancel {
    final upper = status.toUpperCase();
    return upper != 'COMPLETED' &&
        upper != 'CANCELLED' &&
        upper != 'NO_SHOW';
  }

  bool get canCheckIn => status.toUpperCase() == 'BOOKED';

  @override
  List<Object?> get props => [
        id,
        doctorId,
        doctorName,
        patientName,
        patientPhone,
        patientAge,
        patientGender,
        appointmentDate,
        slotTime,
        tokenNumber,
        status,
        source,
        notes,
      ];
}

class ReceptionLiveQueueSnapshot extends Equatable {
  const ReceptionLiveQueueSnapshot({
    required this.doctorId,
    this.date,
    this.currentToken,
    this.waitingCount = 0,
    this.estimatedWaitMinutes,
    this.entries = const <ReceptionAppointment>[],
  });

  final String doctorId;
  final String? date;
  final String? currentToken;
  final int waitingCount;
  final int? estimatedWaitMinutes;
  final List<ReceptionAppointment> entries;

  @override
  List<Object?> get props => [
        doctorId,
        date,
        currentToken,
        waitingCount,
        estimatedWaitMinutes,
        entries,
      ];
}

class BookAppointmentInput {
  const BookAppointmentInput({
    required this.doctorId,
    required this.patientName,
    required this.patientPhone,
    required this.appointmentDate,
    required this.slotTime,
    this.patientAge,
    this.patientGender = 'MALE',
    this.source = 'MANUAL',
    this.notes,
  });

  final String doctorId;
  final String patientName;
  final String patientPhone;
  final int? patientAge;
  final String patientGender;
  final String appointmentDate;
  final String slotTime;
  final String source;
  final String? notes;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'doctorId': doctorId,
      'patientName': patientName.trim(),
      'patientPhone': patientPhone.trim(),
      if (patientAge != null) 'patientAge': patientAge,
      'patientGender': patientGender,
      'appointmentDate': appointmentDate,
      'slotTime': slotTime,
      'source': source,
      if (notes != null && notes!.trim().isNotEmpty) 'notes': notes!.trim(),
    };
  }
}

class QrCheckInInput {
  const QrCheckInInput({
    required this.clinicId,
    required this.qrSecret,
    this.appointmentId,
    this.patientPhone,
    this.appointmentDate,
  });

  final String clinicId;
  final String qrSecret;
  final String? appointmentId;
  final String? patientPhone;
  final String? appointmentDate;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'clinicId': clinicId.trim(),
      'qrSecret': qrSecret.trim(),
      if (appointmentId != null && appointmentId!.trim().isNotEmpty)
        'appointmentId': appointmentId!.trim(),
      if (patientPhone != null && patientPhone!.trim().isNotEmpty)
        'patientPhone': patientPhone!.trim(),
      if (appointmentDate != null && appointmentDate!.trim().isNotEmpty)
        'appointmentDate': appointmentDate!.trim(),
    };
  }
}

class QrCheckInOutcome extends Equatable {
  const QrCheckInOutcome({
    required this.message,
    this.appointmentId,
    this.tokenNumber,
    this.status = 'ARRIVED',
    this.estimatedWaitMinutes,
  });

  final String message;
  final String? appointmentId;
  final String? tokenNumber;
  final String status;
  final int? estimatedWaitMinutes;

  @override
  List<Object?> get props => [
        message,
        appointmentId,
        tokenNumber,
        status,
        estimatedWaitMinutes,
      ];
}

class BillingTransactionItem extends Equatable {
  const BillingTransactionItem({
    required this.id,
    required this.referenceType,
    required this.amount,
    required this.paymentStatus,
    this.referenceId,
    this.patientName,
    this.patientPhone,
    this.gstAmount,
    this.paymentMethod,
    this.gateway,
    this.createdAt,
  });

  final String id;
  final String referenceType;
  final String? referenceId;
  final String? patientName;
  final String? patientPhone;
  final num amount;
  final num? gstAmount;
  final String? paymentMethod;
  final String paymentStatus;
  final String? gateway;
  final String? createdAt;

  @override
  List<Object?> get props => [
        id,
        referenceType,
        referenceId,
        patientName,
        patientPhone,
        amount,
        gstAmount,
        paymentMethod,
        paymentStatus,
        gateway,
        createdAt,
      ];
}

class CreatePaymentInput {
  const CreatePaymentInput({
    required this.referenceType,
    required this.referenceId,
    required this.patientName,
    required this.patientPhone,
    required this.amount,
    this.gstAmount = 0,
    this.cogsAmount = 0,
    this.paymentMethod = 'CASH',
    this.gateway = 'MANUAL',
  });

  final String referenceType;
  final String referenceId;
  final String patientName;
  final String patientPhone;
  final num amount;
  final num gstAmount;
  final num cogsAmount;
  final String paymentMethod;
  final String gateway;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'referenceType': referenceType,
      'referenceId': referenceId.trim(),
      'patientName': patientName.trim(),
      'patientPhone': patientPhone.trim(),
      'amount': amount,
      'gstAmount': gstAmount,
      'cogsAmount': cogsAmount,
      'paymentMethod': paymentMethod,
      'gateway': gateway,
    };
  }
}

class CreatedPaymentOutcome extends Equatable {
  const CreatedPaymentOutcome({
    required this.id,
    required this.referenceType,
    required this.amount,
    required this.paymentMethod,
    required this.paymentStatus,
    this.referenceId,
    this.patientName,
    this.patientPhone,
    this.gateway,
    this.upiQrDataUrl,
    this.upiQrPayload,
  });

  final String id;
  final String referenceType;
  final String? referenceId;
  final String? patientName;
  final String? patientPhone;
  final num amount;
  final String paymentMethod;
  final String paymentStatus;
  final String? gateway;
  final String? upiQrDataUrl;
  final String? upiQrPayload;

  @override
  List<Object?> get props => [
        id,
        referenceType,
        referenceId,
        patientName,
        patientPhone,
        amount,
        paymentMethod,
        paymentStatus,
        gateway,
        upiQrDataUrl,
        upiQrPayload,
      ];
}
