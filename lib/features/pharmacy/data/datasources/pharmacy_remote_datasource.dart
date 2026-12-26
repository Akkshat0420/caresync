import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/api/response_normalizer.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';

class PharmacyRemoteDataSource {
  const PharmacyRemoteDataSource({required ApiClient apiClient})
      : _apiClient = apiClient;

  final ApiClient _apiClient;

  Future<List<MedicineInventoryItem>> fetchInventory({String? search}) async {
    final trimmed = search?.trim();
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.pharmacyInventory,
      queryParameters: <String, dynamic>{
        if (trimmed != null && trimmed.isNotEmpty) 'search': trimmed,
      },
    );

    return ResponseNormalizer.extractList(
      payload,
      const <String>['items', 'inventory', 'medicines'],
    ).map(_parseInventoryItem).whereType<MedicineInventoryItem>().toList();
  }

  Future<MedicineInventoryItem?> saveInventoryItem(
    SaveInventoryInput input,
  ) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.pharmacyInventory,
      data: input.toJson(),
    );
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final map = ResponseNormalizer.asMap(unwrapped);
    if (map == null) return null;
    final candidate = ResponseNormalizer.asMap(map['item']) ?? map;
    return _parseInventoryItem(candidate);
  }

  Future<List<PharmacyOrder>> fetchOrders({String? status}) async {
    final payload = await _apiClient.get<dynamic>(
      ApiEndpoints.pharmacyOrders,
      queryParameters: <String, dynamic>{
        if (status != null && status.isNotEmpty && status != 'ALL')
          'status': status,
      },
    );

    return ResponseNormalizer.extractList(
      payload,
      const <String>['orders', 'items'],
    ).map(_parseOrder).whereType<PharmacyOrder>().toList();
  }

  Future<PharmacyOrder?> dispenseOrder({
    required String orderId,
    required DispenseOrderInput input,
  }) async {
    final payload = await _apiClient.post<dynamic>(
      ApiEndpoints.dispensePharmacyOrder(orderId),
      data: input.toJson(),
    );
    final unwrapped = ResponseNormalizer.unwrapEnvelope(payload);
    final map = ResponseNormalizer.asMap(unwrapped);
    if (map == null) return null;
    final candidate = ResponseNormalizer.asMap(map['order']) ?? map;
    return _parseOrder(candidate);
  }

  static MedicineInventoryItem? _parseInventoryItem(Object? raw) {
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final id = ResponseNormalizer.readString(
      map,
      const <String>['id', '_id', 'medicineId'],
    );
    final name = ResponseNormalizer.readString(map, const ['name']);
    if (id == null || name == null) return null;

    final stock = ResponseNormalizer.readNum(
          map,
          const <String>['stockQuantity', 'quantity', 'stock'],
        )?.toInt() ??
        0;
    final reorderLevel = ResponseNormalizer.readNum(
      map,
      const <String>['reorderLevel', 'minStockLevel'],
    )?.toInt();
    final isLowStock = reorderLevel != null && stock <= reorderLevel;

    return MedicineInventoryItem(
      id: id,
      name: name,
      genericName: ResponseNormalizer.readString(map, const ['genericName']),
      batchNumber: ResponseNormalizer.readString(map, const ['batchNumber']),
      expiryDate: ResponseNormalizer.readString(map, const ['expiryDate']),
      hsnCode: ResponseNormalizer.readString(map, const ['hsnCode']),
      gstRate: ResponseNormalizer.readNum(map, const ['gstRate'])?.toDouble(),
      mrp: ResponseNormalizer.readNum(map, const ['mrp'])?.toDouble() ?? 0,
      purchasePrice:
          ResponseNormalizer.readNum(map, const ['purchasePrice'])?.toDouble() ??
              0,
      stockQuantity: stock,
      reorderLevel: reorderLevel,
      isLowStock: isLowStock,
    );
  }

  static PharmacyOrderItem? _parseOrderItem(Object? raw) {
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final name = ResponseNormalizer.readString(
      map,
      const <String>['name', 'medicineName'],
    );
    if (name == null) return null;

    return PharmacyOrderItem(
      medicineId: ResponseNormalizer.readString(map, const ['medicineId']),
      name: name,
      dosage: ResponseNormalizer.readString(map, const ['dosage']),
      frequency: ResponseNormalizer.readString(map, const ['frequency']),
      durationDays:
          ResponseNormalizer.readNum(map, const ['durationDays'])?.toInt(),
      quantity:
          ResponseNormalizer.readNum(map, const ['quantity'])?.toInt() ?? 1,
      instructions: ResponseNormalizer.readString(map, const ['instructions']),
      unitPrice: ResponseNormalizer.readNum(
        map,
        const <String>['unitPrice', 'mrp'],
      )?.toDouble(),
      gstRate: ResponseNormalizer.readNum(map, const ['gstRate'])?.toDouble(),
    );
  }

  static PharmacyOrder? _parseOrder(Object? raw) {
    final map = ResponseNormalizer.asMap(raw);
    if (map == null) return null;
    final id = ResponseNormalizer.readString(
      map,
      const <String>['id', '_id', 'orderId'],
    );
    if (id == null) return null;

    final apptMap = ResponseNormalizer.asMap(map['appointment']);
    final docMap = ResponseNormalizer.asMap(map['doctor']);
    final rawItems = map['items'] ?? map['medicines'];

    final items = rawItems is List
        ? rawItems
            .map(_parseOrderItem)
            .whereType<PharmacyOrderItem>()
            .toList()
        : const <PharmacyOrderItem>[];

    return PharmacyOrder(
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
      status: ResponseNormalizer.readString(map, const ['status']) ?? 'PENDING',
      items: items,
      totalAmount: ResponseNormalizer.readNum(
        map,
        const <String>['totalAmount', 'grandTotal', 'amount'],
      )?.toDouble(),
      gstAmount: ResponseNormalizer.readNum(
        map,
        const <String>['gstAmount', 'totalGst'],
      )?.toDouble(),
      paymentMethod:
          ResponseNormalizer.readString(map, const ['paymentMethod']),
      createdAt: ResponseNormalizer.readString(map, const ['createdAt']),
      dispensedAt: ResponseNormalizer.readString(map, const ['dispensedAt']),
    );
  }
}
