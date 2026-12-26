import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/storage/onboarding_storage.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepository authRepository,
    required OnboardingStorage onboardingStorage,
  })  : _authRepository = authRepository,
        _onboardingStorage = onboardingStorage,
        super(const AuthInitial()) {
    on<AuthStarted>(_onStarted);
    on<AuthOnboardingCompleted>(_onOnboardingCompleted);
    on<AuthLoginSubmitted>(_onLoginSubmitted);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionExpiredReceived>(_onSessionExpired);
  }

  final AuthRepository _authRepository;
  final OnboardingStorage _onboardingStorage;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(const AuthChecking());

    try {
      final user = await _authRepository.restoreSession();
      if (user != null) {
        emit(_stateForVerifiedUser(user));
        return;
      }

      final seenOnboarding = await _onboardingStorage.hasCompletedOnboarding();
      emit(
        seenOnboarding
            ? const AuthUnauthenticated()
            : const AuthOnboardingRequired(),
      );
    } on Failure catch (failure) {
      final seenOnboarding = await _onboardingStorage.hasCompletedOnboarding();
      if (!seenOnboarding) {
        emit(const AuthOnboardingRequired());
      } else {
        emit(AuthUnauthenticated(noticeMessage: failure.message));
      }
    } catch (_) {
      emit(const AuthUnauthenticated());
    }
  }

  Future<void> _onOnboardingCompleted(
    AuthOnboardingCompleted event,
    Emitter<AuthState> emit,
  ) async {
    await _onboardingStorage.markOnboardingCompleted();
    emit(const AuthUnauthenticated());
  }

  Future<void> _onLoginSubmitted(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthUnauthenticated(isSubmitting: true));

    try {
      final user = await _authRepository.login(
        email: event.email,
        password: event.password,
      );
      await _onboardingStorage.markOnboardingCompleted();
      emit(_stateForVerifiedUser(user));
    } on Failure catch (failure) {
      emit(AuthUnauthenticated(errorMessage: failure.message));
    } catch (_) {
      emit(
        const AuthUnauthenticated(
          errorMessage: 'Unable to sign in right now. Please try again.',
        ),
      );
    }
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(
      const AuthUnauthenticated(
        noticeMessage: 'You have been signed out securely.',
      ),
    );
  }

  Future<void> _onSessionExpired(
    AuthSessionExpiredReceived event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepository.logout();
    emit(
      const AuthUnauthenticated(
        noticeMessage: 'Your session expired. Please sign in again.',
      ),
    );
  }

  AuthState _stateForVerifiedUser(StaffUser user) {
    if (user.isMobileSupported) {
      return AuthAuthenticated(user: user);
    }
    return AuthRestrictedRole(user: user);
  }
}
