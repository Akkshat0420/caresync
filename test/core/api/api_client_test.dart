import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class InMemoryTokenStorage implements TokenStorage {
  InMemoryTokenStorage({AuthTokens? initial}) : _tokens = initial;

  AuthTokens? _tokens;

  @override
  Future<void> clearTokens() async {
    _tokens = null;
  }

  @override
  Future<String?> readAccessToken() async => _tokens?.accessToken;

  @override
  Future<String?> readRefreshToken() async => _tokens?.refreshToken;

  @override
  Future<AuthTokens?> readTokens() async => _tokens;

  @override
  Future<void> saveTokens(AuthTokens tokens) async {
    _tokens = tokens;
  }
}

class StubHttpAdapter implements HttpClientAdapter {
  StubHttpAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    return handler(options);
  }
}

ResponseBody jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  group('ApiClient & AuthInterceptor', () {
    test('attaches Bearer token and executes single-flight refresh on 401', () async {
      final storage = InMemoryTokenStorage(
        initial: const AuthTokens(
          accessToken: 'expired-token',
          refreshToken: 'valid-refresh',
        ),
      );

      var refreshCalls = 0;
      var meCalls = 0;
      String? lastAuthHeader;

      final mainDio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      mainDio.httpClientAdapter = StubHttpAdapter((options) async {
        if (options.path == '/auth/me') {
          meCalls++;
          lastAuthHeader = options.headers['Authorization'] as String?;
          if (lastAuthHeader == 'Bearer expired-token') {
            return jsonResponse(<String, dynamic>{
              'success': false,
              'error': <String, dynamic>{
                'code': 'UNAUTHORIZED',
                'message': 'Expired',
              },
            }, statusCode: 401);
          }
          return jsonResponse(<String, dynamic>{
            'id': 'u1',
            'role': 'DOCTOR',
          });
        }
        return jsonResponse(<String, dynamic>{'ok': true});
      });

      final refreshDio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      refreshDio.httpClientAdapter = StubHttpAdapter((options) async {
        refreshCalls++;
        return jsonResponse(<String, dynamic>{
          'accessToken': 'fresh-token',
          'refreshToken': 'fresh-refresh',
        });
      });

      final client = ApiClient(
        tokenStorage: storage,
        dioOverride: mainDio,
        refreshDioOverride: refreshDio,
      );

      final results = await Future.wait(<Future<dynamic>>[
        client.get<dynamic>('/auth/me'),
        client.get<dynamic>('/auth/me'),
      ]);

      expect(refreshCalls, 1);
      expect(meCalls, 4); // 2 failed + 2 retried cleanly
      expect(lastAuthHeader, 'Bearer fresh-token');
      expect((await storage.readTokens())?.accessToken, 'fresh-token');
      expect((results[0] as Map<String, dynamic>)['role'], 'DOCTOR');
    });

    test('clears tokens and notifies session expiry when refresh returns 401', () async {
      final storage = InMemoryTokenStorage(
        initial: const AuthTokens(
          accessToken: 'expired-token',
          refreshToken: 'reused-refresh',
        ),
      );

      var sessionExpiredTriggered = false;

      final mainDio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      mainDio.httpClientAdapter = StubHttpAdapter((options) async {
        return jsonResponse(<String, dynamic>{
          'success': false,
          'error': <String, dynamic>{
            'code': 'UNAUTHORIZED',
            'message': 'Token expired',
          },
        }, statusCode: 401);
      });

      final refreshDio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      refreshDio.httpClientAdapter = StubHttpAdapter((options) async {
        return jsonResponse(<String, dynamic>{
          'success': false,
          'error': <String, dynamic>{
            'code': 'UNAUTHORIZED',
            'message': 'Refresh token reused',
          },
        }, statusCode: 401);
      });

      final client = ApiClient(
        tokenStorage: storage,
        dioOverride: mainDio,
        refreshDioOverride: refreshDio,
        onSessionExpired: () async {
          sessionExpiredTriggered = true;
        },
      );

      await expectLater(
        () => client.get<dynamic>('/pathology/orders'),
        throwsA(isA<AppException>().having((e) => e.isUnauthorized, '401', true)),
      );

      expect(sessionExpiredTriggered, isTrue);
      expect(await storage.readTokens(), isNull);
    });
  });
}
