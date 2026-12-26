import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/app/config/app_config.dart';

/// Shared form & clinical upload validators aligned with backend constraints.
abstract final class AppValidators {
  static final RegExp _emailPattern = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
  );

  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Email address is required.';
    if (!_emailPattern.hasMatch(trimmed)) {
      return 'Enter a valid clinic email address.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Password is required.';
    if (raw.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    return null;
  }

  /// Validates PDF file name, size (>0 and <= 10 MB), and `%PDF-` magic bytes
  /// to match backend `/pathology/orders/{orderId}/report` checks.
  static String? validatePdfUpload({
    required String filename,
    required Uint8List bytes,
  }) {
    if (!filename.toLowerCase().endsWith('.pdf')) {
      return 'Only PDF files (.pdf) are permitted.';
    }
    if (bytes.isEmpty) {
      return 'Selected PDF file is empty.';
    }
    if (bytes.length > AppConfig.maxReportPdfBytes) {
      return 'PDF report exceeds the 10 MB upload limit.';
    }
    if (bytes.length < 5 || ascii.decode(bytes.sublist(0, 5), allowInvalid: true) != '%PDF-') {
      return 'Invalid PDF header: file does not match %PDF- format.';
    }
    return null;
  }
}
