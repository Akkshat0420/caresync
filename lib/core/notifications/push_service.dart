/// Push notification adapter interface for Firebase Cloud Messaging.
///
/// Phase 0 audit noted no backend FCM device-token registration endpoint exists yet;
/// registration calls will be activated once backend confirms `/notifications/devices`.
abstract class PushService {
  Future<void> initialize();
  Future<String?> getDeviceToken();
}

class NoopPushService implements PushService {
  const NoopPushService();

  @override
  Future<void> initialize() async {}

  @override
  Future<String?> getDeviceToken() async => null;
}
