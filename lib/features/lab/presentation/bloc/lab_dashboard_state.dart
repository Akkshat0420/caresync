import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:equatable/equatable.dart';

enum LabDashboardStatus { initial, loading, loaded, error }

enum LabOrderFilter { all, pending, collected, completed, abnormal }

class LabDashboardState extends Equatable {
  const LabDashboardState({
    this.status = LabDashboardStatus.initial,
    this.filter = LabOrderFilter.all,
    this.searchQuery = '',
    this.orders = const <PathologyOrder>[],
    this.errorMessage,
  });

  final LabDashboardStatus status;
  final LabOrderFilter filter;
  final String searchQuery;
  final List<PathologyOrder> orders;
  final String? errorMessage;

  int get pendingCount =>
      orders.where((o) => o.overallStatus.toUpperCase() == 'PENDING').length;

  int get collectedCount =>
      orders.where((o) => o.overallStatus.toUpperCase() == 'COLLECTED').length;

  int get completedCount =>
      orders.where((o) => o.overallStatus.toUpperCase() == 'COMPLETED').length;

  int get abnormalCount => orders.where((o) => o.hasAbnormal).length;

  List<PathologyOrder> get filteredOrders {
    Iterable<PathologyOrder> result = orders;

    switch (filter) {
      case LabOrderFilter.all:
        break;
      case LabOrderFilter.pending:
        result = result.where(
          (o) => o.overallStatus.toUpperCase() == 'PENDING',
        );
      case LabOrderFilter.collected:
        result = result.where(
          (o) => o.overallStatus.toUpperCase() == 'COLLECTED',
        );
      case LabOrderFilter.completed:
        result = result.where(
          (o) => o.overallStatus.toUpperCase() == 'COMPLETED',
        );
      case LabOrderFilter.abnormal:
        result = result.where((o) => o.hasAbnormal);
    }

    final q = searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((o) {
        if (o.patientName.toLowerCase().contains(q)) return true;
        if (o.id.toLowerCase().contains(q)) return true;
        if (o.doctorName?.toLowerCase().contains(q) ?? false) return true;
        return o.tests.any((t) => t.testName.toLowerCase().contains(q));
      });
    }

    return result.toList();
  }

  LabDashboardState copyWith({
    LabDashboardStatus? status,
    LabOrderFilter? filter,
    String? searchQuery,
    List<PathologyOrder>? orders,
    String? errorMessage,
    bool clearError = false,
  }) {
    return LabDashboardState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      searchQuery: searchQuery ?? this.searchQuery,
      orders: orders ?? this.orders,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, filter, searchQuery, orders, errorMessage];
}
