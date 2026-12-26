import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/presentation/widgets/digital_writing_board.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

/// Captures a Flutter [RepaintBoundary] or renders an offscreen handwritten
/// Clinic Digital Parcha into PNG and A4 `%PDF-1.4` bytes ready for preview/printing.
abstract final class ParchaPdfExporter {
  static Future<Uint8List?> captureBoundaryPng(
    GlobalKey boundaryKey, {
    double pixelRatio = 2.0,
  }) async {
    final context = boundaryKey.currentContext;
    if (context == null) return null;
    final renderObject = context.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) return null;

    final image = await renderObject.toImage(pixelRatio: pixelRatio);
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  /// Renders a complete printable Clinic Digital Parcha (Clinic header, Doctor name,
  /// Clinic timings, Patient details, handwritten strokes, and structured Rx/Lab items)
  /// directly via [ui.PictureRecorder] into a valid A4 `%PDF-1.4` byte buffer.
  static Future<Uint8List> buildPrintableParchaPdf({
    required DoctorQueuePatient patient,
    required CreatePrescriptionPayload payload,
    required List<InkStroke> strokes,
    required String clinicName,
    String? clinicPhone,
    String? clinicAddress,
    String? clinicHours,
    String? doctorName,
    String? doctorSpecialization,
    String? visitDate,
    double boardSourceWidth = 360,
    double boardSourceHeight = 320,
  }) async {
    const int widthPx = 1190;
    const int heightPx = 1684;

    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(
      recorder,
      ui.Rect.fromLTWH(0, 0, widthPx.toDouble(), heightPx.toDouble()),
    );

    canvas.drawRect(
      ui.Rect.fromLTWH(0, 0, widthPx.toDouble(), heightPx.toDouble()),
      ui.Paint()..color = AppColors.white,
    );

    // Letterhead header band
    canvas.drawRect(
      const ui.Rect.fromLTWH(0, 0, 1190, 210),
      ui.Paint()..color = AppColors.warmIvory,
    );
    canvas.drawLine(
      const ui.Offset(48, 210),
      const ui.Offset(1142, 210),
      ui.Paint()
        ..color = AppColors.deepMineral
        ..strokeWidth = 3,
    );

    _drawText(
      canvas,
      clinicName,
      offset: const ui.Offset(56, 42),
      maxWidth: 680,
      style: const TextStyle(
        color: AppColors.deepMineral,
        fontSize: 34,
        fontWeight: FontWeight.w700,
      ),
    );

    final clinicSub = <String>[
      if (clinicAddress != null && clinicAddress.trim().isNotEmpty)
        clinicAddress.trim(),
      if (clinicPhone != null && clinicPhone.trim().isNotEmpty)
        'Ph: ${clinicPhone.trim()}',
    ].join(' · ');
    if (clinicSub.isNotEmpty) {
      _drawText(
        canvas,
        clinicSub,
        offset: const ui.Offset(56, 88),
        maxWidth: 680,
        style: const TextStyle(
          color: AppColors.secondaryText,
          fontSize: 18,
          fontWeight: FontWeight.w500,
        ),
      );
    }

    final doctorLine = <String>[
      if (doctorName != null && doctorName.trim().isNotEmpty)
        doctorName.trim(),
      if (doctorSpecialization != null && doctorSpecialization.trim().isNotEmpty)
        doctorSpecialization.trim(),
    ].join(' · ');
    if (doctorLine.isNotEmpty) {
      _drawText(
        canvas,
        doctorLine,
        offset: const ui.Offset(56, 134),
        maxWidth: 680,
        style: const TextStyle(
          color: AppColors.charcoal,
          fontSize: 22,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    final timingText = clinicHours != null && clinicHours.trim().isNotEmpty
        ? 'Timings: ${clinicHours.trim()}'
        : 'OPD Digital Parcha';
    _drawText(
      canvas,
      timingText,
      offset: const ui.Offset(760, 48),
      maxWidth: 374,
      textAlign: TextAlign.right,
      style: const TextStyle(
        color: AppColors.forest,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
    );
    _drawText(
      canvas,
      'Date: ${visitDate ?? patient.appointmentDate ?? ''}',
      offset: const ui.Offset(760, 84),
      maxWidth: 374,
      textAlign: TextAlign.right,
      style: const TextStyle(
        color: AppColors.secondaryText,
        fontSize: 18,
        fontWeight: FontWeight.w500,
      ),
    );
    if (patient.tokenNumber != null) {
      _drawText(
        canvas,
        'Token #${patient.tokenNumber}',
        offset: const ui.Offset(760, 124),
        maxWidth: 374,
        textAlign: TextAlign.right,
        style: const TextStyle(
          color: AppColors.terracotta,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    // Patient information strip
    final patientDemographics = <String>[
      'Patient: ${patient.patientName}',
      if (patient.patientAge != null) '${patient.patientAge}y',
      if (patient.patientGender != null && patient.patientGender!.isNotEmpty)
        patient.patientGender!,
    ].join(' · ');
    _drawText(
      canvas,
      patientDemographics,
      offset: const ui.Offset(56, 232),
      maxWidth: 1078,
      style: const TextStyle(
        color: AppColors.charcoal,
        fontSize: 24,
        fontWeight: FontWeight.w700,
      ),
    );

    double cursorY = 276;
    if (payload.vitals != null && !payload.vitals!.isEmpty) {
      final v = payload.vitals!;
      final vitalsLine = <String>[
        if (v.bp != null) 'BP: ${v.bp}',
        if (v.temperature != null) 'Temp: ${v.temperature}',
        if (v.pulse != null) 'Pulse: ${v.pulse}',
        if (v.weightKg != null) 'Wt: ${v.weightKg} kg',
      ].join('   ');
      _drawText(
        canvas,
        vitalsLine,
        offset: ui.Offset(56, cursorY),
        maxWidth: 1078,
        style: const TextStyle(
          color: AppColors.forest,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      );
      cursorY += 32;
    }

    if (payload.diagnosis != null && payload.diagnosis!.trim().isNotEmpty) {
      _drawText(
        canvas,
        'Diagnosis: ${payload.diagnosis!.trim()}',
        offset: ui.Offset(56, cursorY),
        maxWidth: 1078,
        style: const TextStyle(
          color: AppColors.charcoal,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      );
      cursorY += 34;
    }

    // Rx symbol
    _drawText(
      canvas,
      'Rx',
      offset: ui.Offset(56, cursorY),
      maxWidth: 100,
      style: const TextStyle(
        color: AppColors.deepMineral,
        fontSize: 38,
        fontWeight: FontWeight.w700,
      ),
    );
    cursorY += 50;

    // Handwritten Digital Board area
    if (strokes.isNotEmpty) {
      const double padLeft = 56;
      const double padWidth = 1078;
      const double padHeight = 620;

      canvas.drawRRect(
        ui.RRect.fromRectAndRadius(
          ui.Rect.fromLTWH(padLeft, cursorY, padWidth, padHeight),
          const ui.Radius.circular(14),
        ),
        ui.Paint()
          ..color = AppColors.border
          ..style = ui.PaintingStyle.stroke
          ..strokeWidth = 2,
      );

      final scaleX = padWidth / (boardSourceWidth <= 0 ? 360 : boardSourceWidth);
      final scaleY =
          padHeight / (boardSourceHeight <= 0 ? 320 : boardSourceHeight);
      final scale = scaleX < scaleY ? scaleX : scaleY;

      canvas.save();
      canvas.translate(padLeft, cursorY);
      canvas.scale(scale, scale);
      for (final stroke in strokes) {
        _drawInkStroke(canvas, stroke);
      }
      canvas.restore();
      cursorY += padHeight + 28;
    }

    // Structured Medicines routed to Pharmacy
    if (payload.medicines.isNotEmpty && cursorY < heightPx - 140) {
      _drawText(
        canvas,
        'Medicines (Pharmacy):',
        offset: ui.Offset(56, cursorY),
        maxWidth: 1078,
        style: const TextStyle(
          color: AppColors.deepMineral,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),
      );
      cursorY += 32;
      for (var i = 0; i < payload.medicines.length; i++) {
        if (cursorY > heightPx - 110) break;
        final m = payload.medicines[i];
        final details = <String>[
          '${i + 1}. ${m.name}',
          if (m.dosage != null && m.dosage!.isNotEmpty) m.dosage!,
          if (m.frequency != null && m.frequency!.isNotEmpty) m.frequency!,
          if (m.durationDays != null) '${m.durationDays}d',
          if (m.instructions != null && m.instructions!.isNotEmpty)
            '(${m.instructions!})',
        ].join(' · ');
        _drawText(
          canvas,
          details,
          offset: ui.Offset(64, cursorY),
          maxWidth: 1060,
          style: const TextStyle(color: AppColors.charcoal, fontSize: 19),
        );
        cursorY += 28;
      }
      cursorY += 12;
    }

    // Structured Lab Tests routed to Pathology
    if (payload.labTests.isNotEmpty && cursorY < heightPx - 100) {
      final testsText = payload.labTests
          .map((t) => '${t.testName} (${t.urgency})')
          .join(', ');
      _drawText(
        canvas,
        'Diagnostic Lab Tests (Pathology): $testsText',
        offset: ui.Offset(56, cursorY),
        maxWidth: 1078,
        style: const TextStyle(
          color: AppColors.forest,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
      );
    }

    // Footer signature & follow-up
    canvas.drawLine(
      const ui.Offset(56, 1590),
      const ui.Offset(1134, 1590),
      ui.Paint()
        ..color = AppColors.border
        ..strokeWidth = 2,
    );
    _drawText(
      canvas,
      'Follow-up after ${payload.followUpDays} day(s)',
      offset: const ui.Offset(56, 1608),
      maxWidth: 520,
      style: const TextStyle(
        color: AppColors.secondaryText,
        fontSize: 18,
        fontWeight: FontWeight.w500,
      ),
    );
    if (doctorName != null && doctorName.trim().isNotEmpty) {
      _drawText(
        canvas,
        'Signed: ${doctorName.trim()}',
        offset: const ui.Offset(600, 1608),
        maxWidth: 534,
        textAlign: TextAlign.right,
        style: const TextStyle(
          color: AppColors.deepMineral,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      );
    }

    final picture = recorder.endRecording();
    final uiImage = await picture.toImage(widthPx, heightPx);
    final rawRgba = await uiImage.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (rawRgba == null) {
      throw StateError('Unable to encode Parcha image buffer.');
    }

    return buildPdfFromRgbaImage(
      rgbaBytes: rawRgba.buffer.asUint8List(),
      width: widthPx,
      height: heightPx,
    );
  }

  /// Wraps an RGBA buffer into a single-page A4 `%PDF-1.4` document.
  static Uint8List buildPdfFromRgbaImage({
    required Uint8List rgbaBytes,
    required int width,
    required int height,
  }) {
    final pixelCount = width * height;
    final rgb = Uint8List(pixelCount * 3);
    for (var i = 0; i < pixelCount; i++) {
      final src = i * 4;
      final dst = i * 3;
      final a = rgbaBytes[src + 3];
      if (a == 255) {
        rgb[dst] = rgbaBytes[src];
        rgb[dst + 1] = rgbaBytes[src + 1];
        rgb[dst + 2] = rgbaBytes[src + 2];
      } else if (a == 0) {
        rgb[dst] = 255;
        rgb[dst + 1] = 255;
        rgb[dst + 2] = 255;
      } else {
        final inv = 255 - a;
        rgb[dst] = ((rgbaBytes[src] * a + 255 * inv) ~/ 255);
        rgb[dst + 1] = ((rgbaBytes[src + 1] * a + 255 * inv) ~/ 255);
        rgb[dst + 2] = ((rgbaBytes[src + 2] * a + 255 * inv) ~/ 255);
      }
    }

    final compressed = Uint8List.fromList(zlib.encode(rgb));
    const pageW = 595;
    const pageH = 842;
    final contentStream = ascii.encode('q\n$pageW 0 0 $pageH 0 0 cm\n/Im0 Do\nQ\n');

    final out = BytesBuilder(copy: false);
    final offsets = <int>[0];

    void writeAscii(String s) => out.add(ascii.encode(s));

    writeAscii('%PDF-1.4\n%');
    out.add(const <int>[0xE2, 0xE3, 0xCF, 0xD3, 0x0A]);

    void beginObj(int num) {
      offsets.add(out.length);
      writeAscii('$num 0 obj\n');
    }

    beginObj(1);
    writeAscii('<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');

    beginObj(2);
    writeAscii('<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n');

    beginObj(3);
    writeAscii(
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $pageW $pageH] '
      '/Resources << /XObject << /Im0 5 0 R >> >> /Contents 4 0 R >>\nendobj\n',
    );

    beginObj(4);
    writeAscii('<< /Length ${contentStream.length} >>\nstream\n');
    out.add(contentStream);
    writeAscii('\nendstream\nendobj\n');

    beginObj(5);
    writeAscii(
      '<< /Type /XObject /Subtype /Image /Width $width /Height $height '
      '/ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode '
      '/Length ${compressed.length} >>\nstream\n',
    );
    out.add(compressed);
    writeAscii('\nendstream\nendobj\n');

    final xrefOffset = out.length;
    writeAscii('xref\n0 ${offsets.length}\n');
    writeAscii('0000000000 65535 f \n');
    for (var i = 1; i < offsets.length; i++) {
      writeAscii('${offsets[i].toString().padLeft(10, '0')} 00000 n \n');
    }
    writeAscii(
      'trailer\n<< /Size ${offsets.length} /Root 1 0 R >>\n'
      'startxref\n$xrefOffset\n%%EOF\n',
    );

    return out.toBytes();
  }

  static void _drawText(
    ui.Canvas canvas,
    String text, {
    required ui.Offset offset,
    required double maxWidth,
    required TextStyle style,
    TextAlign textAlign = TextAlign.left,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textAlign: textAlign,
    )..layout(minWidth: maxWidth, maxWidth: maxWidth);
    painter.paint(canvas, offset);
  }

  static void _drawInkStroke(ui.Canvas canvas, InkStroke stroke) {
    if (stroke.points.isEmpty) return;
    final paint = ui.Paint()
      ..color = stroke.color
      ..strokeCap = ui.StrokeCap.round
      ..strokeJoin = ui.StrokeJoin.round
      ..style = ui.PaintingStyle.stroke;

    if (stroke.points.length == 1) {
      paint.style = ui.PaintingStyle.fill;
      canvas.drawCircle(stroke.points.first.offset, stroke.baseWidth / 2, paint);
      return;
    }

    final path = ui.Path()
      ..moveTo(stroke.points.first.offset.dx, stroke.points.first.offset.dy);
    for (var i = 1; i < stroke.points.length - 1; i++) {
      final p0 = stroke.points[i].offset;
      final p1 = stroke.points[i + 1].offset;
      path.quadraticBezierTo(
        p0.dx,
        p0.dy,
        (p0.dx + p1.dx) / 2,
        (p0.dy + p1.dy) / 2,
      );
    }
    path.lineTo(stroke.points.last.offset.dx, stroke.points.last.offset.dy);
    paint.strokeWidth = stroke.baseWidth;
    canvas.drawPath(path, paint);
  }
}
