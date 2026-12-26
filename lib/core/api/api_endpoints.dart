/// Verified endpoints from Clinic Management Backend API v1.0.0 (`/api/v1`).
abstract final class ApiEndpoints {
  // Health
  static const String health = '/health';

  // Auth & Profile
  static const String login = '/auth/login';
  static const String refresh = '/auth/refresh';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String authUsers = '/auth/users';

  // Clinic context
  static const String clinic = '/clinic';

  // Appointments & Queue
  static const String appointments = '/appointments';
  static const String appointmentSlots = '/appointments/slots';
  static const String liveQueue = '/appointments/queue/live';
  static const String checkInQr = '/appointments/check-in-qr';
  static String startAppointment(String id) =>
      '/appointments/${Uri.encodeComponent(id)}/start';
  static String completeAppointment(String id) =>
      '/appointments/${Uri.encodeComponent(id)}/complete';
  static String cancelAppointment(String id) =>
      '/appointments/${Uri.encodeComponent(id)}/cancel';

  // Billing & Payments
  static const String billingPayments = '/billing/payments';
  static const String billingTransactions = '/billing/transactions';

  // Doctor Prescriptions (Digital Parcha)
  static const String prescriptionQueue = '/prescriptions/queue';
  static const String parseVoice = '/prescriptions/parse-voice';
  static const String prescriptions = '/prescriptions';

  // Pathology (Lab)
  static const String pathologyOrders = '/pathology/orders';
  static String pathologyOrderStatus(String orderId) =>
      '/pathology/orders/${Uri.encodeComponent(orderId)}/status';
  static String pathologyOrderReport(String orderId) =>
      '/pathology/orders/${Uri.encodeComponent(orderId)}/report';
  static String pathologyReportDownload(String filename) =>
      '/pathology/reports/${Uri.encodeComponent(filename)}/download';

  // Pharmacy
  static const String pharmacyInventory = '/pharmacy/inventory';
  static const String pharmacyOrders = '/pharmacy/orders';
  static String dispensePharmacyOrder(String orderId) =>
      '/pharmacy/orders/${Uri.encodeComponent(orderId)}/dispense';
  static String pharmacyBillPdf(String orderId) =>
      '/pharmacy/orders/${Uri.encodeComponent(orderId)}/bill-pdf';
  static String pharmacyParchaPdf(String orderId) =>
      '/pharmacy/orders/${Uri.encodeComponent(orderId)}/parcha-pdf';

  // Notifications
  static const String notificationLogs = '/notifications/logs';
}
