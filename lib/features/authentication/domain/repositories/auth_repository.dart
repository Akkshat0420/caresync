import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';

/// Authentication domain contract backed by `/api/v1/auth/*`.
abstract class AuthRepository {
  /// Authenticates via `POST /auth/login`, stores encrypted JWTs, and verifies profile via `GET /auth/me`.
  Future<StaffUser> login({
    required String email,
    required String password,
  });

  /// Restores an existing encrypted session by calling `GET /auth/me` (triggering token refresh if needed).
  /// Returns `null` when no stored credentials exist or the session is invalid.
  Future<StaffUser?> restoreSession();

  /// Calls `POST /auth/logout` (best-effort) and wipes local encrypted tokens.
  Future<void> logout();
}
