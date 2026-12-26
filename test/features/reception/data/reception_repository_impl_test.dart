import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/reception/data/datasources/reception_remote_datasource.dart';
import 'package:caresync_staff/features/reception/data/repositories/reception_repository_impl.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'rec-jwt';

  @override
  Future<String?> readRefreshToken() async => 'ref';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'rec-jwt', refreshToken: 'ref');

  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _StubAdapter implements HttpClientAdapter {
  _StubAdapter(this.handler);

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
    headers: const <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

void main() {
  test('ReceptionRepositoryImpl handles doctors, appointments, booking, QR check-in, and UPI payment',
      () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
    final calls = <String>[];
    dio.httpClientAdapter = _StubAdapter((options) async {
      calls.add('${options.method} ${options.path}');
      if (options.path == '/auth/users') {
        return _json(<String, dynamic>{
          'users': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'doc_1',
              'name': 'Dr. Sharma',
              'specialization': 'General Medicine',
              'isActive': true,
            },
          ],
        });
      }
      if (options.path == '/appointments/slots') {
        return _json(<String, dynamic>{
          'slots': <Map<String, dynamic>>[
            <String, dynamic>{
              'slotTime': '10:15',
              'available': true,
              'remainingCapacity': 2,
            },
          ],
        });
      }
      if (options.path == '/appointments' && options.method == 'GET') {
        return _json(<String, dynamic>{
          'appointments': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'apt_1',
              'doctorId': 'doc_1',
              'doctorName': 'Dr. Sharma',
              'patientName': 'Riya Mehta',
              'patientPhone': '9876543210',
              'tokenNumber': 4,
              'slotTime': '10:00',
              'status': 'BOOKED',
            },
          ],
        });
      }
      if (options.path == '/appointments' && options.method == 'POST') {
        return _json(<String, dynamic>{
          'appointment': <String, dynamic>{
            'id': 'apt_2',
            'patientName': 'Arjun Rao',
            'tokenNumber': 5,
            'status': 'BOOKED',
          },
        }, statusCode: 201);
      }
      if (options.path == '/appointments/queue/live') {
        return _json(<String, dynamic>{
          'currentToken': 3,
          'waitingCount': 2,
          'estimatedWaitMinutes': 14,
          'queue': <Map<String, dynamic>>[
            <String, dynamic>{
              'appointmentId': 'apt_1',
              'patientName': 'Riya Mehta',
              'tokenNumber': 4,
              'status': 'ARRIVED',
            },
          ],
        });
      }
      if (options.path == '/appointments/check-in-qr') {
        return _json(<String, dynamic>{
          'message': 'Checked in',
          'appointment': <String, dynamic>{
            'id': 'apt_1',
            'tokenNumber': 4,
            'status': 'ARRIVED',
          },
          'estimatedWaitMinutes': 10,
        });
      }
      if (options.path == '/appointments/apt_1/cancel') {
        return _json(<String, dynamic>{'success': true});
      }
      if (options.path == '/billing/transactions') {
        return _json(<String, dynamic>{
          'transactions': <Map<String, dynamic>>[
            <String, dynamic>{
              'id': 'tx_1',
              'referenceType': 'CONSULTATION',
              'patientName': 'Riya Mehta',
              'amount': 500,
              'paymentMethod': 'UPI',
              'paymentStatus': 'PAID',
            },
          ],
        });
      }
      if (options.path == '/billing/payments') {
        return _json(<String, dynamic>{
          'payment': <String, dynamic>{
            'id': 'tx_2',
            'referenceType': 'CONSULTATION',
            'amount': 500,
            'paymentMethod': 'UPI',
            'paymentStatus': 'PENDING',
            'upiQrPayload': 'upi://pay?pa=clinic@upi&am=500',
          },
        }, statusCode: 201);
      }
      return _json(<String, dynamic>{});
    });

    final repo = ReceptionRepositoryImpl(
      remoteDataSource: ReceptionRemoteDataSource(
        apiClient: ApiClient(
          tokenStorage: _MemTokens(),
          dioOverride: dio,
          refreshDioOverride: dio,
        ),
      ),
    );

    final doctors = await repo.fetchDoctors();
    expect(doctors.single.name, 'Dr. Sharma');

    final slots = await repo.fetchAvailableSlots(
      doctorId: 'doc_1',
      date: '2026-12-16',
    );
    expect(slots.single.slotTime, '10:15');

    final appts = await repo.fetchAppointments(date: '2026-12-16');
    expect(appts.single.patientName, 'Riya Mehta');

    final booked = await repo.bookAppointment(
      const BookAppointmentInput(
        doctorId: 'doc_1',
        patientName: 'Arjun Rao',
        patientPhone: '9876500001',
        appointmentDate: '2026-12-16',
        slotTime: '10:15',
      ),
    );
    expect(booked?.tokenNumber, '5');

    final queue = await repo.fetchLiveQueue(doctorId: 'doc_1');
    expect(queue?.waitingCount, 2);
    expect(queue?.currentToken, '3');

    final checkIn = await repo.submitQrCheckIn(
      const QrCheckInInput(
        clinicId: 'clinic_1',
        qrSecret: 'gate-secret',
        appointmentId: 'apt_1',
      ),
    );
    expect(checkIn.status, 'ARRIVED');
    expect(checkIn.tokenNumber, '4');

    await repo.cancelAppointment('apt_1');

    final txs = await repo.fetchTransactions();
    expect(txs.single.paymentStatus, 'PAID');

    final payment = await repo.createPayment(
      const CreatePaymentInput(
        referenceType: 'CONSULTATION',
        referenceId: 'apt_1',
        patientName: 'Riya Mehta',
        patientPhone: '9876543210',
        amount: 500,
        paymentMethod: 'UPI',
        gateway: 'RAZORPAY',
      ),
    );
    expect(payment.paymentStatus, 'PENDING');
    expect(payment.upiQrPayload, contains('upi://pay'));
    expect(calls, contains('PATCH /appointments/apt_1/cancel'));
  });
}
