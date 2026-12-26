import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_state.dart';
import 'package:caresync_staff/core/socket/realtime_sync_cubit.dart';
import 'package:caresync_staff/core/socket/realtime_sync_state.dart';
import 'package:caresync_staff/core/socket/socket_service.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/empty_state_view.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/loading_shimmer_list.dart';
import 'package:caresync_staff/core/widgets/section_header.dart';
import 'package:caresync_staff/core/widgets/stat_summary_tile.dart';
import 'package:caresync_staff/features/notifications/domain/entities/notification_log_entry.dart';
import 'package:caresync_staff/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:caresync_staff/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Operational Notification Center backed by `GET /api/v1/notifications/logs`
/// and live [RealtimeSyncCubit] change-detection & Socket.IO status.
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  RealtimeSyncCubit? _trySyncCubit(BuildContext context) {
    try {
      return context.read<RealtimeSyncCubit>();
    } catch (_) {
      return null;
    }
  }

  RealtimeSyncState? _trySyncState(BuildContext context) {
    try {
      return context.watch<RealtimeSyncCubit>().state;
    } catch (_) {
      return null;
    }
  }

  Future<void> _refreshAll(BuildContext context) async {
    await Future.wait(<Future<void>>[
      context.read<NotificationsCubit>().loadLogs(),
      if (_trySyncCubit(context) != null) _trySyncCubit(context)!.triggerSyncNow(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final connectivity = context.watch<ConnectivityCubit>().state;
    final syncState = _trySyncState(context);

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Notifications & Alerts'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh notifications',
            onPressed: () => _refreshAll(context),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          return RefreshIndicator(
            color: AppColors.deepMineral,
            onRefresh: () => _refreshAll(context),
            child: ListView(
              padding: AppSpacing.screenPadding,
              children: <Widget>[
                CareSyncCard(
                  backgroundColor: AppColors.sandSurface,
                  borderColor: const Color(0xFFDFCFAF),
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        connectivity.status == NetworkStatus.offline
                            ? LucideIcons.wifiOff
                            : LucideIcons.radio,
                        size: 18,
                        color: connectivity.status == NetworkStatus.offline
                            ? AppColors.terracotta
                            : AppColors.forest,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _syncDescription(
                            connectivity.status == NetworkStatus.offline,
                            syncState,
                          ),
                          style: textTheme.bodySmall?.copyWith(
                            color: AppColors.charcoal,
                          ),
                        ),
                      ),
                      if (syncState != null && !syncState.isSyncing)
                        TextButton(
                          onPressed: () =>
                              _trySyncCubit(context)?.triggerSyncNow(),
                          child: const Text('Refresh'),
                        ),
                    ],
                  ),
                ),
                if (syncState != null && syncState.alerts.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AppSpacing.md),
                  SectionHeader(
                    title: 'Recent Clinic Alerts',
                    subtitle: 'Updates for your clinical workspace',
                    actionLabel: syncState.unreadAlertCount > 0
                        ? 'Mark Read'
                        : null,
                    onActionTap: syncState.unreadAlertCount > 0
                        ? () => _trySyncCubit(context)?.markAlertsRead()
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  ...syncState.alerts.map(
                    (alert) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: CareSyncCard(
                        backgroundColor:
                            alert.kind == RealtimeEventKind.reportReady
                                ? AppColors.dangerSurface
                                : AppColors.white,
                        borderColor:
                            alert.kind == RealtimeEventKind.reportReady
                                ? const Color(0xFFEDC2BC)
                                : AppColors.border,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            AppStatusBadge(
                              label: _alertKindLabel(alert.kind),
                              tone: alert.kind == RealtimeEventKind.reportReady
                                  ? StatusBadgeTone.terracotta
                                  : StatusBadgeTone.forest,
                              showDot: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(alert.title, style: textTheme.titleSmall),
                                  const SizedBox(height: 2),
                                  Text(alert.detail, style: textTheme.bodySmall),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Patient Messages',
                        value: '${state.totalCount}',
                        tone: StatTileTone.mineral,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Delivered',
                        value: '${state.deliveredCount}',
                        tone: StatTileTone.white,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: StatSummaryTile(
                        label: 'Failed',
                        value: '${state.failedCount}',
                        tone: state.failedCount > 0
                            ? StatTileTone.terracotta
                            : StatTileTone.sand,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const SectionHeader(
                  title: 'Clinic Dispatch Logs',
                  subtitle: 'Recipient numbers masked for privacy',
                ),
                const SizedBox(height: AppSpacing.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: NotificationChannelFilter.values.map((filter) {
                      final selected = state.channelFilter == filter;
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
                              .read<NotificationsCubit>()
                              .setChannelFilter(filter),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                if (state.status == NotificationsStatus.loading &&
                    state.logs.isEmpty)
                  const LoadingShimmerList(itemCount: 4, itemHeight: 96)
                else if (state.status == NotificationsStatus.error &&
                    state.logs.isEmpty)
                  ErrorStateView(
                    message:
                        state.errorMessage ?? 'Failed to fetch notification logs.',
                    onRetry: () => context.read<NotificationsCubit>().loadLogs(),
                  )
                else if (state.filteredLogs.isEmpty)
                  EmptyStateView(
                    icon: LucideIcons.bellOff,
                    title: 'No notification logs found',
                    message:
                        'WhatsApp and SMS alerts triggered by bookings, reports, and follow-ups will appear here.',
                    actionLabel: 'Refresh',
                    onAction: () =>
                        context.read<NotificationsCubit>().loadLogs(),
                  )
                else
                  ...state.filteredLogs.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                      child: _NotificationLogCard(entry: entry),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _syncDescription(bool isOffline, RealtimeSyncState? syncState) {
    if (isOffline) {
      return 'You are offline — automatic clinic updates will resume once reconnected.';
    }
    if (syncState == null) {
      return 'Clinic updates are up to date.';
    }
    switch (syncState.socketStatus) {
      case SocketConnectionStatus.connected:
        return 'Live clinic updates connected and active.';
      case SocketConnectionStatus.reconnecting:
        return 'Reconnecting live updates — automatic refresh keeping records current.';
      case SocketConnectionStatus.connecting:
        return 'Connecting to live clinic updates…';
      case SocketConnectionStatus.unconfigured:
      case SocketConnectionStatus.disconnected:
        return 'Auto-refresh is active every 25 seconds to keep queues and orders up to date.';
    }
  }

  static String _alertKindLabel(RealtimeEventKind kind) {
    switch (kind) {
      case RealtimeEventKind.newOrder:
        return 'New Order';
      case RealtimeEventKind.newPrescription:
        return 'New Rx';
      case RealtimeEventKind.labStatusUpdate:
        return 'Lab Update';
      case RealtimeEventKind.queueUpdate:
        return 'Queue';
      case RealtimeEventKind.reportReady:
        return 'Lab Ready';
    }
  }

  static String _filterLabel(NotificationChannelFilter filter) {
    switch (filter) {
      case NotificationChannelFilter.all:
        return 'All Channels';
      case NotificationChannelFilter.whatsapp:
        return 'WhatsApp';
      case NotificationChannelFilter.sms:
        return 'SMS';
    }
  }
}

class _NotificationLogCard extends StatelessWidget {
  const _NotificationLogCard({required this.entry});

  final NotificationLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final tone = entry.isFailed
        ? StatusBadgeTone.danger
        : entry.isDelivered
            ? StatusBadgeTone.success
            : StatusBadgeTone.warning;

    return CareSyncCard(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              AppStatusBadge(
                label: entry.channel.toUpperCase(),
                tone: StatusBadgeTone.forest,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  entry.templateName,
                  style: textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              AppStatusBadge(
                label: entry.status.toUpperCase(),
                tone: tone,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: <Widget>[
              const Icon(
                LucideIcons.phone,
                size: 14,
                color: AppColors.secondaryText,
              ),
              const SizedBox(width: 6),
              Text(
                entry.maskedRecipient,
                style: textTheme.bodySmall?.copyWith(color: AppColors.charcoal),
              ),
              if (entry.attemptsMade != null) ...<Widget>[
                const Spacer(),
                Text(
                  'Attempts: ${entry.attemptsMade}',
                  style: textTheme.labelSmall,
                ),
              ],
            ],
          ),
          if (entry.errorMessage != null) ...<Widget>[
            const SizedBox(height: 6),
            Text(
              entry.errorMessage!,
              style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
            ),
          ],
        ],
      ),
    );
  }
}
