import 'package:bloc_test/bloc_test.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/errors/failure.dart';
import 'package:caresync_staff/core/storage/onboarding_storage.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/authentication/domain/repositories/auth_repository.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class FakeOnboardingStorage implements OnboardingStorage {
  FakeOnboardingStorage({this.completed = false});

  bool completed;

  @override
  Future<bool> hasCompletedOnboarding() async => completed;

  @override
  Future<void> markOnboardingCompleted() async => completed = true;
}

void main() {
  late MockAuthRepository authRepo;
  late FakeOnboardingStorage onboardingStorage;

  const doctorUser = StaffUser(
    id: 'doc_1',
    name: 'Dr. Mehta',
    email: 'mehta@clinic.in',
    role: StaffRole.doctor,
  );

  const adminUser = StaffUser(
    id: 'adm_1',
    name: 'Admin User',
    email: 'admin@clinic.in',
    role: StaffRole.admin,
  );

  setUp(() {
    authRepo = MockAuthRepository();
    onboardingStorage = FakeOnboardingStorage();
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'emits AuthOnboardingRequired on first launch when no session exists',
      build: () {
        when(() => authRepo.restoreSession()).thenAnswer((_) async => null);
        return AuthBloc(
          authRepository: authRepo,
          onboardingStorage: onboardingStorage,
        );
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const <AuthState>[
        AuthChecking(),
        AuthOnboardingRequired(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthUnauthenticated when onboarding was seen and no session exists',
      build: () {
        onboardingStorage = FakeOnboardingStorage(completed: true);
        when(() => authRepo.restoreSession()).thenAnswer((_) async => null);
        return AuthBloc(
          authRepository: authRepo,
          onboardingStorage: onboardingStorage,
        );
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const <AuthState>[
        AuthChecking(),
        AuthUnauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthAuthenticated on valid DOCTOR session restore',
      build: () {
        when(() => authRepo.restoreSession())
            .thenAnswer((_) async => doctorUser);
        return AuthBloc(
          authRepository: authRepo,
          onboardingStorage: onboardingStorage,
        );
      },
      act: (bloc) => bloc.add(const AuthStarted()),
      expect: () => const <AuthState>[
        AuthChecking(),
        AuthAuthenticated(user: doctorUser),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits AuthRestrictedRole when ADMIN signs in',
      build: () {
        when(
          () => authRepo.login(email: 'admin@clinic.in', password: 'Password1!'),
        ).thenAnswer((_) async => adminUser);
        return AuthBloc(
          authRepository: authRepo,
          onboardingStorage: onboardingStorage,
        );
      },
      act: (bloc) => bloc.add(
        const AuthLoginSubmitted(
          email: 'admin@clinic.in',
          password: 'Password1!',
        ),
      ),
      expect: () => const <AuthState>[
        AuthUnauthenticated(isSubmitting: true),
        AuthRestrictedRole(user: adminUser),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits errorMessage on AuthUnauthenticated when login fails',
      build: () {
        when(
          () => authRepo.login(email: 'bad@clinic.in', password: 'WrongPass1!'),
        ).thenThrow(
          const Failure(
            code: 'UNAUTHORIZED',
            statusCode: 401,
            message: 'Invalid email or password',
          ),
        );
        return AuthBloc(
          authRepository: authRepo,
          onboardingStorage: onboardingStorage,
        );
      },
      act: (bloc) => bloc.add(
        const AuthLoginSubmitted(
          email: 'bad@clinic.in',
          password: 'WrongPass1!',
        ),
      ),
      expect: () => const <AuthState>[
        AuthUnauthenticated(isSubmitting: true),
        AuthUnauthenticated(errorMessage: 'Invalid email or password'),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'clears session and shows expiry notice when AuthSessionExpiredReceived fires',
      build: () {
        when(() => authRepo.logout()).thenAnswer((_) async {});
        return AuthBloc(
          authRepository: authRepo,
          onboardingStorage: onboardingStorage,
        );
      },
      act: (bloc) => bloc.add(const AuthSessionExpiredReceived()),
      expect: () => const <AuthState>[
        AuthUnauthenticated(
          noticeMessage: 'Your session expired. Please sign in again.',
        ),
      ],
    );
  });
}
