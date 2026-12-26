import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

class InkPoint {
  const InkPoint({
    required this.offset,
    this.pressure = 0.5,
  });

  final Offset offset;
  final double pressure;
}

class InkStroke {
  const InkStroke({
    required this.points,
    required this.color,
    required this.baseWidth,
    required this.deviceKind,
  });

  final List<InkPoint> points;
  final Color color;
  final double baseWidth;
  final PointerDeviceKind deviceKind;

  InkStroke append(InkPoint point) => InkStroke(
        points: <InkPoint>[...points, point],
        color: color,
        baseWidth: baseWidth,
        deviceKind: deviceKind,
      );
}

/// Controller retaining doctor digital board strokes across consultation tabs.
class DigitalBoardController extends ChangeNotifier {
  final List<InkStroke> _strokes = <InkStroke>[];
  InkStroke? _activeStroke;

  Color selectedColor = AppColors.charcoal;
  double selectedWidth = 2.6;
  bool stylusOnlyMode = false;
  bool ruledPaper = true;

  List<InkStroke> get strokes => List<InkStroke>.unmodifiable(_strokes);
  InkStroke? get activeStroke => _activeStroke;
  bool get hasInk => _strokes.isNotEmpty || _activeStroke != null;
  int get strokeCount => _strokes.length;

  void setInkColor(Color color) {
    selectedColor = color;
    notifyListeners();
  }

  void setStrokeWidth(double width) {
    selectedWidth = width;
    notifyListeners();
  }

  void setStylusOnly(bool value) {
    stylusOnlyMode = value;
    notifyListeners();
  }

  void setRuledPaper(bool value) {
    ruledPaper = value;
    notifyListeners();
  }

  bool acceptsDevice(PointerDeviceKind kind) {
    if (!stylusOnlyMode) {
      return kind == PointerDeviceKind.touch ||
          kind == PointerDeviceKind.stylus ||
          kind == PointerDeviceKind.invertedStylus ||
          kind == PointerDeviceKind.mouse;
    }
    return kind == PointerDeviceKind.stylus ||
        kind == PointerDeviceKind.invertedStylus ||
        kind == PointerDeviceKind.mouse;
  }

  void startStroke(Offset position, double pressure, PointerDeviceKind kind) {
    if (!acceptsDevice(kind)) return;
    _activeStroke = InkStroke(
      points: <InkPoint>[InkPoint(offset: position, pressure: pressure)],
      color: selectedColor,
      baseWidth: selectedWidth,
      deviceKind: kind,
    );
    notifyListeners();
  }

  void extendStroke(Offset position, double pressure, PointerDeviceKind kind) {
    final current = _activeStroke;
    if (current == null || !acceptsDevice(kind)) return;
    final last = current.points.last.offset;
    if ((last - position).distance < 1.2) return;
    _activeStroke = current.append(
      InkPoint(offset: position, pressure: pressure),
    );
    notifyListeners();
  }

  void endStroke() {
    final current = _activeStroke;
    if (current == null) return;
    _strokes.add(current);
    _activeStroke = null;
    notifyListeners();
  }

  void undo() {
    if (_strokes.isEmpty) return;
    _strokes.removeLast();
    notifyListeners();
  }

  void clear() {
    if (_strokes.isEmpty && _activeStroke == null) return;
    _strokes.clear();
    _activeStroke = null;
    notifyListeners();
  }
}

/// Recognizer that claims the Flutter gesture arena immediately on pointer down
/// for accepted input devices so parent [TabBarView] or [ListView] containers
/// never steal horizontal or vertical drawing strokes.
class _CanvasEagerGestureRecognizer extends OneSequenceGestureRecognizer {
  _CanvasEagerGestureRecognizer({
    required this.acceptsDevice,
    super.debugOwner,
  });

  bool Function(PointerDeviceKind kind) acceptsDevice;

  @override
  bool isPointerAllowed(PointerDownEvent event) {
    return acceptsDevice(event.kind) && super.isPointerAllowed(event);
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    startTrackingPointer(event.pointer, event.transform);
    resolve(GestureDisposition.accepted);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerUpEvent || event is PointerCancelEvent) {
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  String get debugDescription => 'canvas_eager_stroke';

  @override
  void didStopTrackingLastPointer(int pointer) {}
}

/// Interactive clinic-letterhead finger & stylus prescription pad built on smooth Bezier strokes.
class DigitalWritingBoard extends StatelessWidget {
  const DigitalWritingBoard({
    super.key,
    required this.controller,
    required this.patientName,
    this.clinicName,
    this.clinicPhone,
    this.clinicAddress,
    this.clinicHours,
    this.doctorName,
    this.doctorSpecialization,
    this.patientToken,
    this.visitDate,
    this.height = 320,
    this.onAppendBoardSummary,
    this.onExportPrintablePdf,
    this.isFullScreen = false,
  });

