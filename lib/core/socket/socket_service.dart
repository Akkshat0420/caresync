import 'package:equatable/equatable.dart';

/// Connection lifecycle states for real-time clinic synchronization.
enum SocketConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  unconfigured,
}

enum RealtimeEventKind {
  newOrder,
  newPrescription,
  labStatusUpdate,
  queueUpdate,
  reportReady,
}

class RealtimeSyncEvent extends Equatable {
  const RealtimeSyncEvent({
    required this.kind,
    required this.eventName,
    required this.receivedAt,
    this.payload,
  });

  final RealtimeEventKind kind;
  final String eventName;
  final DateTime receivedAt;
  final Map<String, dynamic>? payload;

  @override
  List<Object?> get props => [kind, eventName, receivedAt, payload];
}

/// Verified backend Socket.IO event mapping.
///
/// Remains empty until backend confirms Socket.IO auth handshake and event names.
/// Never invent or guess Socket.IO event strings.
class SocketEventContract {
  const SocketEventContract({
    this.verifiedEvents = const <String, RealtimeEventKind>{},
  });

  final Map<String, RealtimeEventKind> verifiedEvents;

  bool get hasVerifiedEvents => verifiedEvents.isNotEmpty;
}

abstract class SocketService {
  Stream<SocketConnectionStatus> get statusStream;
  Stream<RealtimeSyncEvent> get eventStream;
  SocketConnectionStatus get currentStatus;
  bool get hasVerifiedEvents;

  Future<void> connect({required String accessToken});
  Future<void> disconnect();
  void dispose();
}
