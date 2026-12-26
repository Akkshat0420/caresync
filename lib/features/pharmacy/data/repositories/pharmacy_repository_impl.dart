import 'package:caresync_staff/core/errors/app_exception.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/pharmacy/data/datasources/pharmacy_remote_datasource.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';

class PharmacyRepositoryImpl implements PharmacyRepository {
  const PharmacyRepositoryImpl({
    required PharmacyRemoteDataSource remoteDataSource,
  }) : _remote = remoteDataSource;

  final PharmacyRemoteDataSource _remote;

  @override
  Future<List<MedicineInventoryItem>> fetchInventory({String? search}) =>
      _guard(() => _remote.fetchInventory(search: search));

  @override
  Future<MedicineInventoryItem?> saveInventoryItem(SaveInventoryInput input) =>
      _guard(() => _remote.saveInventoryItem(input));

  @override
  Future<List<PharmacyOrder>> fetchOrders({String? status}) =>
      _guard(() => _remote.fetchOrders(status: status));

  @override
  Future<PharmacyOrder?> dispenseOrder({
    required String orderId,
    required DispenseOrderInput input,
  }) =>
      _guard(() => _remote.dispenseOrder(orderId: orderId, input: input));

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AppException catch (err) {
      throw Failure.fromException(err);
    } catch (err) {
      throw Failure.fromException(err);
    }
  }
}
