import 'package:caresync_staff/app/router/app_routes.dart';
import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/caresync_scaffold.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/core/widgets/empty_state_view.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/loading_shimmer_list.dart';
import 'package:caresync_staff/core/widgets/section_header.dart';
import 'package:caresync_staff/core/widgets/secure_pdf_viewer_page.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/domain/entities/prescription_models.dart';
import 'package:caresync_staff/features/doctor/domain/repositories/doctor_repository.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/consultation_cubit.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/consultation_state.dart';
import 'package:caresync_staff/features/doctor/presentation/utils/parcha_pdf_exporter.dart';
import 'package:caresync_staff/features/doctor/presentation/widgets/digital_writing_board.dart';
import 'package:caresync_staff/features/doctor/presentation/widgets/parcha_preview_sheet.dart';
import 'package:caresync_staff/features/doctor/presentation/widgets/voice_parcha_assistant.dart';
import 'package:caresync_staff/features/profile/domain/entities/clinic_profile.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

enum ParchaInputMode { text, voice, board }

class _EditableMedicine {
  _EditableMedicine({
    String name = '',
    String dosage = '',
    String frequency = '',
    String durationDays = '5',
    String quantity = '10',
    String instructions = '',
  })  : nameController = TextEditingController(text: name),
        dosageController = TextEditingController(text: dosage),
        frequencyController = TextEditingController(text: frequency),
        durationController = TextEditingController(text: durationDays),
        quantityController = TextEditingController(text: quantity),
        instructionsController = TextEditingController(text: instructions);

  final TextEditingController nameController;
  final TextEditingController dosageController;
  final TextEditingController frequencyController;
  final TextEditingController durationController;
  final TextEditingController quantityController;
  final TextEditingController instructionsController;

  PrescriptionMedicine? toDomain() {
    final name = nameController.text.trim();
    if (name.isEmpty) return null;
    return PrescriptionMedicine(
      name: name,
      dosage: dosageController.text.trim().isEmpty
          ? null
          : dosageController.text.trim(),
      frequency: frequencyController.text.trim().isEmpty
          ? null
          : frequencyController.text.trim(),
      durationDays: int.tryParse(durationController.text.trim()),
      quantity: int.tryParse(quantityController.text.trim()),
      instructions: instructionsController.text.trim().isEmpty
          ? null
          : instructionsController.text.trim(),
    );
  }

  void dispose() {
    nameController.dispose();
    dosageController.dispose();
    frequencyController.dispose();
    durationController.dispose();
    quantityController.dispose();
    instructionsController.dispose();
  }
}

/// Full consultation workspace supporting Patient History/Labs, Text Form, Hinglish Voice AI,
/// Finger & Stylus Digital Writing Board, and Clinician-Attested Parcha Submission.
class DoctorConsultationPage extends StatelessWidget {
  const DoctorConsultationPage({
    super.key,
    required this.patient,
    this.speechAdapter,
  });

  final DoctorQueuePatient patient;
  final SpeechInputAdapter? speechAdapter;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ConsultationCubit>(
      create: (ctx) => ConsultationCubit(
        repository: ctx.read<DoctorRepository>(),
        initialPatient: patient,
      )..loadPatientContext(),
      child: _DoctorConsultationBody(speechAdapter: speechAdapter),
    );
  }
}

class _DoctorConsultationBody extends StatefulWidget {
  const _DoctorConsultationBody({this.speechAdapter});

  final SpeechInputAdapter? speechAdapter;

  @override
  State<_DoctorConsultationBody> createState() =>
      _DoctorConsultationBodyState();
}

