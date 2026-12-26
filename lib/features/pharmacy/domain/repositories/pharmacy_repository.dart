import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';

abstract class PharmacyRepository {
  Future<List<MedicineInventoryItem>> fetchInventory({String? search});

  Future<MedicineInventoryItem?> saveInventoryItem(SaveInventoryInput input);

  Future<List<PharmacyOrder>> fetchOrders({String? status});

  Future<PharmacyOrder?> dispenseOrder({
    required String orderId,
    required DispenseOrderInput input,
  });
}
