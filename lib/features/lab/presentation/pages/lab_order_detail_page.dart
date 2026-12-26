import 'package:caresync_staff/app/router/app_routes.dart';
import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/utils/validators.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/caresync_scaffold.dart';
import 'package:caresync_staff/core/widgets/caresync_text_field.dart';
import 'package:caresync_staff/core/widgets/confirmation_sheet.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/section_header.dart';
import 'package:caresync_staff/core/widgets/secure_pdf_viewer_page.dart';
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/domain/repositories/pathology_repository.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_dashboard_cubit.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_order_detail_cubit.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_order_detail_state.dart';
import 'package:caresync_staff/features/lab/presentation/widgets/report_file_picker_adapter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

class _EditableLabTest {
  _EditableLabTest({
    required this.testName,
    required this.status,
    required this.isAbnormal,
    this.urgency,
    this.instructions,
    String? resultValue,
    String? referenceRange,
  })  : resultController = TextEditingController(text: resultValue ?? ''),
        rangeController = TextEditingController(text: referenceRange ?? '');

  final String testName;
  final String? urgency;
  final String? instructions;
  String status;
  bool isAbnormal;
  final TextEditingController resultController;
  final TextEditingController rangeController;

  PathologyTestItem toDomain() => PathologyTestItem(
        testName: testName,
        urgency: urgency,
        instructions: instructions,
        status: status,
        resultValue: resultController.text.trim().isEmpty
            ? null
            : resultController.text.trim(),
        referenceRange: rangeController.text.trim().isEmpty
            ? null
            : rangeController.text.trim(),
        isAbnormal: isAbnormal,
      );

  void dispose() {
    resultController.dispose();
    rangeController.dispose();
  }
}

/// Diagnostic order detail screen supporting sample workflow updates, test value/range entry,
/// abnormal red-alert flagging, and `%PDF-` validated report PDF uploads.
class LabOrderDetailPage extends StatelessWidget {
  const LabOrderDetailPage({
    super.key,
    required this.order,
    this.filePickerAdapter,
  });

  final PathologyOrder order;
  final ReportFilePickerAdapter? filePickerAdapter;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<LabOrderDetailCubit>(
      create: (ctx) => LabOrderDetailCubit(
        repository: ctx.read<PathologyRepository>(),
        initialOrder: order,
      ),
      child: _LabOrderDetailBody(
        initialOrder: order,
        filePickerAdapter:
            filePickerAdapter ?? const DeviceReportFilePickerAdapter(),
      ),
    );
  }
}

class _LabOrderDetailBody extends StatefulWidget {
  const _LabOrderDetailBody({
    required this.initialOrder,
    required this.filePickerAdapter,
  });

  final PathologyOrder initialOrder;
  final ReportFilePickerAdapter filePickerAdapter;

  @override
  State<_LabOrderDetailBody> createState() => _LabOrderDetailBodyState();
}

class _LabOrderDetailBodyState extends State<_LabOrderDetailBody> {
  static const List<String> _overallStatuses = <String>[
    'PENDING',
    'COLLECTED',
    'COMPLETED',
  ];

  static const List<String> _testStatuses = <String>[
    'PENDING',
    'COLLECTED',
    'PROCESSING',
    'COMPLETED',
  ];

  late String _overallStatus;
  late List<_EditableLabTest> _tests;
  bool _showFullPhone = false;
  String? _localValidationError;

  @override
  void initState() {
    super.initState();
    _overallStatus = widget.initialOrder.overallStatus.toUpperCase();
    if (!_overallStatuses.contains(_overallStatus)) {
      _overallStatus = 'PENDING';
    }
    _tests = widget.initialOrder.tests
        .map(
          (t) => _EditableLabTest(
            testName: t.testName,
            urgency: t.urgency,
            instructions: t.instructions,
            status: _testStatuses.contains(t.status.toUpperCase())
                ? t.status.toUpperCase()
                : 'PENDING',
            isAbnormal: t.isAbnormal,
            resultValue: t.resultValue,
            referenceRange: t.referenceRange,
          ),
        )
        .toList();
  }

  @override
  void dispose() {
    for (final t in _tests) {
      t.dispose();
    }
    super.dispose();
  }

  Future<void> _saveStatusAndResults(BuildContext context) async {
    setState(() => _localValidationError = null);

    if (_tests.isEmpty) {
      setState(
        () => _localValidationError =
            'At least one diagnostic test must be present to submit an update.',
      );
      return;
    }

    final domainTests = _tests.map((t) => t.toDomain()).toList();
    final anyAbnormal = domainTests.any((t) => t.isAbnormal);

    if (anyAbnormal) {
      final confirmed = await ConfirmationSheet.show(
        context,
        title: 'Send Abnormal Result Alert?',
        description:
            'Flagging abnormal test results notifies the prescribing doctor immediately for clinical follow-up.',
        confirmLabel: 'Confirm & Save Results',
        isDestructive: true,
      );
      if (!confirmed || !context.mounted) return;
    }

    final cubit = context.read<LabOrderDetailCubit>();
    final updated = await cubit.saveOrderStatus(
      UpdatePathologyOrderInput(
        overallStatus: _overallStatus,
        tests: domainTests,
      ),
    );
    if (updated != null && context.mounted) {
      _tryDashboardCubit(context)?.upsertOrder(updated);
    }
  }

