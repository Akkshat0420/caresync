import 'dart:typed_data';

import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:dio/dio.dart';

class PathologyRemoteDataSource {
  const PathologyRemoteDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<PathologyOrder>> fetchOrders({String? status}) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.pathologyOrders,
      queryParameters: <String, dynamic>{
        if (status != null && status.isNotEmpty && status != 'ALL')
          'status': status,
      },
    );

    return ResponseNormalizer.extractList(
      payload,
      const <String>['orders', 'labOrders', 'items'],
    ).map(_parseOrder).whereType<PathologyOrder>().toList();
  }

  Future<PathologyOrder?> updateOrderStatus({
    required String orderId,
    required UpdatePathologyOrderInput input,
  }) async {
    final payload = await _apiClient.patch<dynamic>(
      ApiEndpoints.pathologyOrderStatus(orderId),
      data: input.toJson(),
    );
    return _extractSingleOrder(payload);
  }

  Future<PathologyOrder?> uploadReportPdf({
    required String orderId,
    required String filename,
    required Uint8List bytes,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    final formData = FormData.fromMap(<String, dynamic>{
      'report': MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: DioMediaType('application', 'pdf'),
      ),
    });

    final payload = await _apiClient.postMultipart<dynamic>(
      ApiEndpoints.pathologyOrderReport(orderId),
      formData: formData,
      onSendProgress: onSendProgress,
    );
    return _extractSingleOrder(payload);
  }

  static PathologyOrder? _extractSingleOrder(Object? payload) {
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final map = ResponseNormalizer.asMap(unwrapped);
    if (map == null) return null;
    final candidate = ResponseNormalizer.asMap(map['order']) ?? map;
    return _parseOrder(candidate);
  }

  static PathologyOrder? _parseOrder(Object? raw) {
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final id = ResponseNormalizer.readString(
      map,
      const <String>['id', '_id', 'orderId'],
    );
    if (id == null) return null;

    final apptMap = ResponseNormalizer.asMap(map['appointment']);
    final docMap = ResponseNormalizer.asMap(map['doctor']);

    final rawTests = map['tests'] ?? map['labTests'];
    final tests = rawTests is List
        ? rawTests
            .map(_parseTestItem)
            .whereType<PathologyTestItem>()
            .toList()
        : const <PathologyTestItem>[];

    final reportUrl = ResponseNormalizer.readString(
      map,
      const <String>['reportUrl', 'reportPath'],
    );
    final reportFilename = ResponseNormalizer.readString(
          map,
          const <String>['reportFilename', 'reportFile'],
        ) ??
        _extractFilename(reportUrl);

    final hasAbnormal = ResponseNormalizer.readBool(
          map,
          const <String>['hasAbnormal', 'isAbnormal'],
        ) ??
        tests.any((t) => t.isAbnormal);

    return PathologyOrder(
      id: id,
      prescriptionId: ResponseNormalizer.readString(map, const ['prescriptionId']),
      appointmentId: ResponseNormalizer.readString(map, const ['appointmentId']) ??
          (apptMap != null
              ? ResponseNormalizer.readString(apptMap, const ['id', '_id'])
              : null),
      patientName: ResponseNormalizer.readString(map, const ['patientName']) ??
          (apptMap != null
              ? ResponseNormalizer.readString(apptMap, const ['patientName'])
              : null) ??
          'Patient',
      patientPhone: ResponseNormalizer.readString(map, const ['patientPhone']) ??
          (apptMap != null
              ? ResponseNormalizer.readString(apptMap, const ['patientPhone'])
              : null),
      doctorName: ResponseNormalizer.readString(map, const ['doctorName']) ??
          (docMap != null
              ? ResponseNormalizer.readString(docMap, const ['name'])
              : null),
      overallStatus: ResponseNormalizer.readString(
            map,
            const <String>['overallStatus', 'status'],
          ) ??
          'PENDING',
      tests: tests,
      reportFilename: reportFilename,
      reportUrl: reportUrl,
      hasAbnormal: hasAbnormal,
      createdAt: ResponseNormalizer.readString(map, const ['createdAt']),
      updatedAt: ResponseNormalizer.readString(map, const ['updatedAt']),
    );
  }

  static PathologyTestItem? _parseTestItem(Object? raw) {
    if (raw is String && raw.trim().isNotEmpty) {
      return PathologyTestItem(
        testName: raw.trim(),
        status: 'PENDING',
        isAbnormal: false,
      );
    }
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final testName = ResponseNormalizer.readString(
      map,
      const <String>['testName', 'name'],
    );
    if (testName == null) return null;

    return PathologyTestItem(
      testName: testName,
      urgency: ResponseNormalizer.readString(map, const ['urgency']),
      instructions: ResponseNormalizer.readString(map, const ['instructions']),
      status: ResponseNormalizer.readString(map, const ['status']) ?? 'PENDING',
      resultValue: ResponseNormalizer.readString(
        map,
        const <String>['resultValue', 'value'],
      ),
      referenceRange:
          ResponseNormalizer.readString(map, const ['referenceRange']),
      isAbnormal: ResponseNormalizer.readBool(
            map,
            const <String>['isAbnormal', 'abnormal'],
          ) ??
          false,
    );
  }

  static String? _extractFilename(String? pathOrUrl) {
    if (pathOrUrl == null || pathOrUrl.trim().isEmpty) return null;
    final parts = pathOrUrl.trim().split('/').where((e) => e.isNotEmpty).toList();
    return parts.isEmpty ? null : parts.last;
  }
}
