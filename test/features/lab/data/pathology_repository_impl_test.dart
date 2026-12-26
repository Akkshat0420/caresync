import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/lab/data/datasources/pathology_remote_datasource.dart';
import 'package:caresync_staff/features/lab/data/repositories/pathology_repository_impl.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'lab-jwt';

  @override
  Future<String?> readRefreshToken() async => 'ref';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'lab-jwt', refreshToken: 'ref');

  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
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

ResponseBody _json(Object data, {int statusCode = 200}) =>
    ResponseBody.fromString(
      jsonEncode(data),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );

void main() {
  group('PathologyRepositoryImpl', () {
    test('fetches orders, updates test values/abnormal flags, and uploads valid PDF', () async {
      var uploadCalled = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/pathology/orders' && options.method == 'GET') {
          return _json(<String, dynamic>{
            'orders': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'ord_1',
                'patientName': 'Sunita Devi',
                'patientPhone': '9876543210',
                'doctorName': 'Dr. Mehta',
                'overallStatus': 'PENDING',
                'tests': <Map<String, dynamic>>[
                  <String, dynamic>{
                    'testName': 'CBC',
                    'status': 'PENDING',
                    'urgency': 'URGENT',
                    'isAbnormal': false,
                  },
                ],
              },
            ],
          });
        }
        if (options.path == '/pathology/orders/ord_1/status' &&
            options.method == 'PATCH') {
          final body = options.data as Map<String, dynamic>;
          expect(body['overallStatus'], 'COLLECTED');
          return _json(<String, dynamic>{
            'order': <String, dynamic>{
              'id': 'ord_1',
              'patientName': 'Sunita Devi',
              'overallStatus': 'COLLECTED',
              'hasAbnormal': true,
              'tests': body['tests'],
            },
          });
        }
        if (options.path == '/pathology/orders/ord_1/report' &&
            options.method == 'POST') {
          uploadCalled = true;
          return _json(<String, dynamic>{
            'order': <String, dynamic>{
              'id': 'ord_1',
              'patientName': 'Sunita Devi',
              'overallStatus': 'COMPLETED',
              'reportFilename': 'cbc_sunita.pdf',
              'tests': <Map<String, dynamic>>[],
            },
          });
        }
        return _json(<String, dynamic>{});
      });

      final repo = PathologyRepositoryImpl(
        remoteDataSource: PathologyRemoteDataSource(
          apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
        ),
      );

      final orders = await repo.fetchOrders();
      expect(orders.length, 1);
      expect(orders.first.tests.first.urgency, 'URGENT');

      final updated = await repo.updateOrderStatus(
        orderId: 'ord_1',
        input: const UpdatePathologyOrderInput(
          overallStatus: 'COLLECTED',
          tests: <PathologyTestItem>[
            PathologyTestItem(
              testName: 'CBC',
              status: 'COMPLETED',
              resultValue: '8.4 g/dL',
              referenceRange: '12-16 g/dL',
              isAbnormal: true,
            ),
          ],
        ),
      );
      expect(updated?.hasAbnormal, isTrue);

      final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4\n...'));
      final uploaded = await repo.uploadReportPdf(
        orderId: 'ord_1',
        filename: 'cbc_sunita.pdf',
        bytes: pdfBytes,
      );
      expect(uploadCalled, isTrue);
      expect(uploaded?.reportFilename, 'cbc_sunita.pdf');
    });

    test('rejects invalid PDF bytes client-side before upload request', () async {
      var networkHit = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((_) async {
        networkHit = true;
        return _json(<String, dynamic>{});
      });

      final repo = PathologyRepositoryImpl(
        remoteDataSource: PathologyRemoteDataSource(
          apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
        ),
      );

      await expectLater(
        () => repo.uploadReportPdf(
          orderId: 'ord_1',
          filename: 'fake.pdf',
          bytes: Uint8List.fromList(utf8.encode('<html>not pdf</html>')),
        ),
        throwsA(isA<Failure>().having((f) => f.code, 'code', 'INVALID_PDF')),
      );
      expect(networkHit, isFalse);
    });
  });
}
