import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';

class ProfileRemoteDataSource {
  const ProfileRemoteDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<ClinicProfile> fetchClinicProfile() async {
    final payload = await _apiClient.get<dynamic>(ApiEndpoints.clinic);
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final root = ResponseNormalizer.asMap(unwrapped);
    final candidate =
        root != null && ResponseNormalizer.asMap(root['clinic']) != null
            ? ResponseNormalizer.asMap(root['clinic'])!
            : root;

    if (candidate == null) {
      throw const AppException(
        code: 'INVALID_CLINIC_RESPONSE',
        message: 'Unable to parse clinic profile.',
      );
    }

    final workingHours = ResponseNormalizer.asMap(candidate['workingHours']);

    return ClinicProfile(
      id: ResponseNormalizer.readString(candidate, const ['id', '_id', 'clinicId']),
      name: ResponseNormalizer.readString(candidate, const ['name', 'clinicName']) ??
          'CareSync Clinic',
      phone: ResponseNormalizer.readString(candidate, const ['phone']),
      address: ResponseNormalizer.readString(candidate, const ['address']),
      gstin: ResponseNormalizer.readString(candidate, const ['gstin']),
      defaultConsultationFee:
          ResponseNormalizer.readNum(candidate, const ['defaultConsultationFee']),
      avgConsultationMinutes: ResponseNormalizer.readNum(
        candidate,
        const ['avgConsultationMinutes'],
      )?.toInt(),
      upiId: ResponseNormalizer.readString(candidate, const ['upiId']),
      qrSecret: ResponseNormalizer.readString(candidate, const ['qrSecret']),
      workingHoursOpen: workingHours != null
          ? ResponseNormalizer.readString(workingHours, const ['open'])
          : null,
      workingHoursClose: workingHours != null
          ? ResponseNormalizer.readString(workingHours, const ['close'])
          : null,
    );
  }
}
