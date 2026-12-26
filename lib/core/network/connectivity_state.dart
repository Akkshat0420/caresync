import 'package:equatable/equatable.dart';

enum NetworkStatus { initial, online, offline }

class ConnectivityState extends Equatable {
  const ConnectivityState({
    this.status = NetworkStatus.initial,
  });

  final NetworkStatus status;

  bool get isOffline => status == NetworkStatus.offline;
  bool get isOnline => status == NetworkStatus.online;

  @override
  List<Object?> get props => [status];
}
