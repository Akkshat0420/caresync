import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:caresync_staff/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl({required ProfileRemoteDataSource remoteDataSource})
      : _remote = remoteDataSource;

  final ProfileRemoteDataSource _remote;

  @override
  Future<ClinicProfile> fetchClinicProfile() async {
    try {
      return await _remote.fetchClinicProfile();
    } on AppException catch (err) {
      throw Failure.fromException(err);
    } catch (err) {
      throw Failure.fromException(err);
    }
  }
}
