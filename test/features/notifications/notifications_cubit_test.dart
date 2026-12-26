import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:caresync_staff/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:caresync_staff/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:caresync_staff/features/notifications/presentation/bloc/notifications_state.dart';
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
  group('NotificationsRepositoryImpl & NotificationsCubit', () {
    test('parses dispatch logs, masks phones, and filters by channel', () async {
      final dio = Dio(BaseOptions(baseUrl: 'https://clinic.test/api/v1'));
      dio.httpClientAdapter = _FakeAdapter((options) async {
        expect(options.path, '/notifications/logs');
        expect(options.queryParameters['limit'], 50);
        return ResponseBody.fromString(
          jsonEncode(<String, dynamic>{
            'logs': <Map<String, dynamic>>[
              <String, dynamic>{
                'id': 'n1',
                'recipientPhone': '9876543210',
                'channel': 'WHATSAPP',
                'templateName': 'BOOKING_CONFIRMATION',
                'status': 'SENT',
                'attemptsMade': 1,
              },
              <String, dynamic>{
                'id': 'n2',
                'recipientPhone': '9123456789',
                'channel': 'SMS',
                'templateName': 'LAB_REPORT_READY',
                'status': 'FAILED',
                'errorMessage': 'Gateway timeout',
                'attemptsMade': 3,
              },
            ],
          }),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>[Headers.jsonContentType],
          },
        );
      });

      final repo = NotificationsRepositoryImpl(
        remoteDataSource: NotificationsRemoteDataSource(
          apiClient: ApiClient(tokenStorage: _MemTokens(), dioOverride: dio),
        ),
      );
      final cubit = NotificationsCubit(repository: repo);

      await cubit.loadLogs();
      expect(cubit.state.totalCount, 2);
      expect(cubit.state.deliveredCount, 1);
      expect(cubit.state.failedCount, 1);
      expect(cubit.state.logs.first.maskedRecipient, '••••3210');

      cubit.setChannelFilter(NotificationChannelFilter.sms);
      expect(cubit.state.filteredLogs.length, 1);
      expect(cubit.state.filteredLogs.first.id, 'n2');

      await cubit.close();
    });
  });
}
