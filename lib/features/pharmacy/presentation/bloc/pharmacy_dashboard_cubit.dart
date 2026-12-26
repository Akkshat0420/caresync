import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyDashboardCubit extends Cubit<PharmacyDashboardState> {
  PharmacyDashboardCubit({required PharmacyRepository repository})
      : _repository = repository,
        super(const PharmacyDashboardState());

  final PharmacyRepository _repository;

  Future<void> loadDashboard() async {
    emit(
      state.copyWith(
        status: PharmacyDashboardStatus.loading,
        clearError: true,
        clearActionError: true,
      ),
    );

    try {
      final results = await Future.wait(<Future<dynamic>>[
        _repository.fetchOrders(),
        _repository.fetchInventory(),
      ]);

      emit(
        state.copyWith(
          status: PharmacyDashboardStatus.loaded,
          orders: results[0] as List<PharmacyOrder>,
          inventory: results[1] as List<MedicineInventoryItem>,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: PharmacyDashboardStatus.error,
          errorMessage: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: PharmacyDashboardStatus.error,
          errorMessage: 'Unable to load pharmacy orders and inventory.',
        ),
      );
    }
  }

  Future<void> searchInventoryRemote(String query) async {
    emit(state.copyWith(inventorySearch: query, clearActionError: true));
    try {
      final items = await _repository.fetchInventory(
        search: query.trim().isEmpty ? null : query.trim(),
      );
      emit(state.copyWith(inventory: items));
    } on Failure catch (failure) {
      emit(state.copyWith(actionError: failure.message));
    } catch (_) {
      emit(state.copyWith(actionError: 'Unable to search clinic inventory.'));
    }
  }

  Future<bool> saveInventoryItem(SaveInventoryInput input) async {
    emit(state.copyWith(isSavingInventory: true, clearActionError: true));
    try {
      await _repository.saveInventoryItem(input);
      final latestInventory = await _repository.fetchInventory(
        search: state.inventorySearch.trim().isEmpty
            ? null
            : state.inventorySearch.trim(),
      );
      emit(
        state.copyWith(
          isSavingInventory: false,
          inventory: latestInventory,
        ),
      );
      return true;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isSavingInventory: false,
          actionError: failure.message,
        ),
      );
      return false;
    } catch (_) {
      emit(
        state.copyWith(
          isSavingInventory: false,
          actionError: 'Unable to save medicine stock.',
        ),
      );
      return false;
    }
  }

  void setOrderFilter(PharmacyOrderFilter filter) {
    emit(state.copyWith(orderFilter: filter));
  }

  void setOrderSearch(String query) {
    emit(state.copyWith(orderSearch: query));
  }

  void setInventorySearchLocal(String query) {
    emit(state.copyWith(inventorySearch: query));
  }

  void upsertOrder(PharmacyOrder updated) {
    final idx = state.orders.indexWhere((o) => o.id == updated.id);
    if (idx == -1) {
      emit(state.copyWith(orders: <PharmacyOrder>[updated, ...state.orders]));
      return;
    }
    final next = List<PharmacyOrder>.from(state.orders);
    next[idx] = updated;
    emit(state.copyWith(orders: next));
  }

  void reset() {
    emit(const PharmacyDashboardState());
  }
}
