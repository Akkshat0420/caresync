import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/doctor/data/datasources/doctor_remote_datasource.dart';
import 'package:caresync_staff/features/doctor/data/repositories/doctor_repository_impl.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'doc-jwt';

  @override
  Future<String?> readRefreshToken() async => 'ref';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'doc-jwt', refreshToken: 'ref');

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
  group('DoctorRepositoryImpl', () {
    test('parses doctor queue, voice AI suggestions, and prescription submission', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        if (options.path == '/prescriptions/queue') {
          return _json(<String, dynamic>{
            'queue': <Map<String, dynamic>>[
              <String, dynamic>{
                'appointmentId': 'apt_1',
                'patientName': 'Ramesh Kumar',
                'patientPhone': '9876543210',
                'tokenNumber': 4,
                'status': 'ARRIVED',
              },
            ],
          });
        }
        if (options.path == '/prescriptions/parse-voice') {
          return _json(<String, dynamic>{
            'data': <String, dynamic>{
              'chiefComplaints': <String>['Bukhar 3 din se'],
              'diagnosis': 'Viral fever',
              'medicines': <Map<String, dynamic>>[
                <String, dynamic>{
                  'name': 'Paracetamol 650mg',
                  'dosage': '650mg',
                  'frequency': 'BD',
                  'durationDays': 5,
                },
              ],
              'labTests': <Map<String, dynamic>>[
                <String, dynamic>{'testName': 'CBC', 'urgency': 'ROUTINE'},
              ],
            },
          });
        }
        if (options.path == '/prescriptions') {
          final body = options.data as Map<String, dynamic>;
          expect(body['appointmentId'], 'apt_1');
          return _json(<String, dynamic>{
            'prescription': <String, dynamic>{
              'id': 'rx_100',
              'appointmentId': 'apt_1',
              'diagnosis': 'Viral fever',
            },
          }, statusCode: 201);
        }
        return _json(<String, dynamic>{});
      });

      final repo = DoctorRepositoryImpl(
        remoteDataSource: DoctorRemoteDataSource(
          apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
        ),
      );

      final queue = await repo.fetchDoctorQueue(doctorId: 'doc_1');
      expect(queue.length, 1);
      expect(queue.first.tokenNumber, '4');

      final parsed = await repo.parseVoiceTranscript(
        'Bukhar 3 din se, Paracetamol 650mg',
      );
      expect(parsed.diagnosis, 'Viral fever');
      expect(parsed.medicines.first.name, 'Paracetamol 650mg');
      expect(parsed.labTests.first.testName, 'CBC');

      final created = await repo.createPrescription(
        const CreatePrescriptionPayload(
          appointmentId: 'apt_1',
          diagnosis: 'Viral fever',
          medicines: <PrescriptionMedicine>[
            PrescriptionMedicine(name: 'Paracetamol 650mg'),
          ],
        ),
      );
      expect(created?.id, 'rx_100');
    });

    test('fails softly when inventory or pathology read is restricted for DOCTOR', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter(
        (_) async => _json(<String, dynamic>{'message': 'Forbidden'}, statusCode: 403),
      );

      final repo = DoctorRepositoryImpl(
        remoteDataSource: DoctorRemoteDataSource(
          apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
        ),
      );

      expect(await repo.searchMedicines('Para'), isEmpty);
      expect(await repo.fetchAuthorizedLabOrders(), isEmpty);
    });
  });
}
