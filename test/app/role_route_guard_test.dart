import 'package:caresync_staff/app/router/app_routes.dart';
import 'package:caresync_staff/app/router/role_route_guard.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  StaffUser userFor(StaffRole role) => StaffUser(
        id: 'u1',
        name: 'Test User',
        email: 'u@clinic.in',
        role: role,
      );

  group('RoleRouteGuard', () {
    test('redirects unauthenticated or onboarding states strictly', () {
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: const AuthChecking(),
          matchedLocation: AppRoutes.doctor,
        ),
        AppRoutes.splash,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: const AuthOnboardingRequired(),
          matchedLocation: AppRoutes.login,
        ),
        AppRoutes.onboarding,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: const AuthUnauthenticated(),
          matchedLocation: AppRoutes.pharmacy,
        ),
        AppRoutes.login,
      );
    });

    test('enforces strict role isolation across DOCTOR, LAB_TECH, PHARMACIST', () {
      final docState = AuthAuthenticated(user: userFor(StaffRole.doctor));
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: docState,
          matchedLocation: AppRoutes.doctor,
        ),
        isNull,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: docState,
          matchedLocation: AppRoutes.lab,
        ),
        AppRoutes.doctor,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: docState,
          matchedLocation: AppRoutes.pharmacy,
        ),
        AppRoutes.doctor,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: docState,
          matchedLocation: AppRoutes.notifications,
        ),
        isNull,
      );

      final labState = AuthAuthenticated(user: userFor(StaffRole.labTech));
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: labState,
          matchedLocation: AppRoutes.login,
        ),
        AppRoutes.lab,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: labState,
          matchedLocation: AppRoutes.pharmacy,
        ),
        AppRoutes.lab,
      );

      final pharmState = AuthAuthenticated(user: userFor(StaffRole.pharmacist));
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: pharmState,
          matchedLocation: AppRoutes.doctor,
        ),
        AppRoutes.pharmacy,
      );

      final receptionState =
          AuthAuthenticated(user: userFor(StaffRole.receptionist));
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: receptionState,
          matchedLocation: AppRoutes.login,
        ),
        AppRoutes.reception,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: receptionState,
          matchedLocation: AppRoutes.pharmacy,
        ),
        AppRoutes.reception,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: receptionState,
          matchedLocation: AppRoutes.reception,
        ),
        isNull,
      );
    });

    test('routes ADMIN exclusively to restricted notice', () {
      final adminState = AuthRestrictedRole(user: userFor(StaffRole.admin));
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: adminState,
          matchedLocation: AppRoutes.doctor,
        ),
        AppRoutes.restrictedRole,
      );
      expect(
        RoleRouteGuard.resolveRedirect(
          authState: adminState,
          matchedLocation: AppRoutes.restrictedRole,
        ),
        isNull,
      );
    });
  });
}
