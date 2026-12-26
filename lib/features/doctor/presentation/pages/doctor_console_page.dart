import 'package:caresync_staff/app/router/app_routes.dart';
import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/api/api_endpoints.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/empty_state_view.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/loading_shimmer_list.dart';
import 'package:caresync_staff/core/widgets/section_header.dart';
import 'package:caresync_staff/core/widgets/secure_pdf_viewer_page.dart';
import 'package:caresync_staff/core/widgets/staff_workspace_banner.dart';
import 'package:caresync_staff/core/widgets/stat_summary_tile.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:caresync_staff/features/doctor/domain/entities/doctor_queue_patient.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/doctor_dashboard_cubit.dart';
import 'package:caresync_staff/features/doctor/presentation/bloc/doctor_dashboard_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Doctor Console dashboard showing live queue, today's stats, abnormal alerts, and patient roster.
class DoctorConsolePage extends StatelessWidget {
  const DoctorConsolePage({super.key});

  Future<void> _openConsultation(
    BuildContext context,
    DoctorQueuePatient patient,
    String doctorId,
  ) async {
    await context.push(
      AppRoutes.doctorConsult(patient.appointmentId),
      extra: patient,
    );
    if (context.mounted) {
      await context.read<DoctorDashboardCubit>().loadDashboard(
            doctorId: doctorId,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Doctor Console'),
        actions: <Widget>[
          if (user != null)
            IconButton(
              tooltip: 'Refresh queue',
              onPressed: () => context
                  .read<DoctorDashboardCubit>()
                  .loadDashboard(doctorId: user.id),
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: BlocBuilder<DoctorDashboardCubit, DoctorDashboardState>(
        builder: (context, state) {
          if (user == null) {
            return const SizedBox.shrink();
          }

          return RefreshIndicator(
            color: AppColors.deepMineral,
            onRefresh: () => context
                .read<DoctorDashboardCubit>()
                .loadDashboard(doctorId: user.id),
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: <Widget>[
                StaffWorkspaceBanner(
                  user: user,
                  subtitle: 'OPD Queue & Digital Parcha Studio',
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Today Total',
                        value: '${state.totalTodayCount}',
                        icon: LucideIcons.calendarCheck2,
                        tone: StatTileTone.mineral,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Waiting / Arrived',
                        value: '${state.pendingArrivedCount}',
                        icon: LucideIcons.users,
                        tone: StatTileTone.sand,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: StatSummaryTile(
                        label: 'In Consultation',
                        value: '${state.inConsultationCount}',
                        icon: LucideIcons.stethoscope,
                        tone: StatTileTone.sage,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Completed',
                        value: '${state.completedCount}',
                        icon: LucideIcons.checkCircle2,
                        tone: StatTileTone.white,
                      ),
                    ),
                  ],
                ),
                if (state.liveQueue != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  CareSyncCard(
                    backgroundColor: AppColors.sandSurface,
                    borderColor: const Color(0xFFDFCFAF),
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Row(
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.deepMineral,
                            borderRadius: BorderRadius.circular(AppRadii.md),
                          ),
                          child: Column(
                            children: <Widget>[
                              Text(
                                'TOKEN',
                                style: textTheme.labelSmall?.copyWith(
                                  color: AppColors.champagne,
                                  fontSize: 10,
                                ),
                              ),
                              Text(
                                state.liveQueue!.currentToken != null
                                    ? '#${state.liveQueue!.currentToken}'
                                    : '—',
                                style: textTheme.titleLarge?.copyWith(
                                  color: AppColors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Live OPD Queue Pace',
                                style: textTheme.titleSmall,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Waiting: ${state.liveQueue!.waitingCount} · '
                                'Est. wait: ${state.liveQueue!.estimatedWaitMinutes ?? 0}m · '
                                'Avg pace: ${state.liveQueue!.avgPaceMinutes ?? 0}m',
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (state.abnormalLabAlerts.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  CareSyncCard(
                    backgroundColor: AppColors.dangerSurface,
                    borderColor: const Color(0xFFEDC2BC),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: AppColors.danger,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Abnormal Lab Alerts (${state.abnormalLabAlerts.length})',
                                style: textTheme.titleMedium?.copyWith(
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        ...state.abnormalLabAlerts.take(3).map((alert) {
                          final abnormalTests = alert.tests
                              .where((t) => t.isAbnormal)
                              .map((t) => t.testName)
                              .join(', ');
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Row(
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    '${alert.patientName}: ${abnormalTests.isEmpty ? "Abnormal report" : abnormalTests}',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: AppColors.charcoal,
                                    ),
                                  ),
                                ),
                                if (alert.reportFilename != null)
                                  TextButton(
                                    onPressed: () {
                                      context.push(
                                        AppRoutes.pdfViewer,
                                        extra: PdfViewerArgs(
                                          title: '${alert.patientName} Report',
                                          endpointPath:
                                              ApiEndpoints.pathologyReportDownload(
                                            alert.reportFilename!,
                                          ),
                                        ),
                                      );
                                    },
                                    child: const Text('View PDF'),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ],
                if (state.actionError != null) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  ErrorStateView(
                    title: 'Consultation action failed',
                    message: state.actionError!,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(
                  title: 'Patient Queue',
                  subtitle: 'Tap a patient to start visit & write Digital Parcha',
                ),
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: DoctorQueueFilter.values.map((filter) {
                      final selected = state.filter == filter;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(_filterLabel(filter)),
                          selected: selected,
                          selectedColor: AppColors.deepMineral,
                          backgroundColor: AppColors.white,
                          side: const BorderSide(color: AppColors.border),
                          labelStyle: textTheme.labelMedium?.copyWith(
                            color: selected
                                ? AppColors.white
                                : AppColors.charcoal,
                          ),
                          onSelected: (_) => context
                              .read<DoctorDashboardCubit>()
                              .setFilter(filter),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (state.status == DoctorDashboardStatus.loading &&
                    state.mergedRoster.isEmpty)
                  const LoadingShimmerList(itemCount: 3, itemHeight: 112)
                else if (state.status == DoctorDashboardStatus.error &&
                    state.mergedRoster.isEmpty)
                  ErrorStateView(
                    message: state.errorMessage ??
                        'Unable to fetch doctor patient queue.',
                    onRetry: () => context
                        .read<DoctorDashboardCubit>()
                        .loadDashboard(doctorId: user.id),
                  )
                else if (state.filteredRoster.isEmpty)
                  EmptyStateView(
                    icon: LucideIcons.userCheck,
                    title: 'No patients in this queue filter',
                    message:
                        'Arrived and booked appointments for today will appear here automatically.',
                    actionLabel: 'Refresh Queue',
                    onAction: () => context
                        .read<DoctorDashboardCubit>()
                        .loadDashboard(doctorId: user.id),
                  )
                else
                  ...state.filteredRoster.map(
                    (patient) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _PatientQueueCard(
                        patient: patient,
                        isBusy:
                            state.actionAppointmentId == patient.appointmentId,
                        onOpenConsultation: () =>
                            _openConsultation(context, patient, user.id),
                        onStartVisit: () async {
                          final ok = await context
                              .read<DoctorDashboardCubit>()
                              .startConsultation(
                                appointmentId: patient.appointmentId,
                                doctorId: user.id,
                              );
                          if (ok && context.mounted) {
                            await _openConsultation(
                              context,
                              DoctorQueuePatient(
                                appointmentId: patient.appointmentId,
                                doctorId: patient.doctorId,
                                patientName: patient.patientName,
                                patientPhone: patient.patientPhone,
                                patientAge: patient.patientAge,
                                patientGender: patient.patientGender,
                                tokenNumber: patient.tokenNumber,
                                slotTime: patient.slotTime,
                                appointmentDate: patient.appointmentDate,
                                status: 'IN_CONSULTATION',
                                source: patient.source,
                                notes: patient.notes,
                              ),
                              user.id,
                            );
                          }
                        },
                        onCompleteVisit: () => context
                            .read<DoctorDashboardCubit>()
                            .completeConsultation(
                              appointmentId: patient.appointmentId,
                              doctorId: user.id,
                            ),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _filterLabel(DoctorQueueFilter filter) {
    switch (filter) {
      case DoctorQueueFilter.pendingArrived:
        return 'Pending & Active';
      case DoctorQueueFilter.inConsultation:
        return 'In Progress';
      case DoctorQueueFilter.completed:
        return 'Completed';
      case DoctorQueueFilter.all:
        return 'All Today';
    }
  }
}

class _PatientQueueCard extends StatelessWidget {
  const _PatientQueueCard({
    required this.patient,
    required this.isBusy,
    required this.onOpenConsultation,
    required this.onStartVisit,
    required this.onCompleteVisit,
  });

  final DoctorQueuePatient patient;
  final bool isBusy;
  final VoidCallback onOpenConsultation;
  final VoidCallback onStartVisit;
  final VoidCallback onCompleteVisit;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final upperStatus = patient.status.toUpperCase();
    final canStart = upperStatus == 'BOOKED' || upperStatus == 'ARRIVED';
    final isInConsult = upperStatus == 'IN_CONSULTATION';

    final demographics = <String>[
      if (patient.patientAge != null) '${patient.patientAge}y',
      if (patient.patientGender != null) patient.patientGender!,
      if (patient.patientPhone != null)
        AppFormatters.maskPhone(patient.patientPhone),
    ].join(' · ');

    return CareSyncCard(
      onTap: onOpenConsultation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (patient.tokenNumber != null) ...<Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.sandSurface,
                    borderRadius: BorderRadius.circular(AppRadii.sm),
                    border: Border.all(color: const Color(0xFFDFCFAF)),
                  ),
                  child: Text(
                    '#${patient.tokenNumber}',
                    style: textTheme.titleSmall?.copyWith(
                      color: AppColors.deepMineral,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(patient.patientName, style: textTheme.titleMedium),
                    if (demographics.isNotEmpty)
                      Text(demographics, style: textTheme.bodySmall),
                  ],
                ),
              ),
              AppStatusBadge(
                label: upperStatus,
                tone: _statusTone(upperStatus),
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: <Widget>[
              if (patient.slotTime != null)
                AppStatusBadge(label: 'Slot ${patient.slotTime}'),
              if (patient.source != null)
                AppStatusBadge(label: patient.source!),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: CareSyncButton(
                  label: isInConsult ? 'Open Parcha' : 'View & Write Rx',
                  icon: LucideIcons.fileEdit,
                  variant: CareSyncButtonVariant.outline,
                  onPressed: isBusy ? null : onOpenConsultation,
                ),
              ),
              if (canStart) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: CareSyncButton(
                    label: 'Start Visit',
                    icon: Icons.play_arrow_rounded,
                    isLoading: isBusy,
                    onPressed: onStartVisit,
                  ),
                ),
              ] else if (isInConsult) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: CareSyncButton(
                    label: 'Complete',
                    icon: Icons.check_rounded,
                    variant: CareSyncButtonVariant.secondary,
                    isLoading: isBusy,
                    onPressed: onCompleteVisit,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  static StatusBadgeTone _statusTone(String status) {
    switch (status) {
      case 'IN_CONSULTATION':
        return StatusBadgeTone.forest;
      case 'ARRIVED':
        return StatusBadgeTone.champagne;
      case 'COMPLETED':
        return StatusBadgeTone.success;
      case 'CANCELLED':
      case 'NO_SHOW':
        return StatusBadgeTone.danger;
      default:
        return StatusBadgeTone.neutral;
    }
  }
}
