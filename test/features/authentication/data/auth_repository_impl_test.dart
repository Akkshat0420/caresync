import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/authentication/data/datasources/auth_remote_datasource.dart';
import 'package:caresync_staff/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  AuthTokens? _tokens;

  @override
  Future<void> clearTokens() async => _tokens = null;

  @override
  Future<String?> readAccessToken() async => _tokens?.accessToken;

  @override
  Future<String?> readRefreshToken() async => _tokens?.refreshToken;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(AuthTokens tokens) async => _tokens = tokens;
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

ResponseBody _json(Object data, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(data),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  group('AuthRepositoryImpl', () {
    test('login stores tokens and verifies staff role from /auth/me', () async {
      final storage = _MemTokens();
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/auth/login') {
          return _json(<String, dynamic>{
            'accessToken': 'acc-1',
            'refreshToken': 'ref-1',
          });
        }
        if (options.path == '/auth/me') {
          expect(options.headers['Authorization'], 'Bearer acc-1');
          return _json(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 'doc_1',
              'name': 'Dr. Ananya Rao',
              'email': 'ananya@clinic.in',
              'role': 'DOCTOR',
              'specialization': 'General Medicine',
            },
          });
        }
        return _json(<String, dynamic>{});
      });

      final repo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(
          apiClient: ApiClient(tokenStorage: storage, dioOverride: dio),
        ),
        tokenStorage: storage,
      );

      final user = await repo.login(
        email: 'ananya@clinic.in',
        password: 'Password1!',
      );

      expect(user.id, 'doc_1');
      expect(user.role, StaffRole.doctor);
      expect(user.specialization, 'General Medicine');
      expect((await storage.readTokens())?.accessToken, 'acc-1');
    });

    test('login clears tokens and throws Failure on 401', () async {
      final storage = _MemTokens();
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        return _json(<String, dynamic>{
          'success': false,
          'error': <String, dynamic>{
            'code': 'UNAUTHORIZED',
            'message': 'Invalid credentials',
          },
        }, statusCode: 401);
      });

      final repo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(
          apiClient: ApiClient(tokenStorage: storage, dioOverride: dio),
        ),
        tokenStorage: storage,
      );

      await expectLater(
        () => repo.login(email: 'bad@clinic.in', password: 'WrongPassword1!'),
        throwsA(isA<Failure>().having((f) => f.message, 'msg', 'Invalid credentials')),
      );
      expect(await storage.readTokens(), isNull);
    });

    test('logout wipes encrypted tokens even when remote logout fails', () async {
      final storage = _MemTokens();
      await storage.saveTokens(
        const AuthTokens(accessToken: 'acc', refreshToken: 'ref'),
      );
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((_) async {
        return _json(<String, dynamic>{'message': 'offline'}, statusCode: 503);
      });

      final repo = AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(
          apiClient: ApiClient(tokenStorage: storage, dioOverride: dio),
        ),
        tokenStorage: storage,
      );

      await repo.logout();
      expect(await storage.readTokens(), isNull);
    });
  });
}
