import 'package:caresync_staff/core/socket/socket_service.dart';
import 'package:equatable/equatable.dart';

class RealtimeOperationalAlert extends Equatable {
  const RealtimeOperationalAlert({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.timestamp,
  });

  final String id;
  final RealtimeEventKind kind;
  final String title;
  final String detail;
  final DateTime timestamp;

  @override
  List<Object?> get props => [id, kind, title, detail, timestamp];
}

class RealtimeSyncState extends Equatable {
  const RealtimeSyncState({
    this.active = false,
    this.socketStatus = SocketConnectionStatus.unconfigured,
    this.isSyncing = false,
    this.isPausedInBackground = false,
    this.lastSyncedAt,
    this.alerts = const <RealtimeOperationalAlert>[],
    this.unreadAlertCount = 0,
  });

  final bool active;
  final SocketConnectionStatus socketStatus;
  final bool isSyncing;
  final bool isPausedInBackground;
  final DateTime? lastSyncedAt;
  final List<RealtimeOperationalAlert> alerts;
  final int unreadAlertCount;

  RealtimeSyncState copyWith({
    bool? active,
    SocketConnectionStatus? socketStatus,
    bool? isSyncing,
    bool? isPausedInBackground,
    DateTime? lastSyncedAt,
    List<RealtimeOperationalAlert>? alerts,
    int? unreadAlertCount,
  }) {
    return RealtimeSyncState(
      active: active ?? this.active,
      socketStatus: socketStatus ?? this.socketStatus,
      isSyncing: isSyncing ?? this.isSyncing,
      isPausedInBackground: isPausedInBackground ?? this.isPausedInBackground,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      alerts: alerts ?? this.alerts,
      unreadAlertCount: unreadAlertCount ?? this.unreadAlertCount,
    );
  }

  @override
  List<Object?> get props => [
        active,
        socketStatus,
        isSyncing,
        isPausedInBackground,
        lastSyncedAt,
        alerts,
        unreadAlertCount,
      ];
}
