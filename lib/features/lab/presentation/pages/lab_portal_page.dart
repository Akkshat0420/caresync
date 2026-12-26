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
import 'package:caresync_staff/features/lab/domain/entities/pathology_order.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_dashboard_cubit.dart';
import 'package:caresync_staff/features/lab/presentation/bloc/lab_dashboard_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Pathology Portal dashboard for `LAB_TECH` staff (`GET /api/v1/pathology/orders`).
class LabPortalPage extends StatefulWidget {
  const LabPortalPage({super.key});

  @override
  State<LabPortalPage> createState() => _LabPortalPageState();
}

class _LabPortalPageState extends State<LabPortalPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openOrder(BuildContext context, PathologyOrder order) async {
    await context.push(
      AppRoutes.labOrder(order.id),
      extra: order,
    );
    if (context.mounted) {
      await context.read<LabDashboardCubit>().loadOrders();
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
        title: const Text('Pathology Portal'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh lab orders',
            onPressed: () => context.read<LabDashboardCubit>().loadOrders(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: BlocBuilder<LabDashboardCubit, LabDashboardState>(
        builder: (context, state) {
          if (user == null) {
            return const SizedBox.shrink();
          }

          return RefreshIndicator(
            color: AppColors.deepMineral,
            onRefresh: () => context.read<LabDashboardCubit>().loadOrders(),
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: <Widget>[
                StaffWorkspaceBanner(
                  user: user,
                  subtitle: 'Sample Collection, Result Entry & PDF Reports',
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Sample Pending',
                        value: '${state.pendingCount}',
                        icon: LucideIcons.flaskConical,
                        tone: StatTileTone.mineral,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Collected',
                        value: '${state.collectedCount}',
                        icon: LucideIcons.testTube2,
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
                        label: 'Report Ready',
                        value: '${state.completedCount}',
                        icon: LucideIcons.fileCheck2,
                        tone: StatTileTone.sage,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Abnormal Flags',
                        value: '${state.abnormalCount}',
                        icon: Icons.warning_amber_rounded,
                        tone: state.abnormalCount > 0
                            ? StatTileTone.terracotta
                            : StatTileTone.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const SectionHeader(
                  title: 'Diagnostic Orders',
                  subtitle: 'Tap an order to enter test values or upload PDF report',
                ),
                const SizedBox(height: AppSpacing.xs),
                TextField(
                  controller: _searchController,
                  onChanged: (q) =>
                      context.read<LabDashboardCubit>().setSearchQuery(q),
                  decoration: InputDecoration(
                    hintText: 'Search patient, order ID, or test…',
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              context
                                  .read<LabDashboardCubit>()
                                  .setSearchQuery('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: LabOrderFilter.values.map((filter) {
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
                              .read<LabDashboardCubit>()
                              .setFilter(filter),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (state.status == LabDashboardStatus.loading &&
                    state.orders.isEmpty)
                  const LoadingShimmerList(itemCount: 3, itemHeight: 120)
                else if (state.status == LabDashboardStatus.error &&
                    state.orders.isEmpty)
                  ErrorStateView(
                    message: state.errorMessage ??
                        'Unable to fetch diagnostic lab orders.',
                    onRetry: () =>
                        context.read<LabDashboardCubit>().loadOrders(),
                  )
                else if (state.filteredOrders.isEmpty)
                  EmptyStateView(
                    icon: LucideIcons.microscope,
                    title: 'No matching diagnostic orders',
                    message:
                        'Lab orders routed from Doctor Digital Parcha prescriptions will appear here.',
                    actionLabel: 'Refresh Orders',
                    onAction: () =>
                        context.read<LabDashboardCubit>().loadOrders(),
                  )
                else
                  ...state.filteredOrders.map(
                    (order) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: _LabOrderCard(
                        order: order,
                        onOpenOrder: () => _openOrder(context, order),
                        onViewPdf: order.hasReportPdf
                            ? () {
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
                              }
                            : null,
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

  static String _filterLabel(LabOrderFilter filter) {
    switch (filter) {
      case LabOrderFilter.all:
        return 'All Orders';
      case LabOrderFilter.pending:
        return 'Pending';
      case LabOrderFilter.collected:
        return 'Collected';
      case LabOrderFilter.completed:
        return 'Completed';
      case LabOrderFilter.abnormal:
        return 'Abnormal';
    }
  }
}

class _LabOrderCard extends StatelessWidget {
  const _LabOrderCard({
    required this.order,
    required this.onOpenOrder,
    this.onViewPdf,
  });

  final PathologyOrder order;
  final VoidCallback onOpenOrder;
  final VoidCallback? onViewPdf;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final upper = order.overallStatus.toUpperCase();

    return CareSyncCard(
      backgroundColor:
          order.hasAbnormal ? AppColors.dangerSurface : AppColors.white,
      borderColor:
          order.hasAbnormal ? const Color(0xFFEDC2BC) : AppColors.border,
      onTap: onOpenOrder,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(order.patientName, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      <String>[
                        'Order #${order.id}',
                        if (order.patientPhone != null)
                          AppFormatters.maskPhone(order.patientPhone),
                        if (order.doctorName != null) order.doctorName!,
                      ].join(' · '),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              AppStatusBadge(
                label: upper,
                tone: _statusTone(upper),
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: <Widget>[
              if (order.hasAbnormal)
                const AppStatusBadge(
                  label: 'ABNORMAL VALUE',
                  tone: StatusBadgeTone.danger,
                  showDot: true,
                ),
              if (order.hasReportPdf)
                const AppStatusBadge(
                  label: 'PDF Ready',
                  tone: StatusBadgeTone.success,
                ),
              ...order.tests.map(
                (t) => AppStatusBadge(
                  label: t.urgency == 'URGENT'
                      ? '${t.testName} · URGENT'
                      : t.testName,
                  tone: t.isAbnormal
                      ? StatusBadgeTone.danger
                      : t.urgency == 'URGENT'
                          ? StatusBadgeTone.terracotta
                          : StatusBadgeTone.neutral,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: CareSyncButton(
                  label: upper == 'COMPLETED'
                      ? 'Inspect Results'
                      : 'Update Sample & Results',
                  icon: LucideIcons.clipboardEdit,
                  variant: upper == 'COMPLETED'
                      ? CareSyncButtonVariant.outline
                      : CareSyncButtonVariant.primary,
                  onPressed: onOpenOrder,
                ),
              ),
              if (onViewPdf != null) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                CareSyncButton(
                  label: 'PDF',
                  icon: Icons.picture_as_pdf_outlined,
                  variant: CareSyncButtonVariant.outline,
                  expanded: false,
                  onPressed: onViewPdf,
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
      case 'COMPLETED':
        return StatusBadgeTone.success;
      case 'COLLECTED':
        return StatusBadgeTone.champagne;
      default:
        return StatusBadgeTone.forest;
    }
  }
}
