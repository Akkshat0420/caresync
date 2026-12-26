import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';
import 'package:caresync_staff/features/lab/presentation/pages/lab_order_detail_page.dart';
import 'package:caresync_staff/features/lab/presentation/widgets/report_file_picker_adapter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeConnectivity implements ConnectivityService {
  final _c = StreamController<bool>.broadcast();
  @override
  Future<bool> hasNetworkConnection() async => true;
  @override
  Stream<bool> get onStatusChanged => _c.stream;
  Future<void> dispose() => _c.close();
}

class _FakePathologyRepo implements PathologyRepository {
  UpdatePathologyOrderInput? lastSaved;
  String? lastUploadedFile;

  @override
  Future<List<PathologyOrder>> fetchOrders({String? status}) async =>
      const <PathologyOrder>[];

  @override
  Future<PathologyOrder?> updateOrderStatus({
    required String orderId,
    required UpdatePathologyOrderInput input,
  }) async {
    lastSaved = input;
    return PathologyOrder(
      id: orderId,
      patientName: 'Sunita Devi',
      overallStatus: input.overallStatus,
      tests: input.tests,
      hasAbnormal: input.tests.any((t) => t.isAbnormal),
    );
  }

  @override
  Future<PathologyOrder?> uploadReportPdf({
    required String orderId,
    required String filename,
    required Uint8List bytes,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    lastUploadedFile = filename;
    onSendProgress?.call(bytes.length, bytes.length);
    return PathologyOrder(
      id: orderId,
      patientName: 'Sunita Devi',
      overallStatus: 'COMPLETED',
      tests: const <PathologyTestItem>[],
      hasAbnormal: true,
      reportFilename: filename,
    );
  }
}

class _StubFilePicker implements ReportFilePickerAdapter {
  PickedPdfReport? nextFile;

  @override
  Future<PickedPdfReport?> pickPdfFile() async => nextFile;
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
    'LabOrderDetailPage updates abnormal values with confirmation and validates PDF magic header on upload',
    (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final connectivity = _FakeConnectivity();
      addTearDown(connectivity.dispose);
      final repo = _FakePathologyRepo();
      final picker = _StubFilePicker();

      const order = PathologyOrder(
        id: 'ord_1',
        patientName: 'Sunita Devi',
        patientPhone: '9876543210',
        doctorName: 'Dr. Mehta',
        overallStatus: 'PENDING',
        hasAbnormal: false,
        tests: <PathologyTestItem>[
          PathologyTestItem(
            testName: 'Hemoglobin',
            urgency: 'URGENT',
            status: 'PENDING',
            isAbnormal: false,
          ),
        ],
      );

      await tester.pumpWidget(
        RepositoryProvider<PathologyRepository>.value(
          value: repo,
          child: BlocProvider<ConnectivityCubit>(
            create: (_) =>
                ConnectivityCubit(connectivityService: connectivity)
                  ..initialize(),
            child: MaterialApp(
              home: LabOrderDetailPage(
                order: order,
                filePickerAdapter: picker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mask toggle reveals full patient phone.
      expect(find.textContaining('••••3210'), findsOneWidget);
      await tester.tap(find.byTooltip('Reveal phone'));
      await tester.pump();
      expect(find.textContaining('9876543210'), findsOneWidget);

      // Update sample overall status to Collected, enter result & reference range, flag abnormal.
      await tester.tap(find.widgetWithText(ChoiceChip, 'Sample Collected'));
      await tester.pump();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '8.2 g/dL');
      await tester.enterText(fields.at(1), '12.0-16.0 g/dL');

      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pump();

      await tester.ensureVisible(find.text('Save Sample Status & Test Values'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Sample Status & Test Values'));
      await tester.pumpAndSettle();

      // Abnormal value triggers confirmation sheet before notifying doctor.
      expect(find.text('Send Abnormal Result Alert?'), findsOneWidget);
      await tester.tap(find.text('Confirm & Save Results'));
      await tester.pumpAndSettle();

      expect(repo.lastSaved?.overallStatus, 'COLLECTED');
      expect(repo.lastSaved?.tests.first.isAbnormal, isTrue);
      await tester.scrollUntilVisible(
        find.textContaining('Doctor notified'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('Doctor notified'), findsOneWidget);

      // Picking a non-PDF payload is blocked client-side.
      picker.nextFile = PickedPdfReport(
        filename: 'bad.pdf',
        bytes: Uint8List.fromList(utf8.encode('plain text')),
      );
      await tester.scrollUntilVisible(
        find.text('Upload Report PDF'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload Report PDF'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.textContaining('%PDF-'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('%PDF-'), findsOneWidget);
      expect(repo.lastUploadedFile, isNull);

      // Picking a valid PDF prompts confirmation and uploads cleanly.
      picker.nextFile = PickedPdfReport(
        filename: 'sunita_hb.pdf',
        bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\n...')),
      );
      await tester.scrollUntilVisible(
        find.text('Upload Report PDF'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload Report PDF'));
      await tester.pumpAndSettle();

      expect(find.text('Upload Lab Report PDF?'), findsOneWidget);
      await tester.tap(find.text('Upload Report'));
      await tester.pumpAndSettle();

      expect(repo.lastUploadedFile, 'sunita_hb.pdf');
      await tester.scrollUntilVisible(
        find.textContaining('PDF report uploaded and verified'),
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.textContaining('PDF report uploaded and verified'),
        findsOneWidget,
      );
    },
  );
}
