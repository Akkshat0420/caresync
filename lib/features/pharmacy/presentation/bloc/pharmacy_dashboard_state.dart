import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:equatable/equatable.dart';

enum PharmacyDashboardStatus { initial, loading, loaded, error }

enum PharmacyOrderFilter { all, pending, dispensed, cancelled }

class PharmacyDashboardState extends Equatable {
  const PharmacyDashboardState({
    this.status = PharmacyDashboardStatus.initial,
    this.orderFilter = PharmacyOrderFilter.all,
    this.orderSearch = '',
    this.inventorySearch = '',
    this.orders = const <PharmacyOrder>[],
    this.inventory = const <MedicineInventoryItem>[],
    this.isSavingInventory = false,
    this.errorMessage,
    this.actionError,
  });

  final PharmacyDashboardStatus status;
  final PharmacyOrderFilter orderFilter;
  final String orderSearch;
  final String inventorySearch;
  final List<PharmacyOrder> orders;
  final List<MedicineInventoryItem> inventory;
  final bool isSavingInventory;
  final String? errorMessage;
  final String? actionError;

  int get pendingCount =>
      orders.where((o) => o.status.toUpperCase() == 'PENDING').length;

  int get dispensedCount =>
      orders.where((o) => o.status.toUpperCase() == 'DISPENSED').length;

  int get lowStockCount => inventory.where((m) => m.isLowStock).length;

  List<PharmacyOrder> get filteredOrders {
    Iterable<PharmacyOrder> result = orders;

    switch (orderFilter) {
      case PharmacyOrderFilter.all:
        break;
      case PharmacyOrderFilter.pending:
        result = result.where((o) => o.status.toUpperCase() == 'PENDING');
      case PharmacyOrderFilter.dispensed:
        result = result.where((o) => o.status.toUpperCase() == 'DISPENSED');
      case PharmacyOrderFilter.cancelled:
        result = result.where((o) => o.status.toUpperCase() == 'CANCELLED');
    }

    final q = orderSearch.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((o) {
        if (o.patientName.toLowerCase().contains(q)) return true;
        if (o.id.toLowerCase().contains(q)) return true;
        if (o.doctorName?.toLowerCase().contains(q) ?? false) return true;
        return o.items.any((i) => i.name.toLowerCase().contains(q));
      });
    }

    return result.toList();
  }

  List<MedicineInventoryItem> get filteredInventory {
    final q = inventorySearch.trim().toLowerCase();
    if (q.isEmpty) return inventory;
    return inventory.where((item) {
      if (item.name.toLowerCase().contains(q)) return true;
      if (item.genericName?.toLowerCase().contains(q) ?? false) return true;
      if (item.batchNumber?.toLowerCase().contains(q) ?? false) return true;
      return false;
    }).toList();
  }

  PharmacyDashboardState copyWith({
    PharmacyDashboardStatus? status,
    PharmacyOrderFilter? orderFilter,
    String? orderSearch,
    String? inventorySearch,
    List<PharmacyOrder>? orders,
    List<MedicineInventoryItem>? inventory,
    bool? isSavingInventory,
    String? errorMessage,
    bool clearError = false,
    String? actionError,
    bool clearActionError = false,
  }) {
    return PharmacyDashboardState(
      status: status ?? this.status,
      orderFilter: orderFilter ?? this.orderFilter,
      orderSearch: orderSearch ?? this.orderSearch,
      inventorySearch: inventorySearch ?? this.inventorySearch,
      orders: orders ?? this.orders,
      inventory: inventory ?? this.inventory,
      isSavingInventory: isSavingInventory ?? this.isSavingInventory,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      actionError:
          clearActionError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        status,
        orderFilter,
        orderSearch,
        inventorySearch,
        orders,
        inventory,
        isSavingInventory,
        errorMessage,
        actionError,
      ];
}
