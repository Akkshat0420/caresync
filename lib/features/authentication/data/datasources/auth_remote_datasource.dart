import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/auth_interceptor.dart';
import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/authentication/data/models/staff_user_mapper.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';

class LoginResponseBundle {
  const LoginResponseBundle({
    required this.tokens,
    this.user,
  });

  final AuthTokens tokens;
  final StaffUser? user;
}

class AuthRemoteDataSource {
  const AuthRemoteDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<LoginResponseBundle> login({
    required String email,
    required String password,
  }) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.login,
      skipAuth: true,
      data: <String, dynamic>{
        'email': email.trim(),
        'password': password,
      },
    );

    final tokens = AuthInterceptor.extractTokens(payload);
    if (tokens == null) {
      throw const AppException(
        code: 'INVALID_AUTH_RESPONSE',
        message: 'Unable to complete sign-in. Please try again.',
      );
    }

    return LoginResponseBundle(
      tokens: tokens,
      user: StaffUserMapper.fromPayload(payload),
    );
  }

  Future<StaffUser> fetchCurrentUser() async {
    final payload = await _apiClient.get<dynamic>(ApiEndpoints.me);
    final user = StaffUserMapper.fromPayload(payload);
    if (user == null) {
      throw const AppException(
        code: 'INVALID_PROFILE_RESPONSE',
        message: 'Unable to verify your staff account profile. Please sign in again.',
      );
    }
    return user;
  }

  Future<void> logout() async {
    await _apiClient.post<dynamic>(ApiEndpoints.logout);
  }
}
