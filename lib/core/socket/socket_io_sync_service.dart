import 'dart:async';

import 'package:caresync_staff/app/config/app_config.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/core/socket/socket_service.dart';
import 'package:socket_io_client/socket_io_client.dart' as sio;

typedef SocketFactory = sio.Socket Function(String url, Map<String, dynamic> opts);

/// Concrete Socket.IO client wrapper enforcing strict verified-event binding.
///
/// When [eventContract.hasVerifiedEvents] is `false`, stays safely in
/// [SocketConnectionStatus.unconfigured] without inventing event listeners while
/// REST polling handles synchronization.
class SocketIoSyncService implements SocketService {
  SocketIoSyncService({
    String? baseUrl,
    SocketEventContract eventContract = const SocketEventContract(),
    SocketFactory? socketFactory,
  })  : _baseUrl = baseUrl ?? AppConfig.socketBaseUrl,
        _eventContract = eventContract,
        _socketFactory = socketFactory ?? _defaultSocketFactory;

  final String _baseUrl;
  final SocketEventContract _eventContract;
  final SocketFactory _socketFactory;

  final StreamController<SocketConnectionStatus> _statusController =
      StreamController<SocketConnectionStatus>.broadcast();
  final StreamController<RealtimeSyncEvent> _eventController =
      StreamController<RealtimeSyncEvent>.broadcast();

  sio.Socket? _socket;
  SocketConnectionStatus _status = SocketConnectionStatus.disconnected;
  bool _disposed = false;

  static sio.Socket _defaultSocketFactory(
    String url,
    Map<String, dynamic> opts,
  ) =>
      sio.io(url, opts);

  @override
  Stream<SocketConnectionStatus> get statusStream => _statusController.stream;

  @override
  Stream<RealtimeSyncEvent> get eventStream => _eventController.stream;

  @override
  SocketConnectionStatus get currentStatus => _status;

  @override
  bool get hasVerifiedEvents => _eventContract.hasVerifiedEvents;

  void _emitStatus(SocketConnectionStatus next) {
    if (_disposed || _status == next) return;
    _status = next;
    _statusController.add(next);
  }

  @override
  Future<void> connect({required String accessToken}) async {
    if (_disposed) return;

    if (!_eventContract.hasVerifiedEvents) {
      // Do not open unverified Socket.IO listeners or invent event names.
      _emitStatus(SocketConnectionStatus.unconfigured);
      return;
    }

    await disconnect();
    if (_disposed) return;

    _emitStatus(SocketConnectionStatus.connecting);

    final opts = sio.OptionBuilder()
        .setTransports(<String>['websocket'])
        .disableAutoConnect()
        .enableReconnection()
        .setReconnectionDelay(2000)
        .setReconnectionDelayMax(10000)
        .setAuth(<String, dynamic>{'token': accessToken})
        .setExtraHeaders(<String, String>{
          'Authorization': 'Bearer $accessToken',
        })
        .build();

    final socket = _socketFactory(_baseUrl, opts);
    _socket = socket;

    socket.onConnect((_) => _emitStatus(SocketConnectionStatus.connected));
    socket.onReconnectAttempt(
      (_) => _emitStatus(SocketConnectionStatus.reconnecting),
    );
    socket.onReconnect((_) => _emitStatus(SocketConnectionStatus.connected));
    socket.onReconnectError(
      (_) => _emitStatus(SocketConnectionStatus.reconnecting),
    );
    socket.onConnectError(
      (_) => _emitStatus(SocketConnectionStatus.reconnecting),
    );
    socket.onDisconnect((_) => _emitStatus(SocketConnectionStatus.disconnected));

    for (final entry in _eventContract.verifiedEvents.entries) {
      socket.on(entry.key, (dynamic raw) {
        if (_disposed) return;
        _eventController.add(
          RealtimeSyncEvent(
            kind: entry.value,
            eventName: entry.key,
            receivedAt: DateTime.now(),
            payload: ResponseNormalizer.asMap(raw),
          ),
        );
      });
    }

    socket.connect();
  }

  @override
  Future<void> disconnect() async {
    final existing = _socket;
    _socket = null;
    if (existing != null) {
      existing.dispose();
    }
    if (_eventContract.hasVerifiedEvents) {
      _emitStatus(SocketConnectionStatus.disconnected);
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    final existing = _socket;
    _socket = null;
    existing?.dispose();
    _statusController.close();
    _eventController.close();
  }
}
