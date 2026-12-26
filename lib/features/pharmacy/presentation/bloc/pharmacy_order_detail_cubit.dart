import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_order_detail_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PharmacyOrderDetailCubit extends Cubit<PharmacyOrderDetailState> {
  PharmacyOrderDetailCubit({
    required PharmacyRepository repository,
    required PharmacyOrder initialOrder,
    List<MedicineInventoryItem> initialInventory = const <MedicineInventoryItem>[],
  })  : _repository = repository,
        super(
          PharmacyOrderDetailState(
            order: initialOrder,
            inventory: initialInventory,
          ),
        );

  final PharmacyRepository _repository;

  Future<void> refreshInventory() async {
    try {
      final items = await _repository.fetchInventory();
      emit(state.copyWith(inventory: items));
    } catch (_) {
      // Keep existing stock snapshot if quick refresh fails softly.
    }
  }

  Future<PharmacyOrder?> dispenseOrder(DispenseOrderInput input) async {
    emit(
      state.copyWith(
        isDispensing: true,
        clearError: true,
        clearSuccess: true,
      ),
    );

    try {
      final updated = await _repository.dispenseOrder(
        orderId: state.order.id,
        input: input,
      );

      final nextOrder = updated ??
          PharmacyOrder(
            id: state.order.id,
            prescriptionId: state.order.prescriptionId,
            appointmentId: state.order.appointmentId,
            patientName: state.order.patientName,
            patientPhone: state.order.patientPhone,
            doctorName: state.order.doctorName,
            status: 'DISPENSED',
            items: state.order.items,
            totalAmount: state.order.totalAmount,
            gstAmount: state.order.gstAmount,
            paymentMethod: input.paymentMethod,
            createdAt: state.order.createdAt,
            dispensedAt: state.order.dispensedAt,
          );

      // Re-fetch verified inventory from server (atomic stock deduction happens on backend).
      List<MedicineInventoryItem> refreshedStock = state.inventory;
      try {
        refreshedStock = await _repository.fetchInventory();
      } catch (_) {}

      emit(
        state.copyWith(
          isDispensing: false,
          order: nextOrder,
          inventory: refreshedStock,
          dispenseSuccessMessage:
              'Medicines dispensed & GST bill recorded (${input.paymentMethod}).',
        ),
      );
      return nextOrder;
    } on Failure catch (failure) {
      emit(
        state.copyWith(
          isDispensing: false,
          actionError: failure.message,
        ),
      );
      return null;
    } catch (_) {
      emit(
        state.copyWith(
          isDispensing: false,
          actionError: 'Unable to complete pharmacy dispensing.',
        ),
      );
      return null;
    }
  }
}
