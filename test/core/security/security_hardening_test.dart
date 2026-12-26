import 'dart:typed_data';

import 'package:caresync_staff/app/config/app_config.dart';
import 'package:caresync_staff/app/theme/app_theme.dart';
import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/auth_interceptor.dart';
import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/core/widgets/secure_pdf_viewer_page.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'secret-jwt-access-token';

  @override
  Future<String?> readRefreshToken() async => 'secret-refresh-token';

  @override
  Future<AuthTokens?> readTokens() async => const AuthTokens(
        accessToken: 'secret-jwt-access-token',
        refreshToken: 'secret-refresh-token',
      );

  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _OnlineConnectivity implements ConnectivityService {
  @override
  Future<bool> hasNetworkConnection() async => true;

  @override
  Stream<bool> get onStatusChanged => const Stream<bool>.empty();
}

class _CapturingAdapter implements HttpClientAdapter {
  _CapturingAdapter(this.handler);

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

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Phase 8 Security Hardening', () {
    test('AppConfig enforces HTTPS requirement in strict mode', () {
      expect(
        AppConfig.validateBackendUrl(
          'https://clinic-1-frdg.onrender.com',
          requireHttps: true,
        ),
        isTrue,
      );
      expect(
        AppConfig.validateBackendUrl(
          'http://clinic-1-frdg.onrender.com',
          requireHttps: true,
        ),
        isFalse,
      );
      expect(
        AppConfig.validateBackendUrl(
          'http://localhost:4000',
          requireHttps: false,
        ),
        isTrue,
      );
      expect(
        AppConfig.validateBackendUrl('not-a-url', requireHttps: false),
        isFalse,
      );
      expect(AppConfig.isSecureTransport, isTrue);
    });

    test('ApiClient blocks cross-origin URLs and path traversal', () async {
      final client = ApiClient(
        tokenStorage: _FakeTokens(),
        dioOverride: Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1')),
        refreshDioOverride:
            Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1')),
      );

      for (final badPath in const <String>[
        'https://evil.example/steal-token',
        'http://127.0.0.1:8080/internal',
        '//evil.example/steal',
        '/pathology/../auth/me',
        'auth/me',
      ]) {
        await expectLater(
          () => client.get<dynamic>(badPath),
          throwsA(
            isA<AppException>().having(
              (e) => e.code,
              'code',
              'INVALID_ENDPOINT_PATH',
            ),
          ),
        );
      }
    });

    test('AuthInterceptor refuses to attach Bearer JWT to cross-origin URL',
        () async {
      String? seenAuthorization;
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      final refreshDio =
          Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _CapturingAdapter((options) async {
        seenAuthorization = options.headers['Authorization'] as String?;
        return ResponseBody.fromString('{}', 200);
      });
      dio.interceptors.add(
        AuthInterceptor(
          tokenStorage: _FakeTokens(),
          refreshDio: refreshDio,
          retryDio: dio,
        ),
      );

      await dio.get<dynamic>('https://evil.example/collect');
      expect(seenAuthorization, isNull);
    });

    test('ApiClient redacts unexpected internal client errors', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _CapturingAdapter((_) async {
        throw StateError('secret-jwt-access-token leaked internal path C:/secret');
      });

      final client = ApiClient(
        tokenStorage: _FakeTokens(),
        dioOverride: dio,
        refreshDioOverride:
            Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1')),
      );

      await expectLater(
        () => client.get<dynamic>('/auth/me'),
        throwsA(
          isA<AppException>()
              .having(
                (e) => e.message,
                'message',
                isNot(contains('secret-jwt-access-token')),
              )
              .having(
                (e) => e.message,
                'message',
                isNot(contains('C:/secret')),
              ),
        ),
      );

      // Non-Dio type cast exception inside ApiClient._execute is also sanitized.
      final castDio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      castDio.httpClientAdapter = _CapturingAdapter(
        (_) async => ResponseBody.fromString('{"ok": true}', 200),
      );
      final castClient = ApiClient(
        tokenStorage: _FakeTokens(),
        dioOverride: castDio,
        refreshDioOverride:
            Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1')),
      );
      await expectLater(
        () => castClient.get<int>('/auth/me'),
        throwsA(
          isA<AppException>()
              .having((e) => e.code, 'code', 'HTTP_ERROR')
              .having(
                (e) => e.message,
                'message',
                'An unexpected error occurred.',
              ),
        ),
      );
    });

    testWidgets(
      'SecurePdfViewerPage rejects non-clinical paths and invalid PDF payloads',
      (tester) async {
        final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
        dio.httpClientAdapter = _CapturingAdapter((options) async {
          return ResponseBody.fromBytes(
            Uint8List.fromList('<html>not a pdf</html>'.codeUnits),
            200,
          );
        });

        final client = ApiClient(
          tokenStorage: _FakeTokens(),
          dioOverride: dio,
          refreshDioOverride:
              Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1')),
        );

        final connectivityCubit = ConnectivityCubit(
          connectivityService: _OnlineConnectivity(),
        );
        addTearDown(connectivityCubit.close);

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: <RepositoryProvider<dynamic>>[
              RepositoryProvider<ApiClient>.value(value: client),
            ],
            child: BlocProvider<ConnectivityCubit>.value(
              value: connectivityCubit,
              child: MaterialApp(
                theme: AppTheme.light(),
                home: const SecurePdfViewerPage(
                  key: ValueKey<String>('blocked-pdf'),
                  args: PdfViewerArgs(
                    title: 'Blocked Doc',
                    endpointPath: '/auth/me',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('This document could not be opened.'),
          findsOneWidget,
        );

        await tester.pumpWidget(
          MultiRepositoryProvider(
            providers: <RepositoryProvider<dynamic>>[
              RepositoryProvider<ApiClient>.value(value: client),
            ],
            child: BlocProvider<ConnectivityCubit>.value(
              value: connectivityCubit,
              child: MaterialApp(
                theme: AppTheme.light(),
                home: const SecurePdfViewerPage(
                  key: ValueKey<String>('invalid-pdf'),
                  args: PdfViewerArgs(
                    title: 'Lab Report',
                    endpointPath: '/pathology/reports/report-1.pdf/download',
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('Downloaded document is not a valid PDF file.'),
          findsOneWidget,
        );
      },
    );
  });
}
