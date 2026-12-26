import 'package:equatable/equatable.dart';

/// Verified clinic metadata returned by `GET /api/v1/clinic`.
class ClinicProfile extends Equatable {
  const ClinicProfile({
    required this.name,
    this.id,
    this.phone,
    this.address,
    this.gstin,
    this.defaultConsultationFee,
    this.avgConsultationMinutes,
    this.upiId,
    this.qrSecret,
    this.workingHoursOpen,
    this.workingHoursClose,
  });

  final String? id;
  final String name;
  final String? phone;
  final String? address;
  final String? gstin;
  final num? defaultConsultationFee;
  final int? avgConsultationMinutes;
  final String? upiId;
  final String? qrSecret;
  final String? workingHoursOpen;
  final String? workingHoursClose;

  String? get formattedHours {
    if (workingHoursOpen == null && workingHoursClose == null) return null;
    if (workingHoursOpen != null && workingHoursClose != null) {
      return '$workingHoursOpen – $workingHoursClose';
    }
    return workingHoursOpen ?? workingHoursClose;
  }

  @override
  List<Object?> get props => [
        id,
        name,
        phone,
        address,
        gstin,
        defaultConsultationFee,
        avgConsultationMinutes,
        upiId,
        qrSecret,
        workingHoursOpen,
        workingHoursClose,
      ];
}
