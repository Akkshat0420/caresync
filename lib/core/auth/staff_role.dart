/// Verified backend staff role enum from Clinic Management Backend API v1.0.0.
///
/// Note: The backend uses `LAB_TECH` and `PHARMACIST` (not `LAB`/`PHARMACY`).
enum StaffRole {
  doctor('DOCTOR', 'Doctor'),
  labTech('LAB_TECH', 'Lab Technician'),
  pharmacist('PHARMACIST', 'Pharmacist'),
  admin('ADMIN', 'Clinic Administrator'),
  receptionist('RECEPTIONIST', 'Receptionist');

  const StaffRole(this.apiValue, this.displayLabel);

  final String apiValue;
  final String displayLabel;

  /// Doctor, Lab Technician, Pharmacist, and Receptionist operate natively inside CareSync Staff.
  bool get isMobileSupported =>
      this == StaffRole.doctor ||
      this == StaffRole.labTech ||
      this == StaffRole.pharmacist ||
      this == StaffRole.receptionist;

  static StaffRole? fromApi(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    final normalized = raw.trim().toUpperCase();
    for (final role in StaffRole.values) {
      if (role.apiValue == normalized) return role;
    }
    return null;
  }
}
