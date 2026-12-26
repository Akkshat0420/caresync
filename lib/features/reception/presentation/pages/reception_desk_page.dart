import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/confirmation_sheet.dart';
import 'package:caresync_staff/core/widgets/empty_state_view.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/loading_shimmer_list.dart';
import 'package:caresync_staff/core/widgets/section_header.dart';
import 'package:caresync_staff/core/widgets/staff_workspace_banner.dart';
import 'package:caresync_staff/core/widgets/stat_summary_tile.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:caresync_staff/features/reception/domain/entities/reception_models.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_cubit.dart';
import 'package:caresync_staff/features/reception/presentation/bloc/reception_dashboard_state.dart';
import 'package:caresync_staff/features/reception/presentation/widgets/book_appointment_sheet.dart';
import 'package:caresync_staff/features/reception/presentation/widgets/collect_payment_sheet.dart';
import 'package:caresync_staff/features/reception/presentation/widgets/qr_checkin_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Front-desk Reception Desk workspace for `RECEPTIONIST` staff:
/// Appointment scheduling, live queue monitoring, arrival check-in, and UPI/cash billing.
class ReceptionDeskPage extends StatefulWidget {
  const ReceptionDeskPage({super.key});

  @override
  State<ReceptionDeskPage> createState() => _ReceptionDeskPageState();
}

