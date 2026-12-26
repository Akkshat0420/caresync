import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';

abstract class ProfileRepository {
  Future<ClinicProfile> fetchClinicProfile();
}
