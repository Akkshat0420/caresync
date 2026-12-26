import 'package:bloc_test/bloc_test.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_cubit.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_state.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_order_detail_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockPharmacyRepository extends Mock implements PharmacyRepository {}

void main() {
  late MockPharmacyRepository repo;

  const pendingOrder = PharmacyOrder(
    id: 'ord_1',
    patientName: 'Meera Joshi',
    status: 'PENDING',
    items: <PharmacyOrderItem>[
      PharmacyOrderItem(
        medicineId: 'm1',
        name: 'Paracetamol 650mg',
        quantity: 2,
      ),
    ],
  );

  const lowStockMed = MedicineInventoryItem(
    id: 'm1',
    name: 'Paracetamol 650mg',
    mrp: 30,
    purchasePrice: 12,
    stockQuantity: 5,
    reorderLevel: 10,
    isLowStock: true,
  );

  setUpAll(() {
    registerFallbackValue(
      const SaveInventoryInput(
        name: 'Test',
        mrp: 10,
        purchasePrice: 5,
        stockQuantity: 1,
      ),
    );
    registerFallbackValue(
      const DispenseOrderInput(
        paymentMethod: 'CASH',
        items: <DispenseItemInput>[],
      ),
    );
  });

  setUp(() {
    repo = MockPharmacyRepository();
  });

  group('PharmacyDashboardCubit', () {
    blocTest<PharmacyDashboardCubit, PharmacyDashboardState>(
      'loads orders & inventory, computes low-stock count, and filters pending',
      build: () {
        when(() => repo.fetchOrders()).thenAnswer(
          (_) async => const <PharmacyOrder>[pendingOrder],
        );
        when(() => repo.fetchInventory()).thenAnswer(
          (_) async => const <MedicineInventoryItem>[lowStockMed],
        );
        return PharmacyDashboardCubit(repository: repo);
      },
      act: (cubit) async {
        await cubit.loadDashboard();
        cubit.setOrderFilter(PharmacyOrderFilter.pending);
      },
      verify: (cubit) {
        expect(cubit.state.pendingCount, 1);
        expect(cubit.state.lowStockCount, 1);
        expect(cubit.state.filteredOrders.length, 1);
      },
    );
  });

  group('PharmacyOrderDetailCubit', () {
    test('dispenses order and refreshes inventory from backend', () async {
      when(
        () => repo.dispenseOrder(
          orderId: 'ord_1',
          input: any(named: 'input'),
        ),
      ).thenAnswer(
        (_) async => const PharmacyOrder(
          id: 'ord_1',
          patientName: 'Meera Joshi',
          status: 'DISPENSED',
          paymentMethod: 'CARD',
          totalAmount: 67.2,
          items: <PharmacyOrderItem>[
            PharmacyOrderItem(
              medicineId: 'm1',
              name: 'Paracetamol 650mg',
              quantity: 2,
            ),
          ],
        ),
      );
      when(() => repo.fetchInventory()).thenAnswer(
        (_) async => const <MedicineInventoryItem>[
          MedicineInventoryItem(
            id: 'm1',
            name: 'Paracetamol 650mg',
            mrp: 30,
            purchasePrice: 12,
            stockQuantity: 3,
            reorderLevel: 10,
            isLowStock: true,
          ),
        ],
      );

      final cubit = PharmacyOrderDetailCubit(
        repository: repo,
        initialOrder: pendingOrder,
        initialInventory: const <MedicineInventoryItem>[lowStockMed],
      );

      final updated = await cubit.dispenseOrder(
        const DispenseOrderInput(
          paymentMethod: 'CARD',
          items: <DispenseItemInput>[
            DispenseItemInput(
              name: 'Paracetamol 650mg',
              medicineId: 'm1',
              quantity: 2,
            ),
          ],
        ),
      );

      expect(updated?.isDispensed, isTrue);
      expect(cubit.state.inventory.first.stockQuantity, 3);
      expect(cubit.state.dispenseSuccessMessage, contains('CARD'));

      await cubit.close();
    });
  });
}
