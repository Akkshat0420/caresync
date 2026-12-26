import 'dart:async';

import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/storage/onboarding_storage.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_cubit.dart';
import 'package:caresync_staff/features/pharmacy/presentation/pages/pharmacy_desk_page.dart';
import 'package:caresync_staff/features/pharmacy/presentation/pages/pharmacy_order_detail_page.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:caresync_staff/features/profile/domain/repositories/profile_repository.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeConnectivity implements ConnectivityService {
  final _c = StreamController<bool>.broadcast();
  @override
  Future<bool> hasNetworkConnection() async => true;
  @override
  Stream<bool> get onStatusChanged => _c.stream;
  Future<void> dispose() => _c.close();
}

class _FakeOnboarding implements OnboardingStorage {
  @override
  Future<bool> hasCompletedOnboarding() async => true;
  @override
  Future<void> markOnboardingCompleted() async {}
}

class _FakeAuthRepo implements AuthRepository {
  @override
  Future<StaffUser> login({required String email, required String password}) =>
      throw UnimplementedError();
  @override
  Future<void> logout() async {}
  @override
  Future<StaffUser?> restoreSession() async => const StaffUser(
        id: 'pharm_1',
        name: 'Vikram Singh',
        email: 'vikram@clinic.in',
        role: StaffRole.pharmacist,
      );
}

class _FakeProfileRepo implements ProfileRepository {
  @override
  Future<ClinicProfile> fetchClinicProfile() async =>
      const ClinicProfile(name: 'Aarogya Care Clinic');
}

class _FakePharmacyRepo implements PharmacyRepository {
  DispenseOrderInput? lastDispensed;
  SaveInventoryInput? lastSavedInventory;

  @override
  Future<PharmacyOrder?> dispenseOrder({
    required String orderId,
    required DispenseOrderInput input,
  }) async {
    lastDispensed = input;
    return PharmacyOrder(
      id: orderId,
      patientName: 'Meera Joshi',
      status: 'DISPENSED',
      paymentMethod: input.paymentMethod,
      totalAmount: 67.2,
      gstAmount: 7.2,
      items: const <PharmacyOrderItem>[
        PharmacyOrderItem(
          medicineId: 'm1',
          name: 'Paracetamol 650mg',
          quantity: 2,
        ),
      ],
    );
  }

  @override
  Future<List<MedicineInventoryItem>> fetchInventory({String? search}) async =>
      const <MedicineInventoryItem>[
        MedicineInventoryItem(
          id: 'm1',
          name: 'Paracetamol 650mg',
          genericName: 'Acetaminophen',
          mrp: 30,
          purchasePrice: 12,
          stockQuantity: 6,
          reorderLevel: 10,
          isLowStock: true,
        ),
      ];

  @override
  Future<List<PharmacyOrder>> fetchOrders({String? status}) async =>
      const <PharmacyOrder>[
        PharmacyOrder(
          id: 'rx_1',
          patientName: 'Meera Joshi',
          patientPhone: '9876543210',
          doctorName: 'Dr. Mehta',
          status: 'PENDING',
          items: <PharmacyOrderItem>[
            PharmacyOrderItem(
              medicineId: 'm1',
              name: 'Paracetamol 650mg',
              dosage: '650mg',
              frequency: 'BD',
              quantity: 2,
              unitPrice: 30,
              gstRate: 12,
            ),
          ],
        ),
      ];

