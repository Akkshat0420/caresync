import 'dart:typed_data';

import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';

abstract class PathologyRepository {
  Future<List<PathologyOrder>> fetchOrders({String? status});

  Future<PathologyOrder?> updateOrderStatus({
    required String orderId,
    required UpdatePathologyOrderInput input,
  });

  Future<PathologyOrder?> uploadReportPdf({
    required String orderId,
    required String filename,
    required Uint8List bytes,
    void Function(int sent, int total)? onSendProgress,
  });
}
