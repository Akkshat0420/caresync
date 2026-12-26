import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_dashboard_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class LabDashboardCubit extends Cubit<LabDashboardState> {
  LabDashboardCubit({required PathologyRepository repository})
      : _repository = repository,
        super(const LabDashboardState());

  final PathologyRepository _repository;

  Future<void> loadOrders() async {
    emit(
      state.copyWith(
        status: LabDashboardStatus.loading,
        clearError: true,
      ),
    );

    try {
      final orders = await _repository.fetchOrders();
      emit(
        state.copyWith(
          status: LabDashboardStatus.loaded,
          orders: orders,
          clearError: true,
        ),
      );
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          status: LabDashboardStatus.error,
          errorMessage: failure.message,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          status: LabDashboardStatus.error,
          errorMessage: 'Unable to load diagnostic lab orders.',
        ),
      );
    }
  }

  void setFilter(LabOrderFilter filter) {
    emit(state.copyWith(filter: filter));
  }

  void setSearchQuery(String query) {
    emit(state.copyWith(searchQuery: query));
  }

  void upsertOrder(PathologyOrder updated) {
    final idx = state.orders.indexWhere((o) => o.id == updated.id);
    if (idx == -1) {
      emit(state.copyWith(orders: <PathologyOrder>[updated, ...state.orders]));
      return;
    }
    final next = List<PathologyOrder>.from(state.orders);
    next[idx] = updated;
    emit(state.copyWith(orders: next));
  }

  void reset() {
    emit(const LabDashboardState());
  }
}
