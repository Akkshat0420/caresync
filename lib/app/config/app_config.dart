import 'package:flutter/foundation.dart';

/// Runtime environment configuration for CareSync Staff.
///
/// Values can be overridden at build/run time using `--dart-define`:
/// ```bash
/// flutter run --dart-define=BACKEND_API_URL=https://clinic-1-frdg.onrender.com
/// ```
class AppConfig {
  const AppConfig._();

  static const String appName = String.fromEnvironment(
    'APP_NAME',
    defaultValue: 'CareSync Staff',
  );

  static const String backendBaseUrl = String.fromEnvironment(
    'BACKEND_API_URL',
    defaultValue: 'https://clinic-1-frdg.onrender.com',
  );

  static const String apiPrefix = '/api/v1';

  static String get normalizedBaseUrl =>
      backendBaseUrl.replaceAll(RegExp(r'/+$'), '');

  static String get apiBaseUrl => '$normalizedBaseUrl$apiPrefix';

  static String get socketBaseUrl => normalizedBaseUrl;

  /// Validates that [url] is an HTTP(S) base URL with a non-empty host.
  /// When [requireHttps] is true (production release builds), `https` is required.
  static bool validateBackendUrl(
    String url, {
    bool requireHttps = false,
  }) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) return false;
    final scheme = uri.scheme.toLowerCase();
    if (requireHttps) return scheme == 'https';
    return scheme == 'https' || scheme == 'http';
  }

  static bool get isSecureTransport =>
      validateBackendUrl(normalizedBaseUrl, requireHttps: true);

  /// Fails fast in release builds if a non-HTTPS backend URL was configured.
  static void assertValidReleaseConfig() {
    if (kReleaseMode && !isSecureTransport) {
      throw StateError(
        'CareSync Staff release builds require an HTTPS BACKEND_API_URL.',
      );
    }
  }

  static const Duration connectTimeout = Duration(seconds: 20);
  static const Duration receiveTimeout = Duration(seconds: 30);
  static const int maxReportPdfBytes = 10 * 1024 * 1024; // 10 MB safe client cap
}
