import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/core/widgets/secure_pdf_viewer_page.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'jwt-token-123';

  @override
  Future<String?> readRefreshToken() async => 'ref';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'jwt-token-123', refreshToken: 'ref');

  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _FakeConnectivity implements ConnectivityService {
  final _controller = StreamController<bool>.broadcast();

  @override
  Future<bool> hasNetworkConnection() async => true;

  @override
  Stream<bool> get onStatusChanged => _controller.stream;

  Future<void> dispose() => _controller.close();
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

void main() {
  testWidgets('streams PDF bytes with Bearer auth and verifies %PDF- header', (
    tester,
  ) async {
    var shouldFailInvalidHeader = true;
    final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
    dio.httpClientAdapter = _FakeAdapter((options) async {
      expect(options.headers['Authorization'], 'Bearer jwt-token-123');
      if (shouldFailInvalidHeader) {
        return ResponseBody.fromBytes(
          utf8.encode('<html>error</html>'),
          200,
        );
      }
      return ResponseBody.fromBytes(
        utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n'),
        200,
      );
    });

    final apiClient = ApiClient(tokenStorage: _MemTokens(), dioOverride: dio);
    final connectivity = _FakeConnectivity();
    addTearDown(connectivity.dispose);

    await tester.pumpWidget(
      RepositoryProvider<ApiClient>.value(
        value: apiClient,
        child: BlocProvider<ConnectivityCubit>(
          create: (_) =>
              ConnectivityCubit(connectivityService: connectivity)..initialize(),
          child: MaterialApp(
            home: SecurePdfViewerPage(
              args: PdfViewerArgs(
                title: 'Lab Report PDF',
                endpointPath: '/pathology/reports/cbc.pdf/download',
                pdfContentBuilder: (context, bytes, sourceName) => Text(
                  'Rendered PDF (${bytes.length} bytes) for $sourceName',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PDF access failed'), findsOneWidget);
    expect(find.textContaining('not a valid PDF'), findsOneWidget);

    shouldFailInvalidHeader = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Rendered PDF'),
      findsOneWidget,
    );
  });
}