class _DoctorConsultationBodyState extends State<_DoctorConsultationBody>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 3, vsync: this);
  final DigitalBoardController _boardController = DigitalBoardController();

  ParchaInputMode _parchaMode = ParchaInputMode.text;

  // Clinical Parcha Text Controllers
  final _bpController = TextEditingController();
  final _tempController = TextEditingController();
  final _pulseController = TextEditingController();
  final _weightController = TextEditingController();
  final _complaintsController = TextEditingController();
  final _diagnosisController = TextEditingController();
  final _followUpController = TextEditingController(text: '5');
  final _notesController = TextEditingController();
  final _voiceController = TextEditingController();
  final _medSearchController = TextEditingController();
  final _customTestController = TextEditingController();

  final List<_EditableMedicine> _medicines = <_EditableMedicine>[];
  final List<PrescriptionLabTest> _labTests = <PrescriptionLabTest>[];
  String _customTestUrgency = 'ROUTINE';
  bool _routeMedicines = false;
  bool _routeLabTests = false;
  bool _exportingPdf = false;

  static const List<PrescriptionMedicine> _dosageTemplates =
      <PrescriptionMedicine>[
    PrescriptionMedicine(
      name: 'Paracetamol 650mg',
      dosage: '650mg',
      frequency: '1-0-1 (SOS Fever)',
      durationDays: 3,
      quantity: 6,
      instructions: 'After meals',
    ),
    PrescriptionMedicine(
      name: 'Pantoprazole 40mg',
      dosage: '40mg',
      frequency: '1-0-0',
      durationDays: 5,
      quantity: 5,
      instructions: 'Before breakfast',
    ),
    PrescriptionMedicine(
      name: 'Azithromycin 500mg',
      dosage: '500mg',
      frequency: '1-0-0',
      durationDays: 3,
      quantity: 3,
      instructions: '1 hour after food',
    ),
    PrescriptionMedicine(
      name: 'Cetirizine 10mg',
      dosage: '10mg',
      frequency: '0-0-1',
      durationDays: 5,
      quantity: 5,
      instructions: 'At bedtime',
    ),
  ];

  static const List<String> _commonLabTests = <String>[
    'CBC',
    'Lipid Profile',
    'LFT',
    'KFT',
    'HbA1c',
    'Blood Sugar (F/PP)',
    'Urine Routine',
    'TSH',
  ];

  @override
  void dispose() {
    _tabController.dispose();
    _boardController.dispose();
    _bpController.dispose();
    _tempController.dispose();
    _pulseController.dispose();
    _weightController.dispose();
    _complaintsController.dispose();
    _diagnosisController.dispose();
    _followUpController.dispose();
    _notesController.dispose();
    _voiceController.dispose();
    _medSearchController.dispose();
    _customTestController.dispose();
    for (final med in _medicines) {
      med.dispose();
    }
    super.dispose();
  }

  void _addMedicineFromPreset(PrescriptionMedicine med) {
    setState(() {
      _routeMedicines = true;
      _medicines.add(
        _EditableMedicine(
          name: med.name,
          dosage: med.dosage ?? '',
          frequency: med.frequency ?? '',
          durationDays: '${med.durationDays ?? 5}',
          quantity: '${med.quantity ?? 10}',
          instructions: med.instructions ?? '',
        ),
      );
    });
  }

  void _addCustomLabTest(String testName, {String urgency = 'ROUTINE'}) {
    final trimmed = testName.trim();
    if (trimmed.isEmpty) return;
    final exists = _labTests.any(
      (t) => t.testName.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) return;
    setState(() {
      _routeLabTests = true;
      _labTests.add(PrescriptionLabTest(testName: trimmed, urgency: urgency));
    });
  }

  void _applyApprovedVoice(ParsedVoicePrescription parsed) {
    setState(() {
      if (parsed.chiefComplaints.isNotEmpty) {
        final existing = _complaintsController.text.trim();
        final joined = parsed.chiefComplaints.join(', ');
        _complaintsController.text =
            existing.isEmpty ? joined : '$existing, $joined';
      }
      if (parsed.diagnosis != null && parsed.diagnosis!.isNotEmpty) {
        _diagnosisController.text = parsed.diagnosis!;
      }
      if (parsed.vitals != null) {
        if (parsed.vitals!.bp != null) _bpController.text = parsed.vitals!.bp!;
        if (parsed.vitals!.temperature != null) {
          _tempController.text = parsed.vitals!.temperature!;
        }
        if (parsed.vitals!.pulse != null) {
          _pulseController.text = parsed.vitals!.pulse!;
        }
        if (parsed.vitals!.weightKg != null) {
          _weightController.text = '${parsed.vitals!.weightKg}';
        }
      }
      for (final med in parsed.medicines) {
        _addMedicineFromPreset(med);
      }
      for (final test in parsed.labTests) {
        _addCustomLabTest(test.testName, urgency: test.urgency);
      }
      if (parsed.notes != null && parsed.notes!.isNotEmpty) {
        final existing = _notesController.text.trim();
        _notesController.text =
            existing.isEmpty ? parsed.notes! : '$existing\n${parsed.notes}';
      }
      _parchaMode = ParchaInputMode.text;
    });

    context.read<ConsultationCubit>().clearPendingVoiceReview();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Approved voice suggestions applied to Parcha form.'),
      ),
    );
  }

  CreatePrescriptionPayload _buildPayload(String appointmentId) {
    final complaints = _complaintsController.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final vitals = PrescriptionVitals(
      bp: _bpController.text.trim().isEmpty ? null : _bpController.text.trim(),
      temperature: _tempController.text.trim().isEmpty
          ? null
          : _tempController.text.trim(),
      pulse: _pulseController.text.trim().isEmpty
          ? null
          : _pulseController.text.trim(),
      weightKg: double.tryParse(_weightController.text.trim()),
    );

    final medicines = _medicines
        .map((m) => m.toDomain())
        .whereType<PrescriptionMedicine>()
        .toList();

    final rawNotes = _notesController.text.trim();
    final notesValue = rawNotes.isNotEmpty
        ? rawNotes
        : (_boardController.hasInk
            ? 'Handwritten clinic parcha attached (${_boardController.strokeCount} strokes).'
            : null);

    return CreatePrescriptionPayload(
      appointmentId: appointmentId,
      chiefComplaints: complaints,
      diagnosis: _diagnosisController.text.trim().isEmpty
          ? null
          : _diagnosisController.text.trim(),
      vitals: vitals.isEmpty ? null : vitals,
      medicines: medicines,
      labTests: List<PrescriptionLabTest>.from(_labTests),
      voiceTranscript: _voiceController.text.trim().isEmpty
          ? null
          : _voiceController.text.trim(),
      followUpDays: int.tryParse(_followUpController.text.trim()) ?? 5,
      notes: notesValue,
    );
  }

  Future<void> _openPrintableParchaPdf(
    BuildContext context, {
    required ClinicProfile? clinic,
    required String? doctorName,
    required String? doctorSpecialization,
    required DoctorQueuePatient patient,
    required CreatePrescriptionPayload payload,
  }) async {
    if (_exportingPdf) return;
    setState(() => _exportingPdf = true);
    try {
      final pdfBytes = await ParchaPdfExporter.buildPrintableParchaPdf(
        patient: patient,
        payload: payload,
        strokes: _boardController.strokes,
        clinicName: clinic?.name ?? 'CareSync Clinic',
        clinicPhone: clinic?.phone,
        clinicAddress: clinic?.address,
        clinicHours: clinic?.formattedHours,
        doctorName: doctorName,
        doctorSpecialization: doctorSpecialization,
        visitDate: patient.appointmentDate ?? AppFormatters.todayIstIso(),
      );
      if (!context.mounted) return;
      await context.push(
        AppRoutes.pdfViewer,
        extra: PdfViewerArgs(
          title: '${patient.patientName} · Clinic Parcha',
          subtitle: clinic?.name ?? 'Printable Digital Parcha',
          endpointPath: '/pharmacy/orders/local-parcha',
          preloadedBytes: pdfBytes,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exportingPdf = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<AuthBloc>().state;
    final authUser = authState is AuthAuthenticated ? authState.user : null;
    final doctorName = authUser?.name;
    final doctorSpecialization = authUser?.specialization;
    final clinic = context.watch<ClinicContextCubit>().state.clinic;
    final clinicName = clinic?.name;

    return BlocBuilder<ConsultationCubit, ConsultationState>(
      builder: (context, state) {
        final patient = state.patient;
        final upperStatus = patient.status.toUpperCase();
        final payload = _buildPayload(patient.appointmentId);

        return CareSyncScaffold(
          title: patient.patientName,
          actions: <Widget>[
            if (upperStatus == 'BOOKED' || upperStatus == 'ARRIVED')
              TextButton(
                onPressed: state.isUpdatingVisit
                    ? null
                    : () => context.read<ConsultationCubit>().startVisit(),
                child: const Text('Start Visit'),
              )
            else if (upperStatus == 'IN_CONSULTATION')
              TextButton(
                onPressed: state.isUpdatingVisit
                    ? null
                    : () => context.read<ConsultationCubit>().completeVisit(),
                child: const Text('Complete'),
              ),
          ],
          body: Column(
            children: <Widget>[
              Container(
                color: AppColors.white,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.xs,
                  AppSpacing.md,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        if (patient.tokenNumber != null)
                          AppStatusBadge(
                            label: 'Token #${patient.tokenNumber}',
                            tone: StatusBadgeTone.champagne,
                          ),
                        AppStatusBadge(
                          label: upperStatus,
                          tone: upperStatus == 'IN_CONSULTATION'
                              ? StatusBadgeTone.forest
                              : upperStatus == 'COMPLETED'
                                  ? StatusBadgeTone.success
                                  : StatusBadgeTone.neutral,
                          showDot: true,
                        ),
                        if (patient.patientPhone != null)
                          AppStatusBadge(
                            label: AppFormatters.maskPhone(patient.patientPhone),
                          ),
                        if (state.hasAbnormalLabResults)
                          const AppStatusBadge(
                            label: 'ABNORMAL LAB',
                            tone: StatusBadgeTone.danger,
                            showDot: true,
                          ),
                      ],
                    ),
                    TabBar(
                      controller: _tabController,
                      labelColor: AppColors.deepMineral,
                      unselectedLabelColor: AppColors.secondaryText,
                      indicatorColor: AppColors.deepMineral,
                      tabs: const <Tab>[
                        Tab(text: 'History & Labs'),
                        Tab(text: 'Digital Parcha'),
                        Tab(text: 'Preview & Sign'),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (state.actionError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    0,
                  ),
                  child: ErrorStateView(
                    title: 'Action failed',
                    message: state.actionError!,
                  ),
                ),
              if (state.submittedPrescription != null)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: CareSyncCard(
                    backgroundColor: AppColors.successSurface,
                    borderColor: const Color(0xFFBBD9CB),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Digital Parcha Saved & Auto-Routed',
                          style: textTheme.titleMedium?.copyWith(
                            color: AppColors.success,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Lab and Pharmacy orders have been queued automatically.',
                          style: textTheme.bodySmall,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: <Widget>[
                            if (upperStatus != 'COMPLETED')
                              Expanded(
                                child: CareSyncButton(
                                  label: 'Complete Visit & Return',
                                  onPressed: () async {
                                    final done = await context
                                        .read<ConsultationCubit>()
                                        .completeVisit();
                                    if (done && context.mounted) {
                                      context.pop();
                                    }
                                  },
                                ),
                              )
                            else
                              Expanded(
                                child: CareSyncButton(
                                  label: 'Return to Queue',
                                  onPressed: () => context.pop(),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  physics: _parchaMode == ParchaInputMode.board
                      ? const NeverScrollableScrollPhysics()
                      : null,
                  children: <Widget>[
                    _buildHistoryTab(context, state),
                    _buildBuilderTab(
                      context,
                      state,
                      patient: patient,
                      payload: payload,
                      clinic: clinic,
                      doctorName: doctorName,
                      doctorSpecialization: doctorSpecialization,
                    ),
                    ListView(
                      padding: AppSpacing.screenPadding,
                      children: <Widget>[
                        ParchaPreviewView(
          key: const ValueKey<String>('doctor_preview_card'),
                          patient: patient,
                          payload: payload,
                          clinicName: clinicName,
                          clinicPhone: clinic?.phone,
                          clinicAddress: clinic?.address,
                          clinicHours: clinic?.formattedHours,
                          doctorName: doctorName,
                          doctorSpecialization: doctorSpecialization,
                          visitDate:
                              patient.appointmentDate ?? AppFormatters.todayIstIso(),
                          boardStrokes: _boardController.strokes,
                          digitalBoardStrokes: _boardController.strokeCount,
                          isSubmitting: state.isSubmittingParcha,
                          isExportingPdf: _exportingPdf,
                          onExportPdf: () => _openPrintableParchaPdf(
                            context,
                            clinic: clinic,
                            doctorName: doctorName,
                            doctorSpecialization: doctorSpecialization,
                            patient: patient,
                            payload: payload,
                          ),
                          onSubmit: () => context
                              .read<ConsultationCubit>()
                              .submitPrescription(payload),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHistoryTab(BuildContext context, ConsultationState state) {
    final textTheme = Theme.of(context).textTheme;
    if (state.isLoadingContext) {
      return const Padding(
        padding: AppSpacing.screenPadding,
        child: LoadingShimmerList(itemCount: 3, itemHeight: 100),
      );
    }

    return ListView(
      key: const ValueKey<String>('doctor_history_list'),
      padding: AppSpacing.screenPadding,
      children: <Widget>[
        const SectionHeader(
          title: 'Pathology Reports & Alerts',
          subtitle: 'Authorized patient diagnostic history',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.patientLabOrders.isEmpty)
          const EmptyStateView(
            icon: LucideIcons.microscope,
            title: 'No lab orders on file',
            message:
                'Pathology orders and abnormal alerts for this patient will appear here.',
          )
        else
          ...state.patientLabOrders.map(
            (order) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: CareSyncCard(
                backgroundColor: order.hasAbnormal
                    ? AppColors.dangerSurface
                    : AppColors.white,
                borderColor: order.hasAbnormal
                    ? const Color(0xFFEDC2BC)
                    : AppColors.border,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Order #${order.id}',
                            style: textTheme.titleSmall,
                          ),
                        ),
                        AppStatusBadge(
                          label: order.hasAbnormal
                              ? 'ABNORMAL'
                              : order.overallStatus,
                          tone: order.hasAbnormal
                              ? StatusBadgeTone.danger
                              : StatusBadgeTone.success,
                          showDot: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...order.tests.map(
                      (t) => Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '• ${t.testName}: ${t.resultValue ?? t.status}'
                          '${t.referenceRange != null ? " (Ref: ${t.referenceRange})" : ""}'
                          '${t.isAbnormal ? " [ABNORMAL]" : ""}',
                          style: textTheme.bodySmall?.copyWith(
                            color: t.isAbnormal
                                ? AppColors.danger
                                : AppColors.charcoal,
                            fontWeight: t.isAbnormal
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                    if (order.reportFilename != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      CareSyncButton(
                        label: 'View Report PDF',
                        icon: Icons.picture_as_pdf_outlined,
                        variant: CareSyncButtonVariant.outline,
                        expanded: false,
                        onPressed: () {
                          context.push(
                            AppRoutes.pdfViewer,
                            extra: PdfViewerArgs(
                              title: '${order.patientName} Lab Report',
                              endpointPath:
                                  ApiEndpoints.pathologyReportDownload(
                                order.reportFilename!,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        const SectionHeader(
          title: 'Previous Prescriptions',
          subtitle: 'Patient past prescriptions & visit records',
        ),
        const SizedBox(height: AppSpacing.sm),
        if (state.previousPrescriptions.isEmpty)
          const EmptyStateView(
            icon: LucideIcons.fileText,
            title: 'No prior prescriptions found',
            message: 'Previous digital parchas for this patient appear here.',
          )
        else
          ...state.previousPrescriptions.map(
            (rx) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: CareSyncCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            rx.diagnosis ?? 'Consultation Parcha',
                            style: textTheme.titleSmall,
                          ),
                        ),
                        if (rx.followUpDays != null)
                          AppStatusBadge(
                            label: 'F/U ${rx.followUpDays}d',
                            tone: StatusBadgeTone.champagne,
                          ),
                      ],
                    ),
                    if (rx.chiefComplaints.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        'Complaints: ${rx.chiefComplaints.join(", ")}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                    if (rx.medicines.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(
                        rx.medicines
                            .map((m) => '${m.name} ${m.dosage ?? ""}'.trim())
                            .join(' · '),
                        style: textTheme.bodySmall?.copyWith(
                          color: AppColors.charcoal,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBuilderTab(
    BuildContext context,
    ConsultationState state, {
    required DoctorQueuePatient patient,
    required CreatePrescriptionPayload payload,
    required ClinicProfile? clinic,
    required String? doctorName,
    required String? doctorSpecialization,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final showMedicinesPanel = _routeMedicines || _medicines.isNotEmpty;
    final showLabPanel = _routeLabTests || _labTests.isNotEmpty;

    return ListView(
      key: const ValueKey<String>('doctor_builder_list'),
      padding: AppSpacing.screenPadding,
      children: <Widget>[
        SegmentedButton<ParchaInputMode>(
          segments: const <ButtonSegment<ParchaInputMode>>[
            ButtonSegment<ParchaInputMode>(
              value: ParchaInputMode.text,
              icon: Icon(LucideIcons.keyboard, size: 16),
              label: Text('Text'),
            ),
            ButtonSegment<ParchaInputMode>(
              value: ParchaInputMode.voice,
              icon: Icon(LucideIcons.mic, size: 16),
              label: Text('Voice AI'),
            ),
            ButtonSegment<ParchaInputMode>(
              value: ParchaInputMode.board,
              icon: Icon(LucideIcons.penTool, size: 16),
              label: Text('Board'),
            ),
          ],
          selected: <ParchaInputMode>{_parchaMode},
          style: ButtonStyle(
            backgroundColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? AppColors.deepMineral
                  : AppColors.white;
            }),
            foregroundColor: WidgetStateProperty.resolveWith((states) {
              return states.contains(WidgetState.selected)
                  ? AppColors.white
                  : AppColors.charcoal;
            }),
          ),
          onSelectionChanged: (selection) {
            setState(() => _parchaMode = selection.first);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        if (_parchaMode == ParchaInputMode.voice)
          VoiceParchaAssistant(
            transcriptController: _voiceController,
            isParsing: state.isParsingVoice,
            pendingParsed: state.pendingVoiceParsed,
            parseError: state.voiceParseError,
            speechAdapter: widget.speechAdapter,
            onParseTranscript: (transcript) => context
                .read<ConsultationCubit>()
                .parseVoiceTranscript(transcript),
            onApproveApply: _applyApprovedVoice,
            onDiscardParsed: () =>
                context.read<ConsultationCubit>().clearPendingVoiceReview(),
          )
        else if (_parchaMode == ParchaInputMode.board) ...<Widget>[
          DigitalWritingBoard(
            controller: _boardController,
            patientName: patient.patientName,
            clinicName: clinic?.name,
            clinicPhone: clinic?.phone,
            clinicAddress: clinic?.address,
            clinicHours: clinic?.formattedHours,
            doctorName: doctorName,
            doctorSpecialization: doctorSpecialization,
            patientToken: patient.tokenNumber,
            visitDate: patient.appointmentDate ?? AppFormatters.todayIstIso(),
            onExportPrintablePdf: () => _openPrintableParchaPdf(
              context,
              clinic: clinic,
              doctorName: doctorName,
              doctorSpecialization: doctorSpecialization,
              patient: patient,
              payload: payload,
            ),
            onAppendBoardSummary: () {
              final count = _boardController.strokeCount;
              final tag = 'Handwritten board notes reviewed ($count strokes).';
              final existing = _notesController.text.trim();
              if (!existing.contains('Handwritten board notes')) {
                _notesController.text =
                    existing.isEmpty ? tag : '$existing\n$tag';
              }
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Digital board reference added to clinical notes.'),
                ),
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          CareSyncCard(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Send to Pharmacy / Lab (Optional)',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  'Select if this patient needs medicines dispensed or lab tests ordered.',
                  style: textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    FilterChip(
                      avatar: const Icon(LucideIcons.pill, size: 15),
                      label: Text(
                        _medicines.isEmpty
                            ? 'Needs Medicines (Pharmacy)'
                            : 'Medicines (${_medicines.length}) · Pharmacy',
                      ),
                      selected: showMedicinesPanel,
                      selectedColor: AppColors.sandSurface,
                      side: const BorderSide(color: AppColors.border),
                      onSelected: (checked) => setState(() {
                        _routeMedicines = checked;
                      }),
                    ),
                    FilterChip(
                      avatar: const Icon(LucideIcons.microscope, size: 15),
                      label: Text(
                        _labTests.isEmpty
                            ? 'Needs Lab Tests (Pathology)'
                            : 'Lab Tests (${_labTests.length}) · Pathology',
                      ),
                      selected: showLabPanel,
                      selectedColor: AppColors.sandSurface,
                      side: const BorderSide(color: AppColors.border),
                      onSelected: (checked) => setState(() {
                        _routeLabTests = checked;
                      }),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (showMedicinesPanel) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _buildMedicinesSection(context, state, textTheme),
          ],
          if (showLabPanel) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            _buildLabTestsSection(context, textTheme),
          ],
        ] else
          _buildStructuredTextForm(context, state, textTheme),
        const SizedBox(height: AppSpacing.lg),
        CareSyncButton(
          label: 'Review Parcha & Sign',
          icon: Icons.fact_check_outlined,
          onPressed: () => _tabController.animateTo(2),
        ),
      ],
    );
  }

  Widget _buildStructuredTextForm(
    BuildContext context,
    ConsultationState state,
    TextTheme textTheme,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        CareSyncCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text('Vitals', style: textTheme.titleMedium),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'BP',
                      controller: _bpController,
                      hintText: '120/80',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Temp',
                      controller: _tempController,
                      hintText: '98.6 F',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: <Widget>[
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Pulse',
                      controller: _pulseController,
                      hintText: '76 bpm',
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: CareSyncTextField(
                      label: 'Weight (kg)',
                      controller: _weightController,
                      hintText: '65',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              CareSyncTextField(
                label: 'Chief Complaints (comma separated)',
                controller: _complaintsController,
                hintText: 'Fever 3 days, dry cough',
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Diagnosis',
                controller: _diagnosisController,
                hintText: 'Acute viral upper respiratory infection',
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _buildMedicinesSection(context, state, textTheme),
        const SizedBox(height: AppSpacing.md),
        _buildLabTestsSection(context, textTheme),
        const SizedBox(height: AppSpacing.md),
        CareSyncCard(
          child: Column(
            children: <Widget>[
              CareSyncTextField(
                label: 'Follow-up (Days)',
                controller: _followUpController,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncTextField(
                label: 'Clinical Notes / Diet Advice',
                controller: _notesController,
                maxLines: 3,
                hintText: 'Hydration & rest advised',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMedicinesSection(
    BuildContext context,
    ConsultationState state,
    TextTheme textTheme,
  ) {
    return CareSyncCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Expanded(
                child: Text(
                  'Medicines · Send to Pharmacy (${_medicines.length})',
                  style: textTheme.titleMedium,
                ),
              ),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _routeMedicines = true;
                    _medicines.add(_EditableMedicine());
                  });
                },
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Add Row'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text('Dosage Templates', style: textTheme.labelMedium),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _dosageTemplates.map((tpl) {
              return ActionChip(
                label: Text(tpl.name),
                backgroundColor: AppColors.sandSurface,
                side: const BorderSide(color: Color(0xFFDFCFAF)),
                onPressed: () => _addMedicineFromPreset(tpl),
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          CareSyncTextField(
            label: 'Search Clinic Stock (optional)',
            controller: _medSearchController,
            hintText: 'Type min 2 chars e.g. Paracetamol',
            prefixIcon: const Icon(Icons.search_rounded, size: 18),
            onChanged: (q) =>
                context.read<ConsultationCubit>().searchMedicines(q),
          ),
          if (state.medicineSuggestions.isNotEmpty) ...<Widget>[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: state.medicineSuggestions.take(5).map((sug) {
                return ActionChip(
                  label: Text(
                    sug.stockQuantity != null
                        ? '${sug.name} (${sug.stockQuantity})'
                        : sug.name,
                  ),
                  onPressed: () => _addMedicineFromPreset(
                    PrescriptionMedicine(name: sug.name),
                  ),
                );
              }).toList(),
            ),
          ],
          if (_medicines.isNotEmpty) const SizedBox(height: AppSpacing.sm),
          ..._medicines.asMap().entries.map((entry) {
            final idx = entry.key;
            final med = entry.value;
            return Container(
              margin: const EdgeInsets.only(bottom: AppSpacing.sm),
              padding: const EdgeInsets.all(AppSpacing.sm),
              decoration: BoxDecoration(
                color: AppColors.warmIvory,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: CareSyncTextField(
                          label: 'Medicine #${idx + 1}',
                          controller: med.nameController,
                          hintText: 'Medicine name',
                        ),
                      ),
                      IconButton(
                        tooltip: 'Remove medicine',
                        onPressed: () {
                          setState(() {
                            med.dispose();
                            _medicines.removeAt(idx);
                          });
                        },
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: CareSyncTextField(
                          label: 'Dosage',
                          controller: med.dosageController,
                          hintText: '650mg',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: CareSyncTextField(
                          label: 'Frequency',
                          controller: med.frequencyController,
                          hintText: '1-0-1',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: CareSyncTextField(
                          label: 'Days',
                          controller: med.durationController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: CareSyncTextField(
                          label: 'Qty',
                          controller: med.quantityController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  CareSyncTextField(
                    label: 'Instructions',
                    controller: med.instructionsController,
                    hintText: 'After meals',
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildLabTestsSection(BuildContext context, TextTheme textTheme) {
    return CareSyncCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Diagnostic Lab Tests · Send to Pathology (${_labTests.length})',
            style: textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _commonLabTests.map((test) {
              final selected = _labTests.any((t) => t.testName == test);
              return FilterChip(
                label: Text(test),
                selected: selected,
                selectedColor: AppColors.sandSurface,
                onSelected: (checked) {
                  setState(() {
                    if (checked) {
                      _routeLabTests = true;
                      _labTests.add(PrescriptionLabTest(testName: test));
                    } else {
                      _labTests.removeWhere((t) => t.testName == test);
                    }
                  });
                },
              );
            }).toList(),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: CareSyncTextField(
                  label: 'Custom Lab Test',
                  controller: _customTestController,
                  hintText: 'Dengue NS1 / CRP',
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              ChoiceChip(
                label: Text(_customTestUrgency),
                selected: _customTestUrgency == 'URGENT',
                selectedColor: AppColors.dangerSurface,
                onSelected: (urgent) {
                  setState(
                    () => _customTestUrgency = urgent ? 'URGENT' : 'ROUTINE',
                  );
                },
              ),
              const SizedBox(width: AppSpacing.xs),
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.deepMineral,
                  foregroundColor: AppColors.white,
                ),
                onPressed: () {
                  _addCustomLabTest(
                    _customTestController.text,
                    urgency: _customTestUrgency,
                  );
                  _customTestController.clear();
                },
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          if (_labTests.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _labTests.map((t) {
                return Chip(
                  label: Text('${t.testName} (${t.urgency})'),
                  onDeleted: () {
                    setState(() => _labTests.remove(t));
                  },
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}
