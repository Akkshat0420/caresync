import 'dart:async';

import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/socket/realtime_sync_state.dart';
import 'package:caresync_staff/core/socket/socket_service.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef RoleSyncCallback = Future<void> Function(
  StaffRole role,
  String userId,
);

/// Coordinates Socket.IO lifecycle, periodic REST polling fallback, reconnect
/// recovery, app foreground/background pausing, and operational alerts.
class RealtimeSyncCubit extends Cubit<RealtimeSyncState> {
  RealtimeSyncCubit({
    required SocketService socketService,
    required TokenStorage tokenStorage,
    required ConnectivityService connectivityService,
    required RoleSyncCallback onSyncRoleData,
    Duration pollInterval = const Duration(seconds: 25),
    bool enablePeriodicPolling = true,
  })  : _socketService = socketService,
        _tokenStorage = tokenStorage,
        _connectivityService = connectivityService,
        _onSyncRoleData = onSyncRoleData,
        _pollInterval = pollInterval,
        _enablePeriodicPolling = enablePeriodicPolling,
        super(
          RealtimeSyncState(socketStatus: socketService.currentStatus),
        ) {
    _statusSub = _socketService.statusStream.listen((status) {
      if (!isClosed) {
        emit(state.copyWith(socketStatus: status));
      }
    });
    _eventSub = _socketService.eventStream.listen(_handleSocketEvent);
    _connectivitySub = _connectivityService.onStatusChanged.listen(
      _handleConnectivityChange,
    );
  }

  final SocketService _socketService;
  final TokenStorage _tokenStorage;
  final ConnectivityService _connectivityService;
  final RoleSyncCallback _onSyncRoleData;
  final Duration _pollInterval;
  final bool _enablePeriodicPolling;

  StreamSubscription<SocketConnectionStatus>? _statusSub;
  StreamSubscription<RealtimeSyncEvent>? _eventSub;
  StreamSubscription<bool>? _connectivitySub;
  Timer? _pollTimer;

  StaffRole? _activeRole;
  String? _activeUserId;
  bool _wasOffline = false;

  Future<void> startForUser({
    required StaffRole role,
    required String userId,
  }) async {
    _activeRole = role;
    _activeUserId = userId;
    emit(state.copyWith(active: true));

    final token = await _tokenStorage.readAccessToken();
    if (token != null && token.isNotEmpty) {
      await _socketService.connect(accessToken: token);
    }
    _restartPollingTimer();
  }

  Future<void> stop() async {
    _activeRole = null;
    _activeUserId = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    await _socketService.disconnect();
    emit(const RealtimeSyncState());
  }

  Future<void> triggerSyncNow() async {
    final role = _activeRole;
    final userId = _activeUserId;
    if (role == null || userId == null || state.isSyncing) return;

    final online = await _connectivityService.hasNetworkConnection();
    if (!online) return;

    emit(state.copyWith(isSyncing: true));
    try {
      await _onSyncRoleData(role, userId);
      if (!isClosed) {
        emit(
          state.copyWith(
            isSyncing: false,
            lastSyncedAt: DateTime.now(),
          ),
        );
      }
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(isSyncing: false));
      }
    }
  }

  /// Publishes an operational delta alert detected during sync or Socket.IO event.
  void recordOperationalAlert({
    required String id,
    required RealtimeEventKind kind,
    required String title,
    required String detail,
  }) {
    if (state.alerts.any((a) => a.id == id)) return;
    final next = <RealtimeOperationalAlert>[
      RealtimeOperationalAlert(
        id: id,
        kind: kind,
        title: title,
        detail: detail,
        timestamp: DateTime.now(),
      ),
      ...state.alerts,
    ].take(25).toList();

    emit(
      state.copyWith(
        alerts: next,
        unreadAlertCount: state.unreadAlertCount + 1,
      ),
    );
  }

  void markAlertsRead() {
    if (state.unreadAlertCount == 0) return;
    emit(state.copyWith(unreadAlertCount: 0));
  }

  Future<void> handleLifecycleChange(AppLifecycleState lifecycle) async {
    if (!state.active) return;

    if (lifecycle == AppLifecycleState.paused ||
        lifecycle == AppLifecycleState.hidden ||
        lifecycle == AppLifecycleState.detached) {
      _pollTimer?.cancel();
      _pollTimer = null;
      emit(state.copyWith(isPausedInBackground: true));
    } else if (lifecycle == AppLifecycleState.resumed &&
        state.isPausedInBackground) {
      emit(state.copyWith(isPausedInBackground: false));
      final token = await _tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        await _socketService.connect(accessToken: token);
      }
      _restartPollingTimer();
      await triggerSyncNow();
    }
  }

  Future<void> _handleConnectivityChange(bool isOnline) async {
    if (!isOnline) {
      _wasOffline = true;
      return;
    }

    if (_wasOffline && state.active) {
      _wasOffline = false;
      final token = await _tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        await _socketService.connect(accessToken: token);
      }
      await triggerSyncNow();
    }
  }

  void _handleSocketEvent(RealtimeSyncEvent event) {
    recordOperationalAlert(
      id: '${event.eventName}-${event.receivedAt.millisecondsSinceEpoch}',
      kind: event.kind,
      title: _labelForKind(event.kind),
      detail: 'Updated in real time for your clinic workspace.',
    );
    unawaited(triggerSyncNow());
  }

  void _restartPollingTimer() {
    _pollTimer?.cancel();
    if (!_enablePeriodicPolling || !_activeIsSet) return;
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      unawaited(triggerSyncNow());
    });
  }

  bool get _activeIsSet => _activeRole != null && _activeUserId != null;

  static String _labelForKind(RealtimeEventKind kind) {
    switch (kind) {
      case RealtimeEventKind.newOrder:
        return 'New Order Received';
      case RealtimeEventKind.newPrescription:
        return 'New Digital Parcha';
      case RealtimeEventKind.labStatusUpdate:
        return 'Lab Status Updated';
      case RealtimeEventKind.queueUpdate:
        return 'OPD Queue Updated';
      case RealtimeEventKind.reportReady:
        return 'Lab Report Alert';
    }
  }

  @override
  Future<void> close() async {
    _pollTimer?.cancel();
    await _statusSub?.cancel();
    await _eventSub?.cancel();
    await _connectivitySub?.cancel();
    return super.close();
  }
}
