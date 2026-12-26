import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:equatable/equatable.dart';

sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => const <Object?>[];
}

final class AuthInitial extends AuthState {
  const AuthInitial();
}

final class AuthChecking extends AuthState {
  const AuthChecking();
}

final class AuthOnboardingRequired extends AuthState {
  const AuthOnboardingRequired();
}

/// User is not signed in. Carries login form submission & error state cleanly
/// so GoRouter remains on `/login` without flickering.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated({
    this.isSubmitting = false,
    this.errorMessage,
    this.noticeMessage,
  });

  final bool isSubmitting;
  final String? errorMessage;
  final String? noticeMessage;

  @override
  List<Object?> get props => <Object?>[isSubmitting, errorMessage, noticeMessage];
}

/// Verified Doctor, Lab Technician, or Pharmacist session.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({required this.user});

  final StaffUser user;

  @override
  List<Object?> get props => <Object?>[user];
}

/// Verified ADMIN or RECEPTIONIST session (web-only portals).
final class AuthRestrictedRole extends AuthState {
  const AuthRestrictedRole({required this.user});

  final StaffUser user;

  @override
  List<Object?> get props => <Object?>[user];
}
