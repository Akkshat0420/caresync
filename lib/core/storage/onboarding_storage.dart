import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists whether the staff onboarding walkthrough has been seen on this device.
abstract class OnboardingStorage {
  Future<bool> hasCompletedOnboarding();
  Future<void> markOnboardingCompleted();
}

class SecureOnboardingStorage implements OnboardingStorage {
  SecureOnboardingStorage({FlutterSecureStorage? storage})
      : _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                accessibility: KeychainAccessibility.first_unlock_this_device,
              ),
            );

  static const String _completedKey = 'caresync_staff_onboarding_completed';

  final FlutterSecureStorage _storage;

  @override
  Future<bool> hasCompletedOnboarding() async {
    final raw = await _storage.read(key: _completedKey);
    return raw == 'true';
  }

  @override
  Future<void> markOnboardingCompleted() async {
    await _storage.write(key: _completedKey, value: 'true');
  }
}
