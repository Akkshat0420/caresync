import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/presentation/widgets/digital_writing_board.dart';
import 'package:flutter/material.dart';

/// Formatted Digital Parcha review screen requiring explicit doctor attestation before submission.
class ParchaPreviewView extends StatefulWidget {
  const ParchaPreviewView({
    super.key,
    required this.patient,
    required this.payload,
    required this.digitalBoardStrokes,
    required this.isSubmitting,
    required this.onSubmit,
    this.clinicName,
    this.clinicPhone,
    this.clinicAddress,
    this.clinicHours,
    this.doctorName,
    this.doctorSpecialization,
    this.visitDate,
    this.boardStrokes = const <InkStroke>[],
    this.onExportPdf,
    this.isExportingPdf = false,
  });

  final DoctorQueuePatient patient;
  final CreatePrescriptionPayload payload;
  final int digitalBoardStrokes;
  final bool isSubmitting;
  final VoidCallback onSubmit;
  final String? clinicName;
  final String? clinicPhone;
  final String? clinicAddress;
  final String? clinicHours;
  final String? doctorName;
  final String? doctorSpecialization;
  final String? visitDate;
  final List<InkStroke> boardStrokes;
  final VoidCallback? onExportPdf;
  final bool isExportingPdf;

  @override
  State<ParchaPreviewView> createState() => _ParchaPreviewViewState();
}

class _ParchaPreviewViewState extends State<ParchaPreviewView> {
  bool _attested = false;

