import 'package:caresync_staff/app/router/app_routes.dart';
import 'package:caresync_staff/app/router/go_router_refresh_stream.dart';
import 'package:caresync_staff/app/router/role_route_guard.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/secure_pdf_viewer_page.dart';
import 'package:caresync_staff/core/widgets/staff_home_shell.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/pages/login_page.dart';
import 'package:caresync_staff/features/authentication/presentation/pages/restricted_role_page.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/presentation/pages/doctor_console_page.dart';
import 'package:caresync_staff/features/doctor/presentation/pages/doctor_consultation_page.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/presentation/pages/lab_order_detail_page.dart';
import 'package:caresync_staff/features/lab/presentation/pages/lab_portal_page.dart';
import 'package:caresync_staff/features/notifications/presentation/pages/notifications_page.dart';
import 'package:caresync_staff/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:caresync_staff/features/onboarding/presentation/pages/splash_page.dart';
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/presentation/pages/pharmacy_desk_page.dart';
import 'package:caresync_staff/features/pharmacy/presentation/pages/pharmacy_order_detail_page.dart';
import 'package:caresync_staff/features/profile/presentation/pages/profile_page.dart';
import 'package:caresync_staff/features/reception/presentation/pages/reception_desk_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Centralized GoRouter enforcing backend-verified authentication, RBAC guards,
/// and shared role-aware bottom navigation shell.
abstract final class AppRouter {
  static GoRouter createRouter({
    required AuthBloc authBloc,
    String initialLocation = AppRoutes.splash,
  }) {
    final refreshListenable = GoRouterRefreshStream(authBloc.stream);

    return GoRouter(
      initialLocation: initialLocation,
      refreshListenable: refreshListenable,
      redirect: (context, state) => RoleRouteGuard.resolveRedirect(
        authState: authBloc.state,
        matchedLocation: state.matchedLocation,
      ),
      routes: <RouteBase>[
        GoRoute(
          path: AppRoutes.splash,
          builder: (context, state) => const SplashPage(),
        ),
        GoRoute(
          path: AppRoutes.onboarding,
          builder: (context, state) => const OnboardingPage(),
        ),
        GoRoute(
          path: AppRoutes.login,
          builder: (context, state) => const LoginPage(),
        ),
        GoRoute(
          path: AppRoutes.restrictedRole,
          builder: (context, state) => const RestrictedRolePage(),
        ),
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) =>
              StaffHomeShell(navigationShell: navigationShell),
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.doctor,
                  builder: (context, state) => const DoctorConsolePage(),
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'consult/:appointmentId',
                      builder: (context, state) {
                        final extra = state.extra;
                        if (extra is! DoctorQueuePatient) {
                          return Scaffold(
                            body: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: ErrorStateView(
                                  title: 'Patient record missing',
                                  message:
                                      'Select a patient from the Doctor Queue to start consultation.',
                                  onRetry: () => context.go(AppRoutes.doctor),
                                ),
                              ),
                            ),
                          );
                        }
                        return DoctorConsultationPage(patient: extra);
                      },
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.lab,
                  builder: (context, state) => const LabPortalPage(),
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'order/:orderId',
                      builder: (context, state) {
                        final extra = state.extra;
                        if (extra is! PathologyOrder) {
                          return Scaffold(
                            body: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: ErrorStateView(
                                  title: 'Lab order missing',
                                  message:
                                      'Select a diagnostic order from the Pathology Portal.',
                                  onRetry: () => context.go(AppRoutes.lab),
                                ),
                              ),
                            ),
                          );
                        }
                        return LabOrderDetailPage(order: extra);
                      },
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.pharmacy,
                  builder: (context, state) => const PharmacyDeskPage(),
                  routes: <RouteBase>[
                    GoRoute(
                      path: 'order/:orderId',
                      builder: (context, state) {
                        final extra = state.extra;
                        if (extra is! PharmacyOrder) {
                          return Scaffold(
                            body: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: ErrorStateView(
                                  title: 'Pharmacy order missing',
                                  message:
                                      'Select a prescription order from the Pharmacy Desk.',
                                  onRetry: () => context.go(AppRoutes.pharmacy),
                                ),
                              ),
                            ),
                          );
                        }
                        return PharmacyOrderDetailPage(order: extra);
                      },
                    ),
                  ],
                ),
                GoRoute(
                  path: AppRoutes.reception,
                  builder: (context, state) => const ReceptionDeskPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.notifications,
                  builder: (context, state) => const NotificationsPage(),
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <RouteBase>[
                GoRoute(
                  path: AppRoutes.profile,
                  builder: (context, state) => const ProfilePage(),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.pdfViewer,
          builder: (context, state) {
            final args = state.extra;
            if (args is! PdfViewerArgs) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: ErrorStateView(
                      title: 'Document missing',
                      message: 'No secured PDF parameters were provided.',
                      onRetry: () => context.go(AppRoutes.splash),
                    ),
                  ),
                ),
              );
            }
            return SecurePdfViewerPage(args: args);
          },
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: ErrorStateView(
              title: 'Route not found',
              message: 'No screen matches "${state.uri}".',
              onRetry: () => context.go(AppRoutes.splash),
            ),
          ),
        ),
      ),
    );
  }
}
