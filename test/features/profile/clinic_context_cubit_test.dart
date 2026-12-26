import 'dart:convert';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:caresync_staff/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_state.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'acc';

  @override
  Future<String?> readRefreshToken() async => 'ref';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'acc', refreshToken: 'ref');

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

void main() {
  group('ProfileRepositoryImpl & ClinicContextCubit', () {
    test('parses GET /clinic payload cleanly', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        expect(options.path, '/clinic');
        return ResponseBody.fromString(
          jsonEncode(<String, dynamic>{
            'data': <String, dynamic>{
              'id': 'cl_1',
              'name': 'Aarogya Care Clinic',
              'phone': '011-40001234',
              'address': 'MG Road, Sector 14',
              'defaultConsultationFee': 500,
              'avgConsultationMinutes': 12,
              'workingHours': <String, dynamic>{
                'open': '09:00',
                'close': '20:00',
              },
            },
          }),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final repo = ProfileRepositoryImpl(
        remoteDataSource: ProfileRemoteDataSource(
          apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
        ),
      );

      final clinic = await repo.fetchClinicProfile();
      expect(clinic.name, 'Aarogya Care Clinic');
      expect(clinic.formattedHours, '09:00 – 20:00');
      expect(clinic.defaultConsultationFee, 500);
    });

    blocTest<ClinicContextCubit, ClinicContextState>(
      'emits loading then loaded ClinicProfile',
      build: () {
        final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
        dio.httpClientAdapter = _FakeAdapter((_) async {
          return ResponseBody.fromString(
            jsonEncode(<String, dynamic>{'name': 'CareSync Clinic'}),
            200,
            headers: <String, List<String>>{
              Headers.contentTypeHeader: <String>[Headers.jsonContentType],
            },
          );
        });
        return ClinicContextCubit(
          profileRepository: ProfileRepositoryImpl(
            remoteDataSource: ProfileRemoteDataSource(
              apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
            ),
          ),
        );
      },
      act: (cubit) => cubit.loadClinic(),
      expect: () => const <ClinicContextState>[
        ClinicContextState(status: ClinicContextStatus.loading),
        ClinicContextState(
          status: ClinicContextStatus.loaded,
          clinic: ClinicProfile(name: 'CareSync Clinic'),
        ),
      ],
    );
  });
}
