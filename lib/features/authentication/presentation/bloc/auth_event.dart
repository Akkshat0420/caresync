import 'package:equatable/equatable.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Dispatched on cold launch to restore session tokens or trigger onboarding.
final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

/// Dispatched when the user finishes or skips staff onboarding slides.
final class AuthOnboardingCompleted extends AuthEvent {
  const AuthOnboardingCompleted();
}

/// Dispatched on staff login form submit.
final class AuthLoginSubmitted extends AuthEvent {
  const AuthLoginSubmitted({
    required this.email,
    required this.password,
  });

  final String email;
  final String password;

  @override
  List<Object?> get props => <Object?>[email, password];
}

/// Dispatched when user confirms logout.
final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

/// Dispatched when Dio single-flight token refresh fails (`401`/`403`).
final class AuthSessionExpiredReceived extends AuthEvent {
  const AuthSessionExpiredReceived();
}