class _ReceptionDeskPageState extends State<ReceptionDeskPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController = TabController(length: 3, vsync: this);
  final TextEditingController _searchCtrl = TextEditingController();

  static const List<String> _appointmentFilters = <String>[
    'ALL',
    'BOOKED',
    'ARRIVED',
    'IN_CONSULTATION',
    'COMPLETED',
    'CANCELLED',
  ];

  static const List<String> _paymentFilters = <String>[
    'ALL',
    'PAID',
    'PENDING',
    'FAILED',
  ];

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate(
    BuildContext context,
    ReceptionDashboardState state,
  ) async {
    final initial =
        DateTime.tryParse(state.selectedDate) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 90)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
    );
    if (picked != null && context.mounted) {
      await context
          .read<ReceptionDashboardCubit>()
          .setDate(AppFormatters.formatDateIso(picked));
    }
  }

  Future<void> _confirmCancel(
    BuildContext context,
    ReceptionAppointment appt,
  ) async {
    final confirmed = await ConfirmationSheet.show(
      context,
      title: 'Cancel Appointment?',
      description:
          'Cancels ${appt.patientName}\'s ${appt.slotTime ?? ''} visit and frees the slot.',
      confirmLabel: 'Cancel Visit',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      await context
          .read<ReceptionDashboardCubit>()
          .cancelAppointment(appt.id);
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
        title: const Text('Reception Desk'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh reception workspace',
            onPressed: () =>
                context.read<ReceptionDashboardCubit>().loadDashboard(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: BlocConsumer<ReceptionDashboardCubit, ReceptionDashboardState>(
        listener: (context, state) {
          final msg = state.actionMessage ?? state.actionError;
          if (msg != null && msg.isNotEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(msg),
                backgroundColor: state.actionError != null
                    ? AppColors.danger
                    : AppColors.deepMineral,
              ),
            );
            context.read<ReceptionDashboardCubit>().clearFeedback();
          }
        },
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
                      subtitle: 'Appointments, Live Queue & Front-Desk Billing',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: StatSummaryTile(
                            label: 'Appointments',
                            value: '${state.appointments.length}',
                            icon: LucideIcons.calendarClock,
                            tone: StatTileTone.mineral,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: StatSummaryTile(
                            label: 'Active Queue',
                            value: '${state.liveQueue?.waitingCount ?? state.bookedOrArrivedCount}',
                            icon: LucideIcons.users,
                            tone: StatTileTone.sand,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: StatSummaryTile(
                            label: 'Paid Bills',
                            value: '${state.paidTransactionsCount}',
                            icon: LucideIcons.indianRupee,
                            tone: StatTileTone.white,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: CareSyncButton(
                            label: 'Book Appointment',
                            icon: LucideIcons.calendarPlus,
                            onPressed: () => BookAppointmentSheet.show(
                              context,
                              doctors: state.activeDoctors,
                              initialDate: state.selectedDate,
                              initialDoctorId: state.selectedDoctorId,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: CareSyncButton(
                            label: 'QR Check-In',
                            icon: LucideIcons.qrCode,
                            variant: CareSyncButtonVariant.secondary,
                            onPressed: () => QrCheckInSheet.show(
                              context,
                              initialDate: state.selectedDate,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(AppRadii.md),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: TabBar(
                        controller: _tabController,
                        labelColor: AppColors.deepMineral,
                        unselectedLabelColor: AppColors.secondaryText,
                        indicatorColor: AppColors.deepMineral,
                        tabs: const <Tab>[
                          Tab(text: 'Appointments'),
                          Tab(text: 'Live Queue'),
                          Tab(text: 'Billing & QR'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: <Widget>[
                    _buildAppointmentsTab(context, state),
                    _buildLiveQueueTab(context, state),
                    _buildBillingTab(context, state),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildAppointmentsTab(
    BuildContext context,
    ReceptionDashboardState state,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.deepMineral,
      onRefresh: () => context.read<ReceptionDashboardCubit>().loadDashboard(),
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (q) => context
                      .read<ReceptionDashboardCubit>()
                      .setSearchQuery(q),
                  decoration: const InputDecoration(
                    hintText: 'Search patient, phone, or token…',
                    prefixIcon: Icon(Icons.search_rounded, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              OutlinedButton.icon(
                onPressed: () => _pickDate(context, state),
                icon: const Icon(LucideIcons.calendar, size: 16),
                label: Text(state.selectedDate),
              ),
            ],
          ),
          if (state.activeDoctors.isNotEmpty) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              initialValue: state.selectedDoctorId ?? '',
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Doctor Filter',
              ),
              items: <DropdownMenuItem<String>>[
                const DropdownMenuItem<String>(
                  value: '',
                  child: Text('All Clinic Doctors'),
                ),
                ...state.activeDoctors.map(
                  (d) => DropdownMenuItem<String>(
                    value: d.id,
                    child: Text(d.name, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (val) => context
                  .read<ReceptionDashboardCubit>()
                  .selectDoctor(val == null || val.isEmpty ? null : val),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _appointmentFilters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _appointmentFilters[index];
                final selected = state.statusFilter == filter;
                return ChoiceChip(
                  label: Text(filter.replaceAll('_', ' ')),
                  selected: selected,
                  selectedColor: AppColors.deepMineral,
                  backgroundColor: AppColors.white,
                  side: const BorderSide(color: AppColors.border),
                  labelStyle: textTheme.labelMedium?.copyWith(
                    color: selected ? AppColors.white : AppColors.charcoal,
                  ),
                  onSelected: (_) => context
                      .read<ReceptionDashboardCubit>()
                      .setStatusFilter(filter),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.status == ReceptionDashboardStatus.loading &&
              state.appointments.isEmpty)
            const LoadingShimmerList(itemCount: 3, itemHeight: 112)
          else if (state.status == ReceptionDashboardStatus.error &&
              state.appointments.isEmpty)
            ErrorStateView(
              title: 'Appointments unavailable',
              message: state.errorMessage ?? 'Unable to load clinic roster.',
              onRetry: () =>
                  context.read<ReceptionDashboardCubit>().loadDashboard(),
            )
          else if (state.filteredAppointments.isEmpty)
            EmptyStateView(
              icon: LucideIcons.calendarX2,
              title: 'No appointments found',
              message:
                  'Try adjusting your date or status filter, or book a walk-in visit.',
              actionLabel: 'Book Appointment',
              onAction: () => BookAppointmentSheet.show(
                context,
                doctors: state.activeDoctors,
                initialDate: state.selectedDate,
                initialDoctorId: state.selectedDoctorId,
              ),
            )
          else
            ...state.filteredAppointments.map(
              (appt) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: _ReceptionAppointmentCard(
                  appointment: appt,
                  onCheckIn: appt.canCheckIn
                      ? () => QrCheckInSheet.show(
                            context,
                            appointment: appt,
                            initialDate: state.selectedDate,
                          )
                      : null,
                  onCollectPayment: () => CollectPaymentSheet.show(
                    context,
                    appointment: appt,
                  ),
                  onCancel: appt.canCancel
                      ? () => _confirmCancel(context, appt)
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildLiveQueueTab(
    BuildContext context,
    ReceptionDashboardState state,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final snapshot = state.liveQueue;

    return RefreshIndicator(
      color: AppColors.deepMineral,
      onRefresh: () => context.read<ReceptionDashboardCubit>().loadDashboard(),
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: <Widget>[
          const SectionHeader(
            title: 'Live Smart Queue',
            subtitle: 'Real-time token progress and estimated waiting time',
          ),
          const SizedBox(height: AppSpacing.sm),
          if (state.activeDoctors.isNotEmpty) ...<Widget>[
            DropdownButtonFormField<String>(
              initialValue: state.selectedDoctorId ?? state.activeDoctors.first.id,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Monitoring Doctor'),
              items: state.activeDoctors
                  .map(
                    (d) => DropdownMenuItem<String>(
                      value: d.id,
                      child: Text(d.name, overflow: TextOverflow.ellipsis),
                    ),
                  )
                  .toList(),
              onChanged: (val) =>
                  context.read<ReceptionDashboardCubit>().selectDoctor(val),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (snapshot == null)
            const EmptyStateView(
              icon: LucideIcons.clock,
              title: 'Queue snapshot unavailable',
              message: 'Select a doctor or pull down to refresh live wait times.',
            )
          else ...<Widget>[
            CareSyncCard(
              backgroundColor: AppColors.sandSurface,
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Current Token', style: textTheme.labelSmall),
                        const SizedBox(height: 2),
                        Text(
                          snapshot.currentToken != null
                              ? '#${snapshot.currentToken}'
                              : '—',
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.deepMineral,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Waiting', style: textTheme.labelSmall),
                        const SizedBox(height: 2),
                        Text(
                          '${snapshot.waitingCount}',
                          style: textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Est. Wait', style: textTheme.labelSmall),
                        const SizedBox(height: 2),
                        Text(
                          snapshot.estimatedWaitMinutes != null
                              ? '~${snapshot.estimatedWaitMinutes}m'
                              : '—',
                          style: textTheme.headlineMedium?.copyWith(
                            color: AppColors.terracotta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (snapshot.entries.isEmpty)
              const EmptyStateView(
                icon: LucideIcons.userCheck,
                title: 'Queue is currently clear',
                message: 'Checked-in patients for this doctor will appear here.',
              )
            else
              ...snapshot.entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: CareSyncCard(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Row(
                      children: <Widget>[
                        Container(
                          width: 40,
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: AppColors.sandSurface,
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: Text(
                            '#${entry.tokenNumber ?? '—'}',
                            style: textTheme.labelLarge?.copyWith(
                              color: AppColors.deepMineral,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                entry.patientName,
                                style: textTheme.titleSmall,
                              ),
                              Text(
                                '${entry.slotTime ?? 'Walk-in'}${entry.patientPhone != null ? " · ${AppFormatters.maskPhone(entry.patientPhone)}" : ""}',
                                style: textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        AppStatusBadge(
                          label: entry.status,
                          tone: entry.status.toUpperCase() == 'IN_CONSULTATION'
                              ? StatusBadgeTone.forest
                              : StatusBadgeTone.champagne,
                          showDot: true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildBillingTab(
    BuildContext context,
    ReceptionDashboardState state,
  ) {
    final textTheme = Theme.of(context).textTheme;

    return RefreshIndicator(
      color: AppColors.deepMineral,
      onRefresh: () => context.read<ReceptionDashboardCubit>().loadDashboard(),
      child: ListView(
        padding: AppSpacing.screenPadding,
        children: <Widget>[
          SectionHeader(
            title: 'Clinic Billing & UPI',
            subtitle: 'Collect consultation, lab, or pharmacy payments',
            actionLabel: '+ Collect Payment',
            onActionTap: () => CollectPaymentSheet.show(context),
          ),
          const SizedBox(height: AppSpacing.sm),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _paymentFilters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final filter = _paymentFilters[index];
                final selected = state.paymentStatusFilter == filter;
                return ChoiceChip(
                  label: Text(filter),
                  selected: selected,
                  selectedColor: AppColors.deepMineral,
                  backgroundColor: AppColors.white,
                  side: const BorderSide(color: AppColors.border),
                  labelStyle: textTheme.labelMedium?.copyWith(
                    color: selected ? AppColors.white : AppColors.charcoal,
                  ),
                  onSelected: (_) => context
                      .read<ReceptionDashboardCubit>()
                      .setPaymentStatusFilter(filter),
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (state.filteredTransactions.isEmpty)
            EmptyStateView(
              icon: LucideIcons.receipt,
              title: 'No transactions yet',
              message: 'Record cash, card, or dynamic UPI QR payments here.',
              actionLabel: 'Collect Payment',
              onAction: () => CollectPaymentSheet.show(context),
            )
          else
            ...state.filteredTransactions.map(
              (tx) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                child: _TransactionCard(tx: tx),
              ),
            ),
        ],
      ),
    );
  }
}

class _ReceptionAppointmentCard extends StatelessWidget {
  const _ReceptionAppointmentCard({
    required this.appointment,
    required this.onCollectPayment,
    this.onCheckIn,
    this.onCancel,
  });

  final ReceptionAppointment appointment;
  final VoidCallback? onCheckIn;
  final VoidCallback onCollectPayment;
  final VoidCallback? onCancel;

  static StatusBadgeTone _tone(String status) {
    switch (status.toUpperCase()) {
      case 'COMPLETED':
        return StatusBadgeTone.success;
      case 'IN_CONSULTATION':
      case 'ARRIVED':
        return StatusBadgeTone.forest;
      case 'CANCELLED':
      case 'NO_SHOW':
        return StatusBadgeTone.danger;
      default:
        return StatusBadgeTone.champagne;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CareSyncCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              if (appointment.tokenNumber != null) ...<Widget>[
                AppStatusBadge(
                  label: '#${appointment.tokenNumber}',
                  tone: StatusBadgeTone.champagne,
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  appointment.patientName,
                  style: textTheme.titleMedium,
                ),
              ),
              AppStatusBadge(
                label: appointment.status,
                tone: _tone(appointment.status),
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: <Widget>[
              if (appointment.slotTime != null)
                Text(
                  'Slot: ${appointment.slotTime}',
                  style: textTheme.bodySmall,
                ),
              if (appointment.doctorName != null)
                Text(
                  appointment.doctorName!,
                  style: textTheme.bodySmall,
                ),
              if (appointment.patientPhone != null)
                Text(
                  AppFormatters.maskPhone(appointment.patientPhone),
                  style: textTheme.bodySmall,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: <Widget>[
              if (onCheckIn != null)
                OutlinedButton.icon(
                  onPressed: onCheckIn,
                  icon: const Icon(LucideIcons.qrCode, size: 15),
                  label: const Text('Check In'),
                ),
              OutlinedButton.icon(
                onPressed: onCollectPayment,
                icon: const Icon(LucideIcons.indianRupee, size: 15),
                label: const Text('Collect Pay'),
              ),
              if (onCancel != null)
                TextButton.icon(
                  onPressed: onCancel,
                  icon: const Icon(
                    Icons.cancel_outlined,
                    size: 16,
                    color: AppColors.danger,
                  ),
                  label: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.danger),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.tx});

  final BillingTransactionItem tx;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final upperStatus = tx.paymentStatus.toUpperCase();

    return CareSyncCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tx.patientName ?? 'Clinic Transaction',
                  style: textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${tx.referenceType}${tx.paymentMethod != null ? " · ${tx.paymentMethod}" : ""}'
                  '${tx.patientPhone != null ? " · ${AppFormatters.maskPhone(tx.patientPhone)}" : ""}',
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                AppFormatters.formatInr(tx.amount),
                style: textTheme.titleMedium?.copyWith(
                  color: AppColors.deepMineral,
                ),
              ),
              const SizedBox(height: 4),
              AppStatusBadge(
                label: upperStatus,
                tone: upperStatus == 'PAID'
                    ? StatusBadgeTone.success
                    : upperStatus == 'FAILED'
                        ? StatusBadgeTone.danger
                        : StatusBadgeTone.champagne,
                showDot: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
