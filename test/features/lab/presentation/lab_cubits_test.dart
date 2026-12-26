import 'dart:convert';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_dashboard_cubit.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_dashboard_state.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_order_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPathologyRepository extends Mock implements PathologyRepository {}

void main() {
  late MockPathologyRepository repo;

  const pendingOrder = PathologyOrder(
    id: 'ord_1',
    patientName: 'Sunita Devi',
    overallStatus: 'PENDING',
    hasAbnormal: false,
    tests: <PathologyTestItem>[
      PathologyTestItem(testName: 'CBC', status: 'PENDING', isAbnormal: false),
    ],
  );

  const abnormalOrder = PathologyOrder(
    id: 'ord_2',
    patientName: 'Rakesh Sharma',
    overallStatus: 'COMPLETED',
    hasAbnormal: true,
    reportFilename: 'rakesh_hba1c.pdf',
    tests: <PathologyTestItem>[
      PathologyTestItem(
        testName: 'HbA1c',
        status: 'COMPLETED',
        isAbnormal: true,
        resultValue: '8.5%',
      ),
    ],
  );

  setUpAll(() {
    registerFallbackValue(
      const UpdatePathologyOrderInput(
        overallStatus: 'PENDING',
        tests: <PathologyTestItem>[],
      ),
    );
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    repo = MockPathologyRepository();
  });

  group('LabDashboardCubit', () {
    blocTest<LabDashboardCubit, LabDashboardState>(
      'loads orders, computes counts, and supports filter + search',
      build: () {
        when(() => repo.fetchOrders()).thenAnswer(
          (_) async => const <PathologyOrder>[pendingOrder, abnormalOrder],
        );
        return LabDashboardCubit(repository: repo);
      },
      act: (cubit) async {
        await cubit.loadOrders();
        cubit.setFilter(LabOrderFilter.abnormal);
        cubit.setSearchQuery('rakesh');
      },
      verify: (cubit) {
        expect(cubit.state.pendingCount, 1);
        expect(cubit.state.completedCount, 1);
        expect(cubit.state.abnormalCount, 1);
        expect(cubit.state.filteredOrders.length, 1);
        expect(cubit.state.filteredOrders.first.id, 'ord_2');
      },
    );
  });

  group('LabOrderDetailCubit', () {
    test('saves abnormal test update and uploads validated PDF report', () async {
      when(
        () => repo.updateOrderStatus(
          orderId: 'ord_1',
          input: any(named: 'input'),
        ),
      ).thenAnswer(
        (_) async => const PathologyOrder(
          id: 'ord_1',
          patientName: 'Sunita Devi',
          overallStatus: 'COLLECTED',
          hasAbnormal: true,
          tests: <PathologyTestItem>[
            PathologyTestItem(
              testName: 'CBC',
              status: 'COMPLETED',
              isAbnormal: true,
              resultValue: '8.1 g/dL',
            ),
          ],
        ),
      );

      when(
        () => repo.uploadReportPdf(
          orderId: 'ord_1',
          filename: 'cbc.pdf',
          bytes: any(named: 'bytes'),
          onSendProgress: any(named: 'onSendProgress'),
        ),
      ).thenAnswer(
        (_) async => const PathologyOrder(
          id: 'ord_1',
          patientName: 'Sunita Devi',
          overallStatus: 'COMPLETED',
          hasAbnormal: true,
          reportFilename: 'cbc.pdf',
          tests: <PathologyTestItem>[],
        ),
      );

      final cubit = LabOrderDetailCubit(
        repository: repo,
        initialOrder: pendingOrder,
      );

      await cubit.saveOrderStatus(
        const UpdatePathologyOrderInput(
          overallStatus: 'COLLECTED',
          tests: <PathologyTestItem>[
            PathologyTestItem(
              testName: 'CBC',
              status: 'COMPLETED',
              isAbnormal: true,
              resultValue: '8.1 g/dL',
            ),
          ],
        ),
      );
      expect(cubit.state.order.hasAbnormal, isTrue);
      expect(
        cubit.state.statusSavedMessage,
        contains('Doctor notified'),
      );

      await cubit.uploadReportPdf(
        filename: 'cbc.pdf',
        bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\n...')),
      );
      expect(cubit.state.order.reportFilename, 'cbc.pdf');
      expect(
        cubit.state.uploadConfirmedMessage,
        contains('PDF report uploaded and verified'),
      );

      await cubit.close();
    });
  });
}
