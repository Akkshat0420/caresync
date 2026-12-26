import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/authentication/data/datasources/auth_remote_datasource.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required TokenStorage tokenStorage,
  })  : _remote = remoteDataSource,
        _tokenStorage = tokenStorage;

  final AuthRemoteDataSource _remote;
  final TokenStorage _tokenStorage;

  @override
  Future<StaffUser> login({
    required String email,
    required String password,
  }) async {
    try {
      final bundle = await _remote.login(email: email, password: password);
      await _tokenStorage.saveTokens(bundle.tokens);

      // Always verify authoritative staff identity & role via `/auth/me`.
      return await _remote.fetchCurrentUser();
    } on AppException catch (err) {
      await _tokenStorage.clearTokens();
      throw Failure.fromException(err);
    } catch (err) {
      await _tokenStorage.clearTokens();
      throw Failure.fromException(err);
    }
  }

  @override
  Future<StaffUser?> restoreSession() async {
    final stored = await _tokenStorage.readTokens();
    if (stored == null) {
      return null;
    }

    try {
      return await _remote.fetchCurrentUser();
    } on AppException catch (err) {
      if (err.isUnauthorized || err.isForbidden) {
        await _tokenStorage.clearTokens();
        return null;
      }
      throw Failure.fromException(err);
    } catch (err) {
      throw Failure.fromException(err);
    }
  }

  @override
  Future<void> logout() async {
    try {
      final hasTokens = await _tokenStorage.readAccessToken();
      if (hasTokens != null && hasTokens.isNotEmpty) {
        await _remote.logout();
      }
    } catch (_) {
      // Best-effort remote invalidation; local encrypted credentials are always cleared.
    } finally {
      await _tokenStorage.clearTokens();
    }
  }
}