  @override
  Future<MedicineInventoryItem?> saveInventoryItem(
    SaveInventoryInput input,
  ) async {
    lastSavedInventory = input;
    return MedicineInventoryItem(
      id: 'm2',
      name: input.name,
      mrp: input.mrp,
      purchasePrice: input.purchasePrice,
      stockQuantity: input.stockQuantity,
      reorderLevel: input.reorderLevel,
      isLowStock: input.reorderLevel != null &&
          input.stockQuantity <= input.reorderLevel!,
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('PharmacyDeskPage switches to Inventory tab, flags LOW STOCK, and saves new stock', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final connectivity = _FakeConnectivity();
    addTearDown(connectivity.dispose);
    final repo = _FakePharmacyRepo();
    final authBloc = AuthBloc(
      authRepository: _FakeAuthRepo(),
      onboardingStorage: _FakeOnboarding(),
    )..add(const AuthStarted());
    addTearDown(authBloc.close);

    final dashCubit = PharmacyDashboardCubit(repository: repo)..loadDashboard();
    addTearDown(dashCubit.close);

    await tester.pumpWidget(
      MultiRepositoryProvider(
        providers: <RepositoryProvider<dynamic>>[
          RepositoryProvider<PharmacyRepository>.value(value: repo),
        ],
        child: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<AuthBloc>.value(value: authBloc),
            BlocProvider<ConnectivityCubit>(
              create: (_) =>
                  ConnectivityCubit(connectivityService: connectivity)
                    ..initialize(),
            ),
            BlocProvider<ClinicContextCubit>(
              create: (_) =>
                  ClinicContextCubit(profileRepository: _FakeProfileRepo())
                    ..loadClinic(),
            ),
            BlocProvider<PharmacyDashboardCubit>.value(value: dashCubit),
          ],
          child: const MaterialApp(home: PharmacyDeskPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Meera Joshi'), findsOneWidget);
    expect(find.text('Inventory (1)'), findsOneWidget);

    await tester.tap(find.text('Inventory (1)'));
    await tester.pumpAndSettle();

    expect(find.text('LOW STOCK (Min 10)'), findsOneWidget);
    await tester.tap(find.text('+ Add Stock'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Azithromycin 500mg');
    await tester.enterText(fields.at(2), '95');
    await tester.enterText(fields.at(3), '45');
    await tester.enterText(fields.at(4), '60');

    await tester.ensureVisible(find.text('Save Medicine Inventory'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save Medicine Inventory'));
    await tester.pumpAndSettle();

    expect(repo.lastSavedInventory?.name, 'Azithromycin 500mg');
    expect(repo.lastSavedInventory?.stockQuantity, 60);
  });

  testWidgets('PharmacyOrderDetailPage requires confirmation before atomic UPI dispense', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final connectivity = _FakeConnectivity();
    addTearDown(connectivity.dispose);
    final repo = _FakePharmacyRepo();

    const order = PharmacyOrder(
      id: 'rx_1',
      patientName: 'Meera Joshi',
      patientPhone: '9876543210',
      doctorName: 'Dr. Mehta',
      status: 'PENDING',
      items: <PharmacyOrderItem>[
        PharmacyOrderItem(
          medicineId: 'm1',
          name: 'Paracetamol 650mg',
          dosage: '650mg',
          frequency: 'BD',
          quantity: 2,
          unitPrice: 30,
          gstRate: 12,
        ),
      ],
    );

    await tester.pumpWidget(
      RepositoryProvider<PharmacyRepository>.value(
        value: repo,
        child: BlocProvider<ConnectivityCubit>(
          create: (_) =>
              ConnectivityCubit(connectivityService: connectivity)
                ..initialize(),
          child: const MaterialApp(
            home: PharmacyOrderDetailPage(order: order),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stock: 6'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Confirm & Dispense Medicines'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'UPI'));
    await tester.pump();

    await tester.tap(find.text('Confirm & Dispense Medicines'));
    await tester.pumpAndSettle();

    // Must require ConfirmationSheet before dispense call.
    expect(find.text('Confirm Medicine Dispensing?'), findsOneWidget);
    expect(repo.lastDispensed, isNull);

    await tester.tap(find.text('Dispense Medicines'));
    await tester.pumpAndSettle();

    expect(repo.lastDispensed?.paymentMethod, 'UPI');
    expect(repo.lastDispensed?.items.first.quantity, 2);
  });
}
