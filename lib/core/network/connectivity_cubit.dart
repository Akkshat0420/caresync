import 'dart:async';

import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/network/connectivity_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Tracks device internet availability so clinical screens warn staff before writes fail.
class ConnectivityCubit extends Cubit<ConnectivityState> {
  ConnectivityCubit({required ConnectivityService connectivityService})
      : _service = connectivityService,
        super(const ConnectivityState());

  final ConnectivityService _service;
  StreamSubscription<bool>? _subscription;

  Future<void> initialize() async {
    final online = await _service.hasNetworkConnection();
    emit(
      ConnectivityState(
        status: online ? NetworkStatus.online : NetworkStatus.offline,
      ),
    );

    await _subscription?.cancel();
    _subscription = _service.onStatusChanged.listen((isOnline) {
      emit(
        ConnectivityState(
          status: isOnline ? NetworkStatus.online : NetworkStatus.offline,
        ),
      );
    });
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    return super.close();
  }
}