  bool get _hasClinicalContent {
    final p = widget.payload;
    return p.chiefComplaints.isNotEmpty ||
        (p.diagnosis?.trim().isNotEmpty ?? false) ||
        p.medicines.isNotEmpty ||
        p.labTests.isNotEmpty ||
        (p.notes?.trim().isNotEmpty ?? false) ||
        widget.digitalBoardStrokes > 0 ||
        widget.boardStrokes.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final p = widget.payload;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CareSyncCard(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          widget.clinicName ?? 'CareSync Clinic',
                          style: textTheme.titleLarge?.copyWith(
                            color: AppColors.deepMineral,
                          ),
                        ),
                        if (widget.clinicAddress != null ||
                            widget.clinicPhone != null)
                          Text(
                            <String>[
                              if (widget.clinicAddress != null &&
                                  widget.clinicAddress!.trim().isNotEmpty)
                                widget.clinicAddress!.trim(),
                              if (widget.clinicPhone != null &&
                                  widget.clinicPhone!.trim().isNotEmpty)
                                widget.clinicPhone!.trim(),
                            ].join(' · '),
                            style: textTheme.labelSmall,
                          ),
                        if (widget.doctorName != null)
                          Text(
                            <String>[
                              widget.doctorName!,
                              if (widget.doctorSpecialization != null &&
                                  widget.doctorSpecialization!.trim().isNotEmpty)
                                widget.doctorSpecialization!.trim(),
                            ].join(' · '),
                            style: textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        if (widget.clinicHours != null ||
                            widget.visitDate != null)
                          Text(
                            <String>[
                              if (widget.clinicHours != null &&
                                  widget.clinicHours!.isNotEmpty)
                                'Timings: ${widget.clinicHours}',
                              if (widget.visitDate != null &&
                                  widget.visitDate!.isNotEmpty)
                                widget.visitDate!,
                            ].join(' · '),
                            style: textTheme.labelSmall?.copyWith(
                              color: AppColors.forest,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const AppStatusBadge(
                    label: 'Digital Parcha Rx',
                    tone: StatusBadgeTone.champagne,
                  ),
                ],
              ),
              const Divider(height: 20),
              Text(
                'Patient: ${widget.patient.patientName}',
                style: textTheme.titleMedium,
              ),
              if (widget.patient.tokenNumber != null)
                Text(
                  'Token #${widget.patient.tokenNumber}',
                  style: textTheme.bodySmall,
                ),
              if (p.vitals != null && !p.vitals!.isEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: <Widget>[
                    if (p.vitals!.bp != null)
                      AppStatusBadge(label: 'BP ${p.vitals!.bp}'),
                    if (p.vitals!.temperature != null)
                      AppStatusBadge(label: 'Temp ${p.vitals!.temperature}'),
                    if (p.vitals!.pulse != null)
                      AppStatusBadge(label: 'Pulse ${p.vitals!.pulse}'),
                    if (p.vitals!.weightKg != null)
                      AppStatusBadge(label: '${p.vitals!.weightKg} kg'),
                  ],
                ),
              ],
              if (p.chiefComplaints.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text('Chief Complaints', style: textTheme.labelMedium),
                Text(
                  p.chiefComplaints.join(', '),
                  style: textTheme.bodyMedium,
                ),
              ],
              if (p.diagnosis != null && p.diagnosis!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                Text('Diagnosis', style: textTheme.labelMedium),
                Text(p.diagnosis!, style: textTheme.bodyMedium),
              ],
              if (p.medicines.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Rx Medicines (${p.medicines.length})',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                ...p.medicines.asMap().entries.map((entry) {
                  final idx = entry.key + 1;
                  final m = entry.value;
                  final meta = <String>[
                    if (m.dosage != null && m.dosage!.isNotEmpty) m.dosage!,
                    if (m.frequency != null && m.frequency!.isNotEmpty)
                      m.frequency!,
                    if (m.durationDays != null) '${m.durationDays}d',
                    if (m.quantity != null) 'Qty ${m.quantity}',
                  ].join(' · ');
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          '$idx. ${m.name}',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (meta.isNotEmpty)
                          Text(meta, style: textTheme.bodySmall),
                        if (m.instructions != null && m.instructions!.isNotEmpty)
                          Text(m.instructions!, style: textTheme.labelSmall),
                      ],
                    ),
                  );
                }),
              ],
              if (p.labTests.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Diagnostic Tests (${p.labTests.length})',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: p.labTests.map((t) {
                    return AppStatusBadge(
                      label: '${t.testName} (${t.urgency})',
                      tone: t.urgency == 'URGENT'
                          ? StatusBadgeTone.terracotta
                          : StatusBadgeTone.forest,
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Follow-up: ${p.followUpDays} day(s)',
                style: textTheme.bodySmall,
              ),
              if (p.notes != null && p.notes!.trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.xs),
                Text('Clinical Notes', style: textTheme.labelMedium),
                Text(p.notes!, style: textTheme.bodySmall),
              ],
              if (widget.boardStrokes.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Handwritten Rx Pad (${widget.boardStrokes.length} strokes)',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                DigitalInkPreview(strokes: widget.boardStrokes),
              ] else if (widget.digitalBoardStrokes > 0) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                AppStatusBadge(
                  label:
                      'Digital Board Ink Active (${widget.digitalBoardStrokes} strokes)',
                  tone: StatusBadgeTone.champagne,
                ),
              ],
              if (widget.onExportPdf != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                CareSyncButton(
                  label: 'Save / Print Parcha PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  variant: CareSyncButtonVariant.outline,
                  isLoading: widget.isExportingPdf,
                  onPressed: widget.isExportingPdf ? null : widget.onExportPdf,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        CareSyncCard(
          backgroundColor: AppColors.sandSurface,
          borderColor: AppColors.champagne,
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: CheckboxListTile(
            value: _attested,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.deepMineral,
            title: Text(
              'I confirm that I have reviewed all medicines, dosages, diagnostic tests, and AI-assisted entries for this patient.',
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.charcoal,
                fontWeight: FontWeight.w500,
              ),
            ),
            onChanged: widget.isSubmitting
                ? null
                : (checked) => setState(() => _attested = checked ?? false),
          ),
        ),
        if (!_hasClinicalContent) ...<Widget>[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Add a complaint, diagnosis, medicine, lab test, or clinical note before submitting.',
            style: textTheme.bodySmall?.copyWith(color: AppColors.warning),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        CareSyncButton(
          label: 'Confirm & Route Digital Parcha',
          icon: Icons.send_rounded,
          isLoading: widget.isSubmitting,
          onPressed: (_attested && _hasClinicalContent && !widget.isSubmitting)
              ? widget.onSubmit
              : null,
        ),
      ],
    );
  }
}
