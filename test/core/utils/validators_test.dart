import 'dart:convert';
import 'dart:typed_data';

import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppValidators', () {
    test('validates PDF filename, size, and %PDF- magic header', () {
      final validPdf = Uint8List.fromList(utf8.encode('%PDF-1.4\n...'));
      final fakePdf = Uint8List.fromList(utf8.encode('<html>not pdf</html>'));

      expect(
        AppValidators.validatePdfUpload(filename: 'cbc_report.pdf', bytes: validPdf),
        isNull,
      );
      expect(
        AppValidators.validatePdfUpload(filename: 'cbc_report.png', bytes: validPdf),
        isNotNull,
      );
      expect(
        AppValidators.validatePdfUpload(filename: 'fake.pdf', bytes: fakePdf),
        contains('%PDF-'),
      );
      expect(
        AppValidators.validatePdfUpload(filename: 'empty.pdf', bytes: Uint8List(0)),
        contains('empty'),
      );
    });

    test('validates staff emails and minimum 8-char password', () {
      expect(AppValidators.validateEmail('dr.mehta@clinic.in'), isNull);
      expect(AppValidators.validateEmail('invalid-email'), isNotNull);
      expect(AppValidators.validatePassword('1234567'), isNotNull);
      expect(AppValidators.validatePassword('StrongPass1!'), isNull);
    });
  });

  group('AppFormatters', () {
    test('formats INR currency, IST greeting, and masks phone', () {
      expect(AppFormatters.formatInr(1500), contains('1,500'));
      expect(AppFormatters.maskPhone('9876543210'), '••••3210');
      expect(
        AppFormatters.istGreeting(DateTime.utc(2026, 12, 15, 4, 0)),
        'Good Morning',
      );
      expect(
        AppFormatters.istGreeting(DateTime.utc(2026, 12, 15, 14, 0)),
        'Good Evening',
      );
    });
  });
}
