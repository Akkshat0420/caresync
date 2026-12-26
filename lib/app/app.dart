import 'dart:async';

import 'package:caresync_staff/app/config/app_config.dart';
import 'package:caresync_staff/app/router/app_router.dart';
import 'package:caresync_staff/app/theme/app_theme.dart';
import 'package:caresync_staff/core/api/api_client.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_service.dart';
import 'package:caresync_staff/core/socket/realtime_sync_cubit.dart';
import 'package:caresync_staff/core/socket/socket_io_sync_service.dart';
import 'package:caresync_staff/core/socket/socket_service.dart';
import 'package:caresync_staff/core/storage/onboarding_storage.dart';
import 'package:caresync_staff/core/storage/token_storage.dart';
import 'package:caresync_staff/features/authentication/data/datasources/auth_remote_datasource.dart';
import 'package:caresync_staff/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:caresync_staff/features/doctor/data/datasources/doctor_remote_datasource.dart';
import 'package:caresync_staff/features/doctor/data/repositories/doctor_repository_impl.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/doctor_dashboard_cubit.dart';
import 'package:caresync_staff/features/lab/data/datasources/pathology_remote_datasource.dart';
import 'package:caresync_staff/features/lab/data/repositories/pathology_repository_impl.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_dashboard_cubit.dart';
import 'package:caresync_staff/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:caresync_staff/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:caresync_staff/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:caresync_staff/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:caresync_staff/features/pharmacy/data/datasources/pharmacy_remote_datasource.dart';
import 'package:caresync_staff/features/pharmacy/data/repositories/pharmacy_repository_impl.dart';
import 'package:caresync_staff/features/pharmacy/domain/repositories/pharmacy_repository.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_cubit.dart';
import 'package:caresync_staff/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:caresync_staff/features/profile/data/repositories/profile_repository_impl.dart';
import 'package:caresync_staff/features/profile/domain/repositories/profile_repository.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:caresync_staff/features/reception/data/datasources/reception_remote_datasource.dart';
import 'package:caresync_staff/features/reception/data/repositories/reception_repository_impl.dart';
import 'package:caresync_staff/features/reception/domain/repositories/reception_repository.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Root CareSync Staff application wiring dependencies, BLoCs, Socket/Polling sync, and GoRouter.
class CareSyncStaffApp extends StatefulWidget {
  const CareSyncStaffApp({
    super.key,
    this.tokenStorage,
    this.onboardingStorage,
    this.apiClient,
    this.authRepository,
    this.profileRepository,
    this.notificationsRepository,
    this.doctorRepository,
    this.pathologyRepository,
    this.pharmacyRepository,
    this.receptionRepository,
    this.connectivityService,
    this.socketService,
    this.enablePeriodicSync = true,
    this.router,
  });

  final TokenStorage? tokenStorage;
  final OnboardingStorage? onboardingStorage;
  final ApiClient? apiClient;
  final AuthRepository? authRepository;
  final ProfileRepository? profileRepository;
  final NotificationsRepository? notificationsRepository;
  final DoctorRepository? doctorRepository;
  final PathologyRepository? pathologyRepository;
  final PharmacyRepository? pharmacyRepository;
  final ReceptionRepository? receptionRepository;
  final ConnectivityService? connectivityService;
  final SocketService? socketService;
  final bool enablePeriodicSync;
  final GoRouter? router;

  @override
  State<CareSyncStaffApp> createState() => _CareSyncStaffAppState();
}