  final DigitalBoardController controller;
  final String patientName;
  final String? clinicName;
  final String? clinicPhone;
  final String? clinicAddress;
  final String? clinicHours;
  final String? doctorName;
  final String? doctorSpecialization;
  final String? patientToken;
  final String? visitDate;
  final double height;
  final VoidCallback? onAppendBoardSummary;
  final VoidCallback? onExportPrintablePdf;
  final bool isFullScreen;

  Future<void> _openFullScreen(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: AppColors.warmIvory,
          appBar: AppBar(
            title: Text('Parcha Pad · $patientName'),
            actions: <Widget>[
              if (onExportPrintablePdf != null)
                IconButton(
                  tooltip: 'Print / PDF Parcha',
                  onPressed: onExportPrintablePdf,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Done'),
              ),
            ],
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: AppSpacing.screenPadding,
              child: DigitalWritingBoard(
                controller: controller,
                patientName: patientName,
                clinicName: clinicName,
                clinicPhone: clinicPhone,
                clinicAddress: clinicAddress,
                clinicHours: clinicHours,
                doctorName: doctorName,
                doctorSpecialization: doctorSpecialization,
                patientToken: patientToken,
                visitDate: visitDate,
                height: MediaQuery.sizeOf(ctx).height * 0.62,
                onAppendBoardSummary: onAppendBoardSummary,
                onExportPrintablePdf: onExportPrintablePdf,
                isFullScreen: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            CareSyncCard(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(
                        LucideIcons.penTool,
                        size: 16,
                        color: AppColors.deepMineral,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Digital Prescription Pad',
                          style: textTheme.titleMedium,
                        ),
                      ),
                      AppStatusBadge(
                        label: controller.stylusOnlyMode
                            ? 'Stylus Only (Palm Reject)'
                            : 'Finger + Stylus',
                        tone: controller.stylusOnlyMode
                            ? StatusBadgeTone.champagne
                            : StatusBadgeTone.forest,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      _ColorSwatch(
                        color: AppColors.charcoal,
                        label: 'Charcoal',
                        selected: controller.selectedColor == AppColors.charcoal,
                        onTap: () => controller.setInkColor(AppColors.charcoal),
                      ),
                      _ColorSwatch(
                        color: AppColors.deepMineral,
                        label: 'Mineral',
                        selected:
                            controller.selectedColor == AppColors.deepMineral,
                        onTap: () =>
                            controller.setInkColor(AppColors.deepMineral),
                      ),
                      _ColorSwatch(
                        color: AppColors.terracotta,
                        label: 'Flag',
                        selected:
                            controller.selectedColor == AppColors.terracotta,
                        onTap: () =>
                            controller.setInkColor(AppColors.terracotta),
                      ),
                      const SizedBox(width: 4),
                      _WidthChip(
                        label: 'Fine',
                        width: 1.8,
                        selected: controller.selectedWidth == 1.8,
                        onTap: () => controller.setStrokeWidth(1.8),
                      ),
                      _WidthChip(
                        label: 'Med',
                        width: 2.6,
                        selected: controller.selectedWidth == 2.6,
                        onTap: () => controller.setStrokeWidth(2.6),
                      ),
                      _WidthChip(
                        label: 'Bold',
                        width: 4.2,
                        selected: controller.selectedWidth == 4.2,
                        onTap: () => controller.setStrokeWidth(4.2),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      FilterChip(
                        label: const Text('Stylus Palm Rejection'),
                        selected: controller.stylusOnlyMode,
                        selectedColor: AppColors.sandSurface,
                        side: const BorderSide(color: AppColors.border),
                        onSelected: controller.setStylusOnly,
                      ),
                      FilterChip(
                        label: const Text('Ruled'),
                        selected: controller.ruledPaper,
                        selectedColor: AppColors.sandSurface,
                        side: const BorderSide(color: AppColors.border),
                        onSelected: controller.setRuledPaper,
                      ),
                      if (!isFullScreen)
                        IconButton(
                          tooltip: 'Fullscreen pad',
                          onPressed: () => _openFullScreen(context),
                          icon: const Icon(Icons.fullscreen_rounded, size: 22),
                        ),
                      IconButton(
                        tooltip: 'Undo stroke',
                        onPressed:
                            controller.strokeCount > 0 ? controller.undo : null,
                        icon: const Icon(Icons.undo_rounded, size: 20),
                      ),
                      IconButton(
                        tooltip: 'Clear board',
                        onPressed: controller.hasInk ? controller.clear : null,
                        icon: const Icon(Icons.delete_outline_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppRadii.md),
                      border: Border.all(
                        color: AppColors.champagne.withValues(alpha: 0.75),
                        width: 1.3,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        _ClinicPadLetterhead(
                          clinicName: clinicName ?? 'CareSync Clinic',
                          clinicPhone: clinicPhone,
                          clinicAddress: clinicAddress,
                          clinicHours: clinicHours,
                          doctorName: doctorName,
                          doctorSpecialization: doctorSpecialization,
                          patientName: patientName,
                          patientToken: patientToken,
                          visitDate: visitDate,
                          strokeCount: controller.strokeCount,
                        ),
                        SizedBox(
                          height: height,
                          width: double.infinity,
                          child: RawGestureDetector(
                            behavior: HitTestBehavior.opaque,
                            gestures: <Type, GestureRecognizerFactory>{
                              _CanvasEagerGestureRecognizer:
                                  GestureRecognizerFactoryWithHandlers<
                                      _CanvasEagerGestureRecognizer>(
                                () => _CanvasEagerGestureRecognizer(
                                  acceptsDevice: controller.acceptsDevice,
                                  debugOwner: this,
                                ),
                                (instance) {
                                  instance.acceptsDevice =
                                      controller.acceptsDevice;
                                },
                              ),
                            },
                            child: Listener(
                              key: const ValueKey<String>('digital_writing_canvas'),
                              behavior: HitTestBehavior.opaque,
                              onPointerDown: (event) => controller.startStroke(
                                event.localPosition,
                                event.pressure,
                                event.kind,
                              ),
                              onPointerMove: (event) => controller.extendStroke(
                                event.localPosition,
                                event.pressure,
                                event.kind,
                              ),
                              onPointerUp: (_) => controller.endStroke(),
                              onPointerCancel: (_) => controller.endStroke(),
                              child: CustomPaint(
                                painter: _PrescriptionBoardPainter(
                                  strokes: controller.strokes,
                                  activeStroke: controller.activeStroke,
                                  ruledPaper: controller.ruledPaper,
                                ),
                                size: Size.infinite,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: <Widget>[
                      const Icon(
                        Icons.info_outline_rounded,
                        size: 14,
                        color: AppColors.secondaryText,
                      ),
                      Text(
                        'Clinic letterhead + handwriting saves directly to Printable Parcha PDF.',
                        style: textTheme.labelSmall,
                      ),
                      if (onExportPrintablePdf != null)
                        OutlinedButton.icon(
                          onPressed: onExportPrintablePdf,
                          icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                          label: const Text('Save / Print Parcha'),
                        ),
                      if (onAppendBoardSummary != null)
                        TextButton(
                          onPressed:
                              controller.hasInk ? onAppendBoardSummary : null,
                          child: const Text('Tag Board Note'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadii.pill),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.sandSurface : AppColors.warmIvory,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          border: Border.all(
            color: selected ? AppColors.deepMineral : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.charcoal,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WidthChip extends StatelessWidget {
  const _WidthChip({
    required this.label,
    required this.width,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      visualDensity: VisualDensity.compact,
      selectedColor: AppColors.deepMineral,
      backgroundColor: AppColors.white,
      side: const BorderSide(color: AppColors.border),
      labelStyle: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: selected ? AppColors.white : AppColors.charcoal,
          ),
      onSelected: (_) => onTap(),
    );
  }
}

/// Read-only visual preview of saved digital pad strokes for the Parcha review sheet.
class DigitalInkPreview extends StatelessWidget {
  const DigitalInkPreview({
    super.key,
    required this.strokes,
    this.height = 180,
    this.sourceWidth = 340,
    this.sourceHeight = 380,
  });

  final List<InkStroke> strokes;
  final double height;
  final double sourceWidth;
  final double sourceHeight;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(
        painter: _PrescriptionBoardPainter(
          strokes: strokes,
          activeStroke: null,
          ruledPaper: true,
          fitSourceSize: Size(sourceWidth, sourceHeight),
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _ClinicPadLetterhead extends StatelessWidget {
  const _ClinicPadLetterhead({
    required this.clinicName,
    required this.patientName,
    required this.strokeCount,
    this.clinicPhone,
    this.clinicAddress,
    this.clinicHours,
    this.doctorName,
    this.doctorSpecialization,
    this.patientToken,
    this.visitDate,
  });

  final String clinicName;
  final String? clinicPhone;
  final String? clinicAddress;
  final String? clinicHours;
  final String? doctorName;
  final String? doctorSpecialization;
  final String patientName;
  final String? patientToken;
  final String? visitDate;
  final int strokeCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subParts = <String>[
      if (clinicAddress != null && clinicAddress!.trim().isNotEmpty)
        clinicAddress!.trim(),
      if (clinicPhone != null && clinicPhone!.trim().isNotEmpty)
        clinicPhone!.trim(),
    ];
    final docLine = <String>[
      if (doctorName != null && doctorName!.trim().isNotEmpty)
        doctorName!.trim(),
      if (doctorSpecialization != null && doctorSpecialization!.trim().isNotEmpty)
        doctorSpecialization!.trim(),
    ].join(' · ');

    return Container(
      color: AppColors.warmIvory,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      clinicName,
                      style: textTheme.titleSmall?.copyWith(
                        color: AppColors.deepMineral,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subParts.isNotEmpty)
                      Text(
                        subParts.join(' · '),
                        style: textTheme.labelSmall,
                      ),
                    if (docLine.isNotEmpty)
                      Text(
                        docLine,
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.charcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  if (clinicHours != null && clinicHours!.isNotEmpty)
                    Text(
                      'Timings: $clinicHours',
                      style: textTheme.labelSmall?.copyWith(
                        color: AppColors.forest,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (visitDate != null && visitDate!.isNotEmpty)
                    Text(visitDate!, style: textTheme.labelSmall),
                ],
              ),
            ],
          ),
          const Divider(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Rx · $patientName${patientToken != null ? ' · #$patientToken' : ''}',
                  style: textTheme.labelSmall?.copyWith(
                    color: AppColors.deepMineral,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                strokeCount > 0
                    ? '$strokeCount stroke(s)'
                    : 'Write with finger or pen',
                style: textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PrescriptionBoardPainter extends CustomPainter {
  _PrescriptionBoardPainter({
    required this.strokes,
    required this.activeStroke,
    required this.ruledPaper,
    this.fitSourceSize,
  });

  final List<InkStroke> strokes;
  final InkStroke? activeStroke;
  final bool ruledPaper;
  final Size? fitSourceSize;

  @override
  void paint(Canvas canvas, Size size) {
    if (ruledPaper) {
      final linePaint = Paint()
        ..color = AppColors.border.withValues(alpha: 0.75)
        ..strokeWidth = 0.8;

      const headerOffset = 28.0;
      const lineSpacing = 28.0;
      for (var y = headerOffset; y < size.height; y += lineSpacing) {
        canvas.drawLine(Offset(12, y), Offset(size.width - 12, y), linePaint);
      }
    }

    if (fitSourceSize != null &&
        fitSourceSize!.width > 0 &&
        fitSourceSize!.height > 0) {
      final scaleX = size.width / fitSourceSize!.width;
      final scaleY = size.height / fitSourceSize!.height;
      final scale = scaleX < scaleY ? scaleX : scaleY;
      canvas.save();
      canvas.scale(scale, scale);
      for (final stroke in strokes) {
        _drawStroke(canvas, stroke);
      }
      if (activeStroke != null) {
        _drawStroke(canvas, activeStroke!);
      }
      canvas.restore();
      return;
    }

    for (final stroke in strokes) {
      _drawStroke(canvas, stroke);
    }
    if (activeStroke != null) {
      _drawStroke(canvas, activeStroke!);
    }
  }

  void _drawStroke(Canvas canvas, InkStroke stroke) {
    if (stroke.points.isEmpty) return;

    final isStylus = stroke.deviceKind == PointerDeviceKind.stylus ||
        stroke.deviceKind == PointerDeviceKind.invertedStylus;
    final avgPressure = isStylus && stroke.points.first.pressure > 0
        ? stroke.points.first.pressure.clamp(0.4, 1.4)
        : 1.0;

    final paint = Paint()
      ..color = stroke.color
      ..strokeWidth = stroke.baseWidth * avgPressure
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    if (stroke.points.length == 1) {
      canvas.drawCircle(
        stroke.points.first.offset,
        paint.strokeWidth / 2,
        paint..style = PaintingStyle.fill,
      );
      return;
    }

    final path = Path()
      ..moveTo(
        stroke.points.first.offset.dx,
        stroke.points.first.offset.dy,
      );

    for (var i = 1; i < stroke.points.length - 1; i++) {
      final p0 = stroke.points[i].offset;
      final p1 = stroke.points[i + 1].offset;
      final mid = Offset((p0.dx + p1.dx) / 2, (p0.dy + p1.dy) / 2);
      path.quadraticBezierTo(p0.dx, p0.dy, mid.dx, mid.dy);
    }

    final last = stroke.points.last.offset;
    path.lineTo(last.dx, last.dy);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PrescriptionBoardPainter oldDelegate) {
    return oldDelegate.strokes != strokes ||
        oldDelegate.activeStroke != activeStroke ||
        oldDelegate.ruledPaper != ruledPaper ||
        oldDelegate.fitSourceSize != fitSourceSize;
  }
}
