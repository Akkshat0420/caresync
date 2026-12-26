import 'package:caresync_staff/app/router/app_routes.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';

/// Backend-verified role routing policy for CareSync Staff.
abstract final class RoleRouteGuard {
  static String homeRouteForRole(StaffRole role) {
    switch (role) {
      case StaffRole.doctor:
        return AppRoutes.doctor;
      case StaffRole.labTech:
        return AppRoutes.lab;
      case StaffRole.pharmacist:
        return AppRoutes.pharmacy;
      case StaffRole.receptionist:
        return AppRoutes.reception;
      case StaffRole.admin:
        return AppRoutes.restrictedRole;
    }
  }

  static bool isPathAllowedForRole(StaffRole role, String location) {
    if (location == AppRoutes.notifications ||
        location == AppRoutes.profile ||
        location == AppRoutes.pdfViewer) {
      return role.isMobileSupported;
    }
    switch (role) {
      case StaffRole.doctor:
        return location == AppRoutes.doctor ||
            location.startsWith('${AppRoutes.doctor}/');
      case StaffRole.labTech:
        return location == AppRoutes.lab ||
            location.startsWith('${AppRoutes.lab}/');
      case StaffRole.pharmacist:
        return location == AppRoutes.pharmacy ||
            location.startsWith('${AppRoutes.pharmacy}/');
      case StaffRole.receptionist:
        return location == AppRoutes.reception ||
            location.startsWith('${AppRoutes.reception}/');
      case StaffRole.admin:
        return location == AppRoutes.restrictedRole;
    }
  }

  /// Pure redirect resolver used by GoRouter and unit tests.
  static String? resolveRedirect({
    required AuthState authState,
    required String matchedLocation,
  }) {
    if (authState is AuthInitial || authState is AuthChecking) {
      return matchedLocation == AppRoutes.splash ? null : AppRoutes.splash;
    }

    if (authState is AuthOnboardingRequired) {
      return matchedLocation == AppRoutes.onboarding
          ? null
          : AppRoutes.onboarding;
    }

    if (authState is AuthUnauthenticated) {
      return matchedLocation == AppRoutes.login ? null : AppRoutes.login;
    }

    if (authState is AuthRestrictedRole) {
      return matchedLocation == AppRoutes.restrictedRole
          ? null
          : AppRoutes.restrictedRole;
    }

    if (authState is AuthAuthenticated) {
      final home = homeRouteForRole(authState.user.role);
      if (matchedLocation == AppRoutes.splash ||
          matchedLocation == AppRoutes.onboarding ||
          matchedLocation == AppRoutes.login ||
          matchedLocation == AppRoutes.restrictedRole) {
        return home;
      }
      if (!isPathAllowedForRole(authState.user.role, matchedLocation)) {
        return home;
      }
      return null;
    }

    return null;
  }
}
