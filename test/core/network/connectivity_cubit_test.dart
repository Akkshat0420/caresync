import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/network/connectivity_state.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeConnectivityService implements ConnectivityService {
  FakeConnectivityService({this.initiallyOnline = true});

  final bool initiallyOnline;
  final StreamController<bool> controller = StreamController<bool>.broadcast();

  @override
  Future<bool> hasNetworkConnection() async => initiallyOnline;

  @override
  Stream<bool> get onStatusChanged => controller.stream;

  void emitStatus(bool online) => controller.add(online);

  Future<void> dispose() => controller.close();
}

void main() {
  group('ConnectivityCubit', () {
    late FakeConnectivityService service;

    setUp(() {
      service = FakeConnectivityService(initiallyOnline: true);
    });

    tearDown(() async {
      await service.dispose();
    });

    blocTest<ConnectivityCubit, ConnectivityState>(
      'emits initial online status and responds to offline/online stream changes',
      build: () => ConnectivityCubit(connectivityService: service),
      act: (cubit) async {
        await cubit.initialize();
        service.emitStatus(false);
        await Future<void>.delayed(Duration.zero);
        service.emitStatus(true);
      },
      expect: () => const <ConnectivityState>[
        ConnectivityState(status: NetworkStatus.online),
        ConnectivityState(status: NetworkStatus.offline),
        ConnectivityState(status: NetworkStatus.online),
      ],
    );
  });
}
