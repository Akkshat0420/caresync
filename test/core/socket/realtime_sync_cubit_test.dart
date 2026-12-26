import 'dart:async';

import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/socket/realtime_sync_cubit.dart';
import 'package:caresync_staff/core/socket/socket_io_sync_service.dart';
import 'package:caresync_staff/core/socket/socket_service.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemTokens implements TokenStorage {
  @override
  Future<void> clearTokens() async {}

  @override
  Future<String?> readAccessToken() async => 'jwt-abc';

  @override
  Future<String?> readRefreshToken() async => 'ref-abc';

  @override
  Future<AuthTokens?> readTokens() async =>
      const AuthTokens(accessToken: 'jwt-abc', refreshToken: 'ref-abc');

  @override
  Future<void> saveTokens(AuthTokens tokens) async {}
}

class _FakeConnectivity implements ConnectivityService {
  bool online = true;
  final _c = StreamController<bool>.broadcast();

  @override
  Future<bool> hasNetworkConnection() async => online;

  @override
  Stream<bool> get onStatusChanged => _c.stream;

  void setOnline(bool value) {
    online = value;
    _c.add(value);
  }

  Future<void> dispose() => _c.close();
}

class _FakeSocketService implements SocketService {
  final _statusCtrl = StreamController<SocketConnectionStatus>.broadcast();
  final _eventCtrl = StreamController<RealtimeSyncEvent>.broadcast();
  SocketConnectionStatus _status = SocketConnectionStatus.disconnected;
  int connectCount = 0;
  int disconnectCount = 0;

  @override
  SocketConnectionStatus get currentStatus => _status;

  @override
  Stream<RealtimeSyncEvent> get eventStream => _eventCtrl.stream;

  @override
  bool get hasVerifiedEvents => true;

  @override
  Stream<SocketConnectionStatus> get statusStream => _statusCtrl.stream;

  @override
  Future<void> connect({required String accessToken}) async {
    connectCount++;
    _status = SocketConnectionStatus.connected;
    _statusCtrl.add(_status);
  }

  @override
  Future<void> disconnect() async {
    disconnectCount++;
    _status = SocketConnectionStatus.disconnected;
    _statusCtrl.add(_status);
  }

  void pushStatus(SocketConnectionStatus next) {
    _status = next;
    _statusCtrl.add(next);
  }

  void pushEvent(RealtimeSyncEvent event) {
    _eventCtrl.add(event);
  }

  @override
  void dispose() {
    _statusCtrl.close();
    _eventCtrl.close();
  }
}

void main() {
  group('SocketIoSyncService & RealtimeSyncCubit', () {
    test('SocketIoSyncService stays unconfigured when event contract is empty', () async {
      final service = SocketIoSyncService();
      await service.connect(accessToken: 'jwt-1');

      expect(service.hasVerifiedEvents, isFalse);
      expect(service.currentStatus, SocketConnectionStatus.unconfigured);
      service.dispose();
    });

    test('handles reconnection on network recovery, lifecycle resume, and verified socket events', () async {
      final socket = _FakeSocketService();
      final connectivity = _FakeConnectivity();
      var syncCalls = 0;

      final cubit = RealtimeSyncCubit(
        socketService: socket,
        tokenStorage: _MemTokens(),
        connectivityService: connectivity,
        enablePeriodicPolling: false,
        onSyncRoleData: (role, userId) async {
          expect(role, StaffRole.doctor);
          expect(userId, 'doc_1');
          syncCalls++;
        },
      );

      await cubit.startForUser(role: StaffRole.doctor, userId: 'doc_1');
      expect(socket.connectCount, 1);
      expect(cubit.state.socketStatus, SocketConnectionStatus.connected);

      // Reconnecting status surfaces cleanly.
      socket.pushStatus(SocketConnectionStatus.reconnecting);
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.socketStatus, SocketConnectionStatus.reconnecting);

      // Verified Socket.IO event triggers operational alert + sync.
      socket.pushEvent(
        RealtimeSyncEvent(
          kind: RealtimeEventKind.queueUpdate,
          eventName: 'verified:queue',
          receivedAt: DateTime(2026, 12, 15, 10, 0),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      expect(syncCalls, 1);
      expect(cubit.state.alerts.length, 1);
      expect(cubit.state.unreadAlertCount, 1);

      // Mark read clears badge count.
      cubit.markAlertsRead();
      expect(cubit.state.unreadAlertCount, 0);

      // Network offline -> online recovery reconnects socket & re-syncs.
      connectivity.setOnline(false);
      await Future<void>.delayed(Duration.zero);
      connectivity.setOnline(true);
      await Future<void>.delayed(Duration.zero);
      expect(socket.connectCount, 2);
      expect(syncCalls, 2);

      // App background pause -> foreground resume re-syncs.
      await cubit.handleLifecycleChange(AppLifecycleState.paused);
      expect(cubit.state.isPausedInBackground, isTrue);
      await cubit.handleLifecycleChange(AppLifecycleState.resumed);
      expect(cubit.state.isPausedInBackground, isFalse);
      expect(syncCalls, 3);

      await cubit.stop();
      expect(socket.disconnectCount, 1);

      await cubit.close();
      await connectivity.dispose();
      socket.dispose();
    });
  });
}
