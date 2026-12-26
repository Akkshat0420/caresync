import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:equatable/equatable.dart';

class PharmacyOrderDetailState extends Equatable {
  const PharmacyOrderDetailState({
    required this.order,
    this.inventory = const <MedicineInventoryItem>[],
    this.isDispensing = false,
    this.dispenseSuccessMessage,
    this.actionError,
  });

  final PharmacyOrder order;
  final List<MedicineInventoryItem> inventory;
  final bool isDispensing;
  final String? dispenseSuccessMessage;
  final String? actionError;

  PharmacyOrderDetailState copyWith({
    PharmacyOrder? order,
    List<MedicineInventoryItem>? inventory,
    bool? isDispensing,
    String? dispenseSuccessMessage,
    bool clearSuccess = false,
    String? actionError,
    bool clearError = false,
  }) {
    return PharmacyOrderDetailState(
      order: order ?? this.order,
      inventory: inventory ?? this.inventory,
      isDispensing: isDispensing ?? this.isDispensing,
      dispenseSuccessMessage: clearSuccess
          ? null
          : (dispenseSuccessMessage ?? this.dispenseSuccessMessage),
      actionError: clearError ? null : (actionError ?? this.actionError),
    );
  }

  @override
  List<Object?> get props => [
        order,
        inventory,
        isDispensing,
        dispenseSuccessMessage,
        actionError,
      ];
}
