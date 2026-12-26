/// Typed route paths for CareSync Staff navigation.
abstract final class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String doctor = '/doctor';
  static String doctorConsult(String appointmentId) =>
      '/doctor/consult/${Uri.encodeComponent(appointmentId)}';
  static const String lab = '/lab';
  static String labOrder(String orderId) =>
      '/lab/order/${Uri.encodeComponent(orderId)}';
  static const String pharmacy = '/pharmacy';
  static String pharmacyOrder(String orderId) =>
      '/pharmacy/order/${Uri.encodeComponent(orderId)}';
  static const String reception = '/reception';
  static const String notifications = '/notifications';
  static const String profile = '/profile';
  static const String pdfViewer = '/pdf-viewer';
  static const String restrictedRole = '/restricted-role';
}