class _CareSyncStaffAppState extends State<CareSyncStaffApp>
    with WidgetsBindingObserver {
  late final TokenStorage _tokenStorage =
      widget.tokenStorage ?? SecureTokenStorage();
  late final OnboardingStorage _onboardingStorage =
      widget.onboardingStorage ?? SecureOnboardingStorage();
  late final ApiClient _apiClient =
      widget.apiClient ?? ApiClient(tokenStorage: _tokenStorage);
  late final AuthRepository _authRepository = widget.authRepository ??
      AuthRepositoryImpl(
        remoteDataSource: AuthRemoteDataSource(apiClient: _apiClient),
        tokenStorage: _tokenStorage,
      );
  late final ProfileRepository _profileRepository = widget.profileRepository ??
      ProfileRepositoryImpl(
        remoteDataSource: ProfileRemoteDataSource(apiClient: _apiClient),
      );
  late final NotificationsRepository _notificationsRepository =
      widget.notificationsRepository ??
          NotificationsRepositoryImpl(
            remoteDataSource: NotificationsRemoteDataSource(
              apiClient: _apiClient,
            ),
          );
  late final DoctorRepository _doctorRepository = widget.doctorRepository ??
      DoctorRepositoryImpl(
        remoteDataSource: DoctorRemoteDataSource(apiClient: _apiClient),
      );
  late final PathologyRepository _pathologyRepository =
      widget.pathologyRepository ??
          PathologyRepositoryImpl(
            remoteDataSource: PathologyRemoteDataSource(apiClient: _apiClient),
          );
  late final PharmacyRepository _pharmacyRepository =
      widget.pharmacyRepository ??
          PharmacyRepositoryImpl(
            remoteDataSource: PharmacyRemoteDataSource(apiClient: _apiClient),
          );
  late final ReceptionRepository _receptionRepository =
      widget.receptionRepository ??
          ReceptionRepositoryImpl(
            remoteDataSource: ReceptionRemoteDataSource(apiClient: _apiClient),
          );
  late final ConnectivityService _connectivityService =
      widget.connectivityService ?? DeviceConnectivityService();
  late final SocketService _socketService =
      widget.socketService ?? SocketIoSyncService();

  late final AuthBloc _authBloc;
  late final ClinicContextCubit _clinicContextCubit;
  late final NotificationsCubit _notificationsCubit;
  late final DoctorDashboardCubit _doctorDashboardCubit;
  late final LabDashboardCubit _labDashboardCubit;
  late final PharmacyDashboardCubit _pharmacyDashboardCubit;
  late final ReceptionDashboardCubit _receptionDashboardCubit;
  late final RealtimeSyncCubit _realtimeSyncCubit;
  late final GoRouter _router;

  StreamSubscription<AuthState>? _authSubscription;
  String? _loadedUserId;
  Set<String> _knownDoctorQueueIds = <String>{};
  Set<String> _knownAbnormalLabIds = <String>{};
  Set<String> _knownLabOrderIds = <String>{};
  Set<String> _knownPharmacyOrderIds = <String>{};
  Set<String> _knownReceptionApptIds = <String>{};
  bool _hasBaselineSync = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _authBloc = AuthBloc(
      authRepository: _authRepository,
      onboardingStorage: _onboardingStorage,
    );
    _clinicContextCubit = ClinicContextCubit(
      profileRepository: _profileRepository,
    );
    _notificationsCubit = NotificationsCubit(
      repository: _notificationsRepository,
    );
    _doctorDashboardCubit = DoctorDashboardCubit(
      repository: _doctorRepository,
    );
    _labDashboardCubit = LabDashboardCubit(
      repository: _pathologyRepository,
    );
    _pharmacyDashboardCubit = PharmacyDashboardCubit(
      repository: _pharmacyRepository,
    );
    _receptionDashboardCubit = ReceptionDashboardCubit(
      repository: _receptionRepository,
    );
    _realtimeSyncCubit = RealtimeSyncCubit(
      socketService: _socketService,
      tokenStorage: _tokenStorage,
      connectivityService: _connectivityService,
      enablePeriodicPolling: widget.enablePeriodicSync,
      onSyncRoleData: _performRoleSync,
    );

    _authSubscription = _authBloc.stream.listen(_syncSharedContext);
    _apiClient.onSessionExpired = () async {
      if (!_authBloc.isClosed) {
        _authBloc.add(const AuthSessionExpiredReceived());
      }
    };
    _authBloc.add(const AuthStarted());
    _router = widget.router ?? AppRouter.createRouter(authBloc: _authBloc);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    unawaited(_realtimeSyncCubit.handleLifecycleChange(state));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _authSubscription?.cancel();
    if (widget.router == null) {
      _router.dispose();
    }
    if (widget.socketService == null) {
      _socketService.dispose();
    }
    _realtimeSyncCubit.close();
    _clinicContextCubit.close();
    _notificationsCubit.close();
    _doctorDashboardCubit.close();
    _labDashboardCubit.close();
    _pharmacyDashboardCubit.close();
    _receptionDashboardCubit.close();
    _authBloc.close();
    super.dispose();
  }

  Future<void> _performRoleSync(StaffRole role, String userId) async {
    if (role == StaffRole.doctor) {
      await _doctorDashboardCubit.loadDashboard(doctorId: userId);
      final currentQueueIds = _doctorDashboardCubit.state.mergedRoster
          .map((p) => p.appointmentId)
          .toSet();
      final currentAbnormalIds = _doctorDashboardCubit.state.abnormalLabAlerts
          .map((o) => o.id)
          .toSet();

      if (_hasBaselineSync) {
        for (final patient in _doctorDashboardCubit.state.mergedRoster) {
          if (!_knownDoctorQueueIds.contains(patient.appointmentId)) {
            _realtimeSyncCubit.recordOperationalAlert(
              id: 'doc-q-${patient.appointmentId}',
              kind: RealtimeEventKind.queueUpdate,
              title: 'Patient Added to Queue',
              detail: '${patient.patientName} (${patient.status})',
            );
          }
        }
        for (final alert in _doctorDashboardCubit.state.abnormalLabAlerts) {
          if (!_knownAbnormalLabIds.contains(alert.id)) {
            _realtimeSyncCubit.recordOperationalAlert(
              id: 'doc-abn-${alert.id}',
              kind: RealtimeEventKind.reportReady,
              title: 'Abnormal Lab Result Alert',
              detail: '${alert.patientName} requires clinical review.',
            );
          }
        }
      }
      _knownDoctorQueueIds = currentQueueIds;
      _knownAbnormalLabIds = currentAbnormalIds;
      _hasBaselineSync = true;
    } else if (role == StaffRole.labTech) {
      await _labDashboardCubit.loadOrders();
      final currentIds =
          _labDashboardCubit.state.orders.map((o) => o.id).toSet();
      if (_hasBaselineSync) {
        for (final order in _labDashboardCubit.state.orders) {
          if (!_knownLabOrderIds.contains(order.id)) {
            _realtimeSyncCubit.recordOperationalAlert(
              id: 'lab-ord-${order.id}',
              kind: RealtimeEventKind.newOrder,
              title: 'New Diagnostic Order',
              detail:
                  '${order.patientName} (${order.tests.length} test${order.tests.length == 1 ? "" : "s"})',
            );
          }
        }
      }
      _knownLabOrderIds = currentIds;
      _hasBaselineSync = true;
    } else if (role == StaffRole.pharmacist) {
      await _pharmacyDashboardCubit.loadDashboard();
      final currentIds =
          _pharmacyDashboardCubit.state.orders.map((o) => o.id).toSet();
      if (_hasBaselineSync) {
        for (final order in _pharmacyDashboardCubit.state.orders) {
          if (!_knownPharmacyOrderIds.contains(order.id)) {
            _realtimeSyncCubit.recordOperationalAlert(
              id: 'rx-ord-${order.id}',
              kind: RealtimeEventKind.newPrescription,
              title: 'New Pharmacy Prescription',
              detail:
                  '${order.patientName} (${order.items.length} medicine${order.items.length == 1 ? "" : "s"})',
            );
          }
        }
      }
      _knownPharmacyOrderIds = currentIds;
      _hasBaselineSync = true;
    } else if (role == StaffRole.receptionist) {
      await _receptionDashboardCubit.loadDashboard();
      final currentIds =
          _receptionDashboardCubit.state.appointments.map((a) => a.id).toSet();
      if (_hasBaselineSync) {
        for (final appt in _receptionDashboardCubit.state.appointments) {
          if (!_knownReceptionApptIds.contains(appt.id)) {
            _realtimeSyncCubit.recordOperationalAlert(
              id: 'rec-apt-${appt.id}',
              kind: RealtimeEventKind.queueUpdate,
              title: 'New Appointment Scheduled',
              detail: '${appt.patientName} (${appt.slotTime ?? appt.status})',
            );
          }
        }
      }
      _knownReceptionApptIds = currentIds;
      _hasBaselineSync = true;
    }
  }

  void _syncSharedContext(AuthState state) {
    if (state is AuthAuthenticated) {
      if (_loadedUserId != state.user.id) {
        _loadedUserId = state.user.id;
        _hasBaselineSync = false;
        _clinicContextCubit.loadClinic();
        _notificationsCubit.loadLogs();
        unawaited(
          _performRoleSync(state.user.role, state.user.id).then((_) {
            if (!mounted) return;
            unawaited(
              _realtimeSyncCubit.startForUser(
                role: state.user.role,
                userId: state.user.id,
              ),
            );
          }),
        );
      }
    } else if (state is AuthUnauthenticated || state is AuthRestrictedRole) {
      _loadedUserId = null;
      _hasBaselineSync = false;
      _knownDoctorQueueIds = <String>{};
      _knownAbnormalLabIds = <String>{};
      _knownLabOrderIds = <String>{};
      _knownPharmacyOrderIds = <String>{};
      _knownReceptionApptIds = <String>{};
      unawaited(_realtimeSyncCubit.stop());
      _clinicContextCubit.reset();
      _notificationsCubit.reset();
      _doctorDashboardCubit.reset();
      _labDashboardCubit.reset();
      _pharmacyDashboardCubit.reset();
      _receptionDashboardCubit.reset();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: <RepositoryProvider<dynamic>>[
        RepositoryProvider<TokenStorage>.value(value: _tokenStorage),
        RepositoryProvider<OnboardingStorage>.value(value: _onboardingStorage),
        RepositoryProvider<ApiClient>.value(value: _apiClient),
        RepositoryProvider<AuthRepository>.value(value: _authRepository),
        RepositoryProvider<ProfileRepository>.value(value: _profileRepository),
        RepositoryProvider<NotificationsRepository>.value(
          value: _notificationsRepository,
        ),
        RepositoryProvider<DoctorRepository>.value(value: _doctorRepository),
        RepositoryProvider<PathologyRepository>.value(
          value: _pathologyRepository,
        ),
        RepositoryProvider<PharmacyRepository>.value(
          value: _pharmacyRepository,
        ),
        RepositoryProvider<ReceptionRepository>.value(
          value: _receptionRepository,
        ),
        RepositoryProvider<ConnectivityService>.value(value: _connectivityService),
        RepositoryProvider<SocketService>.value(value: _socketService),
      ],
      child: MultiBlocProvider(
        providers: <BlocProvider<dynamic>>[
          BlocProvider<AuthBloc>.value(value: _authBloc),
          BlocProvider<ClinicContextCubit>.value(value: _clinicContextCubit),
          BlocProvider<NotificationsCubit>.value(value: _notificationsCubit),
          BlocProvider<DoctorDashboardCubit>.value(
            value: _doctorDashboardCubit,
          ),
          BlocProvider<LabDashboardCubit>.value(value: _labDashboardCubit),
          BlocProvider<PharmacyDashboardCubit>.value(
            value: _pharmacyDashboardCubit,
          ),
          BlocProvider<ReceptionDashboardCubit>.value(
            value: _receptionDashboardCubit,
          ),
          BlocProvider<RealtimeSyncCubit>.value(value: _realtimeSyncCubit),
          BlocProvider<ConnectivityCubit>(
            create: (_) =>
                ConnectivityCubit(connectivityService: _connectivityService)
                  ..initialize(),
          ),
        ],
        child: MaterialApp.router(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          routerConfig: _router,
        ),
      ),
    );
  }
}