  Future<void> _pickAndUploadPdf(BuildContext context) async {
    setState(() => _localValidationError = null);

    final picked = await widget.filePickerAdapter.pickPdfFile();
    if (picked == null || !context.mounted) return;

    final validationError = AppValidators.validatePdfUpload(
      filename: picked.filename,
      bytes: picked.bytes,
    );
    if (validationError != null) {
      setState(() => _localValidationError = validationError);
      return;
    }

    final sizeKb = (picked.bytes.length / 1024).toStringAsFixed(1);
    final confirmed = await ConfirmationSheet.show(
      context,
      title: 'Upload Lab Report PDF?',
      description:
          'File: ${picked.filename} ($sizeKb KB). Uploading marks this diagnostic report ready and queues doctor & patient alerts.',
      confirmLabel: 'Upload Report',
    );
    if (!confirmed || !context.mounted) return;

    final updated = await context.read<LabOrderDetailCubit>().uploadReportPdf(
          filename: picked.filename,
          bytes: picked.bytes,
        );
    if (updated != null && context.mounted) {
      setState(() => _overallStatus = updated.overallStatus.toUpperCase());
      _tryDashboardCubit(context)?.upsertOrder(updated);
    }
  }

  LabDashboardCubit? _tryDashboardCubit(BuildContext context) {
    try {
      return context.read<LabDashboardCubit>();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return BlocBuilder<LabOrderDetailCubit, LabOrderDetailState>(
      builder: (context, state) {
        final order = state.order;
        final phoneText = order.patientPhone == null
            ? 'Not on file'
            : (_showFullPhone
                ? order.patientPhone!
                : AppFormatters.maskPhone(order.patientPhone));

        return CareSyncScaffold(
          title: 'Order #${order.id}',
          body: ListView(
            padding: AppSpacing.screenPadding,
            children: <Widget>[
              CareSyncCard(
                backgroundColor: AppColors.deepMineral,
                borderColor: AppColors.deepMineral,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        AppStatusBadge(
                          label: order.overallStatus.toUpperCase(),
                          tone: StatusBadgeTone.champagne,
                          showDot: true,
                        ),
                        if (order.hasAbnormal)
                          const AppStatusBadge(
                            label: 'ABNORMAL ALERT',
                            tone: StatusBadgeTone.danger,
                            showDot: true,
                          ),
                        if (order.hasReportPdf)
                          const AppStatusBadge(
                            label: 'PDF Uploaded',
                            tone: StatusBadgeTone.success,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      order.patientName,
                      style: textTheme.headlineSmall?.copyWith(
                        color: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Contact: $phoneText${order.doctorName != null ? " · Ref: ${order.doctorName}" : ""}',
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.warmIvory.withValues(alpha: 0.85),
                            ),
                          ),
                        ),
                        if (order.patientPhone != null)
                          IconButton(
                            tooltip: _showFullPhone
                                ? 'Mask phone'
                                : 'Reveal phone',
                            onPressed: () =>
                                setState(() => _showFullPhone = !_showFullPhone),
                            icon: Icon(
                              _showFullPhone
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 18,
                              color: AppColors.champagne,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_localValidationError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                ErrorStateView(
                  title: 'Validation error',
                  message: _localValidationError!,
                ),
              ],
              if (state.actionError != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                ErrorStateView(
                  title: 'Lab update failed',
                  message: state.actionError!,
                ),
              ],
              if (state.statusSavedMessage != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                CareSyncCard(
                  backgroundColor: AppColors.successSurface,
                  borderColor: const Color(0xFFBBD9CB),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 18,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.statusSavedMessage!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.charcoal,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (state.uploadConfirmedMessage != null) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                CareSyncCard(
                  backgroundColor: AppColors.successSurface,
                  borderColor: const Color(0xFFBBD9CB),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      const Icon(
                        LucideIcons.fileCheck2,
                        size: 18,
                        color: AppColors.success,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.uploadConfirmedMessage!,
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.charcoal,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(
                title: 'Sample & Order Status',
                subtitle: 'Progress sample collection to testing & completion',
              ),
              const SizedBox(height: AppSpacing.xs),
              CareSyncCard(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _overallStatuses.map((status) {
                    final selected = _overallStatus == status;
                    return ChoiceChip(
                      label: Text(_overallStatusLabel(status)),
                      selected: selected,
                      selectedColor: AppColors.deepMineral,
                      backgroundColor: AppColors.warmIvory,
                      side: const BorderSide(color: AppColors.border),
                      labelStyle: textTheme.labelMedium?.copyWith(
                        color: selected ? AppColors.white : AppColors.charcoal,
                      ),
                      onSelected: (_) =>
                          setState(() => _overallStatus = status),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              SectionHeader(
                title: 'Test Worklist (${_tests.length})',
                subtitle: 'Include units inside value / reference range (e.g. g/dL)',
              ),
              const SizedBox(height: AppSpacing.sm),
              ..._tests.asMap().entries.map((entry) {
                final t = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: CareSyncCard(
                    backgroundColor: t.isAbnormal
                        ? AppColors.dangerSurface
                        : AppColors.white,
                    borderColor: t.isAbnormal
                        ? const Color(0xFFEDC2BC)
                        : AppColors.border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(t.testName, style: textTheme.titleMedium),
                            ),
                            if (t.urgency == 'URGENT')
                              const AppStatusBadge(
                                label: 'URGENT',
                                tone: StatusBadgeTone.terracotta,
                              ),
                          ],
                        ),
                        if (t.instructions != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            'Instructions: ${t.instructions}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _testStatuses.map((ts) {
                            final active = t.status == ts;
                            return ChoiceChip(
                              label: Text(ts),
                              selected: active,
                              visualDensity: VisualDensity.compact,
                              selectedColor: AppColors.forest,
                              backgroundColor: AppColors.warmIvory,
                              side: const BorderSide(color: AppColors.border),
                              labelStyle: textTheme.labelSmall?.copyWith(
                                color: active
                                    ? AppColors.white
                                    : AppColors.charcoal,
                              ),
                              onSelected: (_) => setState(() => t.status = ts),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: CareSyncTextField(
                                label: 'Result Value',
                                controller: t.resultController,
                                hintText: 'e.g. 8.4 g/dL',
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            Expanded(
                              child: CareSyncTextField(
                                label: 'Reference Range',
                                controller: t.rangeController,
                                hintText: 'e.g. 12.0–16.0 g/dL',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        SwitchListTile.adaptive(
                          value: t.isAbnormal,
                          contentPadding: EdgeInsets.zero,
                          activeTrackColor: AppColors.terracotta,
                          title: Text(
                            'Flag Abnormal Value',
                            style: textTheme.titleSmall?.copyWith(
                              color: t.isAbnormal
                                  ? AppColors.danger
                                  : AppColors.charcoal,
                            ),
                          ),
                          subtitle: Text(
                            t.isAbnormal
                                ? 'Doctor receives immediate red alert on save'
                                : 'Result falls within reference range',
                            style: textTheme.bodySmall,
                          ),
                          onChanged: (val) => setState(() => t.isAbnormal = val),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: AppSpacing.xs),
              CareSyncButton(
                label: 'Save Sample Status & Test Values',
                icon: Icons.save_outlined,
                isLoading: state.isSavingStatus,
                onPressed: state.isSavingStatus || state.isUploadingReport
                    ? null
                    : () => _saveStatusAndResults(context),
              ),
              const SizedBox(height: AppSpacing.lg),
              const SectionHeader(
                title: 'Lab Report PDF',
                subtitle: 'PDF documents only · Up to 10 MB',
              ),
              const SizedBox(height: AppSpacing.sm),
              CareSyncCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        const Icon(
                          Icons.picture_as_pdf_outlined,
                          size: 20,
                          color: AppColors.deepMineral,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            order.hasReportPdf
                                ? order.reportFilename!
                                : 'No PDF report uploaded yet',
                            style: textTheme.titleSmall,
                          ),
                        ),
                      ],
                    ),
                    if (state.isUploadingReport) ...<Widget>[
                      const SizedBox(height: AppSpacing.sm),
                      LinearProgressIndicator(
                        value: state.uploadProgress > 0
                            ? state.uploadProgress
                            : null,
                        color: AppColors.deepMineral,
                        backgroundColor: AppColors.sandSurface,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CareSyncButton(
                            label: order.hasReportPdf
                                ? 'Replace Report PDF'
                                : 'Upload Report PDF',
                            icon: Icons.upload_file_rounded,
                            variant: CareSyncButtonVariant.secondary,
                            isLoading: state.isUploadingReport,
                            onPressed: state.isUploadingReport
                                ? null
                                : () => _pickAndUploadPdf(context),
                          ),
                        ),
                        if (order.hasReportPdf) ...<Widget>[
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: CareSyncButton(
                              label: 'View PDF',
                              icon: Icons.visibility_outlined,
                              variant: CareSyncButtonVariant.outline,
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
                          ),
                        ],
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

  static String _overallStatusLabel(String status) {
    switch (status) {
      case 'PENDING':
        return 'Sample Pending';
      case 'COLLECTED':
        return 'Sample Collected';
      case 'COMPLETED':
        return 'Report Ready';
      default:
        return status;
    }
  }
}
