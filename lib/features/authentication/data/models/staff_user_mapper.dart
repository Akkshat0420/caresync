import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';

/// Extracts a verified [StaffUser] from flat or wrapped backend `/auth/*` responses.
abstract final class StaffUserMapper {
  static StaffUser? fromPayload(Object? payload) {
    final root = ResponseNormalizer.asMap(payload);
    if (root == null) return null;

    final data = ResponseNormalizer.asMap(root['data']);
    final candidates = <Map<String, dynamic>>[
      root,
      if (data != null) data,
      if (ResponseNormalizer.asMap(root['user']) != null)
        ResponseNormalizer.asMap(root['user'])!,
      if (data != null && ResponseNormalizer.asMap(data['user']) != null)
        ResponseNormalizer.asMap(data['user'])!,
    ];

    for (final map in candidates) {
      final id = ResponseNormalizer.readString(map, const ['id', '_id', 'userId']);
      final name = ResponseNormalizer.readString(map, const ['name']);
      final email = ResponseNormalizer.readString(map, const ['email']);
      final roleRaw = ResponseNormalizer.readString(map, const ['role']);
      final role = StaffRole.fromApi(roleRaw);

      if (id != null && name != null && email != null && role != null) {
        return StaffUser(
          id: id,
          name: name,
          email: email,
          role: role,
          clinicId: ResponseNormalizer.readString(map, const ['clinicId']),
          specialization:
              ResponseNormalizer.readString(map, const ['specialization']),
        );
      }
    }

    return null;
  }
}
