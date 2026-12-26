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
import 'package:caresync_staff/features/pharmacy/domain/entities/pharmacy_models.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_cubit.dart';
import 'package:caresync_staff/features/pharmacy/presentation/bloc/pharmacy_dashboard_state.dart';
import 'package:caresync_staff/features/pharmacy/presentation/widgets/save_inventory_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Pharmacy Desk dashboard for `PHARMACIST` staff (`GET /api/v1/pharmacy/orders` & `/inventory`).
class PharmacyDeskPage extends StatefulWidget {
  const PharmacyDeskPage({super.key});

  @override
  State<PharmacyDeskPage> createState() => _PharmacyDeskPageState();
}

class _PharmacyDeskPageState extends State<PharmacyDeskPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 2, vsync: this);
  final TextEditingController _orderSearchCtrl = TextEditingController();
  final TextEditingController _inventorySearchCtrl = TextEditingController();

  @override
  void dispose() {
    _tabController.dispose();
    _orderSearchCtrl.dispose();
    _inventorySearchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openOrder(BuildContext context, PharmacyOrder order) async {
    await context.push(
      AppRoutes.pharmacyOrder(order.id),
      extra: order,
    );
    if (context.mounted) {
      await context.read<PharmacyDashboardCubit>().loadDashboard();
    }
  }

  Future<void> _openInventorySheet(
    BuildContext context, [
    MedicineInventoryItem? existing,
  ]) async {
    final cubit = context.read<PharmacyDashboardCubit>();
    final saved = await SaveInventorySheet.show(
      context,
      existingItem: existing,
      onSubmit: cubit.saveInventoryItem,
    );
    if (saved && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Medicine stock updated.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Pharmacy Desk'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh pharmacy data',
            onPressed: () =>
                context.read<PharmacyDashboardCubit>().loadDashboard(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: BlocBuilder<PharmacyDashboardCubit, PharmacyDashboardState>(
        builder: (context, state) {
          if (user == null) {
            return const SizedBox.shrink();
          }

          return Column(
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                child: Column(
                  children: <Widget>[
                    StaffWorkspaceBanner(
                      user: user,
                      subtitle: 'Prescriptions, Inventory & GST Billing',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: StatSummaryTile(
                            label: 'Pending Rx',
                            value: '${state.pendingCount}',
                            icon: LucideIcons.clipboardList,
                            tone: StatTileTone.mineral,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: StatSummaryTile(
                            label: 'Dispensed',
                            value: '${state.dispensedCount}',
                            icon: LucideIcons.checkCircle2,
                            tone: StatTileTone.sage,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: StatSummaryTile(
                            label: 'Low Stock',
                            value: '${state.lowStockCount}',
                            icon: Icons.warning_amber_rounded,
                            tone: state.lowStockCount > 0
                                ? StatTileTone.terracotta
                                : StatTileTone.sand,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Container(
                color: AppColors.white,
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColors.deepMineral,
                  unselectedLabelColor: AppColors.secondaryText,
                  indicatorColor: AppColors.deepMineral,
                  tabs: <Tab>[
                    Tab(text: 'Orders (${state.orders.length})'),
                    Tab(text: 'Inventory (${state.inventory.length})'),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: <Widget>[
                    _buildOrdersTab(context, state),
                    _buildInventoryTab(context, state),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildOrdersTab(BuildContext context, PharmacyDashboardState state) {
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.deepMineral,
      onRefresh: () => context.read<PharmacyDashboardCubit>().loadDashboard(),
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: <Widget>[
          if (state.actionError != null) ...<Widget>[
            ErrorStateView(title: 'Action failed', message: state.actionError!),
            const SizedBox(height: AppSpacing.md),
          ],
          TextField(
            controller: _orderSearchCtrl,
            onChanged: (q) =>
                context.read<PharmacyDashboardCubit>().setOrderSearch(q),
            decoration: InputDecoration(
              hintText: 'Search patient, order ID, or medicine…',
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              suffixIcon: _orderSearchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _orderSearchCtrl.clear();
                        context
                            .read<PharmacyDashboardCubit>()
                            .setOrderSearch('');
                      },
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: PharmacyOrderFilter.values.map((filter) {
                final selected = state.orderFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(_orderFilterLabel(filter)),
                    selected: selected,
                    selectedColor: AppColors.deepMineral,
                    backgroundColor: AppColors.white,
                    side: const BorderSide(color: AppColors.border),
                    labelStyle: textTheme.labelMedium?.copyWith(
                      color: selected ? AppColors.white : AppColors.charcoal,
                    ),
                    onSelected: (_) => context
                        .read<PharmacyDashboardCubit>()
                        .setOrderFilter(filter),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.status == PharmacyDashboardStatus.loading &&
              state.orders.isEmpty)
            const LoadingShimmerList(itemCount: 3, itemHeight: 120)
          else if (state.status == PharmacyDashboardStatus.error &&
              state.orders.isEmpty)
            ErrorStateView(
              message:
                  state.errorMessage ?? 'Unable to load pharmacy orders.',
              onRetry: () =>
                  context.read<PharmacyDashboardCubit>().loadDashboard(),
            )
          else if (state.filteredOrders.isEmpty)
            EmptyStateView(
              icon: LucideIcons.pill,
              title: 'No matching pharmacy orders',
              message:
                  'Digital Parcha prescriptions routed from doctors will appear here for dispensing.',
              actionLabel: 'Refresh Orders',
              onAction: () =>
                  context.read<PharmacyDashboardCubit>().loadDashboard(),
            )
          else
            ...state.filteredOrders.map(
              (order) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _PharmacyOrderCard(
                  order: order,
                  onOpenOrder: () => _openOrder(context, order),
                  onViewBillPdf: () {
                    context.push(
                      AppRoutes.pdfViewer,
                      extra: PdfViewerArgs(
                        title: '${order.patientName} GST Bill',
                        endpointPath: ApiEndpoints.pharmacyBillPdf(order.id),
                      ),
                    );
                  },
                  onViewParchaPdf: () {
                    context.push(
                      AppRoutes.pdfViewer,
                      extra: PdfViewerArgs(
                        title: '${order.patientName} Dosage Parcha',
                        endpointPath: ApiEndpoints.pharmacyParchaPdf(order.id),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInventoryTab(
    BuildContext context,
    PharmacyDashboardState state,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.deepMineral,
      onRefresh: () => context.read<PharmacyDashboardCubit>().loadDashboard(),
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: <Widget>[
          SectionHeader(
            title: 'Medicine Inventory',
            subtitle: 'Tap any medicine to update batch or stock',
            actionLabel: '+ Add Stock',
            onActionTap: () => _openInventorySheet(context),
          ),
          const SizedBox(height: AppSpacing.xs),
          TextField(
            controller: _inventorySearchCtrl,
            onChanged: (q) => context
                .read<PharmacyDashboardCubit>()
                .setInventorySearchLocal(q),
            onSubmitted: (q) => context
                .read<PharmacyDashboardCubit>()
                .searchInventoryRemote(q),
            decoration: InputDecoration(
              hintText: 'Search medicine, generic, or batch…',
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              suffixIcon: IconButton(
                tooltip: 'Search pharmacy inventory',
                onPressed: () => context
                    .read<PharmacyDashboardCubit>()
                    .searchInventoryRemote(_inventorySearchCtrl.text),
                icon: const Icon(Icons.cloud_sync_outlined, size: 18),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.status == PharmacyDashboardStatus.loading &&
              state.inventory.isEmpty)
            const LoadingShimmerList(itemCount: 3, itemHeight: 96)
          else if (state.filteredInventory.isEmpty)
            EmptyStateView(
              icon: LucideIcons.packageSearch,
              title: 'No medicines in stock',
              message: 'Add medicine batches to track MRP, GST, and reorder levels.',
              actionLabel: 'Add Medicine Stock',
              onAction: () => _openInventorySheet(context),
            )
          else
            ...state.filteredInventory.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: CareSyncCard(
                  backgroundColor:
                      item.isLowStock ? const Color(0xFFFDF0EB) : AppColors.white,
                  borderColor: item.isLowStock
                      ? const Color(0xFFE9C4B6)
                      : AppColors.border,
                  onTap: () => _openInventorySheet(context, item),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(item.name, style: textTheme.titleMedium),
                                if (item.genericName != null)
                                  Text(
                                    item.genericName!,
                                    style: textTheme.bodySmall,
                                  ),
                              ],
                            ),
                          ),
                          AppStatusBadge(
                            label: 'Stock: ${item.stockQuantity}',
                            tone: item.isLowStock
                                ? StatusBadgeTone.terracotta
                                : StatusBadgeTone.success,
                            showDot: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          if (item.isLowStock)
                            AppStatusBadge(
                              label:
                                  'LOW STOCK (Min ${item.reorderLevel ?? 0})',
                              tone: StatusBadgeTone.danger,
                            ),
                          AppStatusBadge(
                            label: 'MRP ${AppFormatters.formatInr(item.mrp, includeDecimals: true)}',
                            tone: StatusBadgeTone.champagne,
                          ),
                          if (item.gstRate != null)
                            AppStatusBadge(label: 'GST ${item.gstRate}%'),
                          if (item.batchNumber != null)
                            AppStatusBadge(label: 'Batch ${item.batchNumber}'),
                          if (item.expiryDate != null)
                            AppStatusBadge(label: 'Exp ${item.expiryDate}'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _orderFilterLabel(PharmacyOrderFilter filter) {
    switch (filter) {
      case PharmacyOrderFilter.all:
        return 'All Orders';
      case PharmacyOrderFilter.pending:
        return 'Pending';
      case PharmacyOrderFilter.dispensed:
        return 'Dispensed';
      case PharmacyOrderFilter.cancelled:
        return 'Cancelled';
    }
  }
}

class _PharmacyOrderCard extends StatelessWidget {
  const _PharmacyOrderCard({
    required this.order,
    required this.onOpenOrder,
    required this.onViewBillPdf,
    required this.onViewParchaPdf,
  });

  final PharmacyOrder order;
  final VoidCallback onOpenOrder;
  final VoidCallback onViewBillPdf;
  final VoidCallback onViewParchaPdf;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final upper = order.status.toUpperCase();

    return CareSyncCard(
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
              if (order.totalAmount != null)
                AppStatusBadge(
                  label: AppFormatters.formatInr(
                    order.totalAmount,
                    includeDecimals: true,
                  ),
                  tone: StatusBadgeTone.champagne,
                ),
              if (order.paymentMethod != null)
                AppStatusBadge(label: order.paymentMethod!),
              ...order.items.take(3).map(
                    (i) => AppStatusBadge(
                      label: '${i.name} × ${i.quantity}',
                    ),
                  ),
              if (order.items.length > 3)
                AppStatusBadge(label: '+${order.items.length - 3} more'),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: CareSyncButton(
                  label: order.isPending ? 'Dispense & Bill' : 'Order Details',
                  icon: order.isPending
                      ? LucideIcons.packageCheck
                      : LucideIcons.fileText,
                  variant: order.isPending
                      ? CareSyncButtonVariant.primary
                      : CareSyncButtonVariant.outline,
                  onPressed: onOpenOrder,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              IconButton.outlined(
                tooltip: 'GST Bill PDF',
                onPressed: onViewBillPdf,
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
              ),
              const SizedBox(width: 4),
              IconButton.outlined(
                tooltip: 'Dosage Parcha PDF',
                onPressed: onViewParchaPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static StatusBadgeTone _statusTone(String status) {
    switch (status) {
      case 'DISPENSED':
        return StatusBadgeTone.success;
      case 'CANCELLED':
        return StatusBadgeTone.danger;
      default:
        return StatusBadgeTone.champagne;
    }
  }
}
