import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:equatable/equatable.dart';

/// Verified staff profile returned by `GET /api/v1/auth/me`.
class StaffUser extends Equatable {
  const StaffUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.clinicId,
    this.specialization,
  });

  final String id;
  final String name;
  final String email;
  final StaffRole role;
  final String? clinicId;
  final String? specialization;

  bool get isMobileSupported => role.isMobileSupported;

  @override
  List<Object?> get props => [id, name, email, role, clinicId, specialization];
}
