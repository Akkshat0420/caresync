import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/network/connectivity_cubit.dart';
import 'package:caresync_staff/core/network/connectivity_state.dart';
import 'package:caresync_staff/core/socket/realtime_sync_cubit.dart';
import 'package:caresync_staff/core/socket/realtime_sync_state.dart';
import 'package:caresync_staff/core/socket/socket_service.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/features/authentication/domain/entities/staff_user.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Shared Mineral Forest executive banner displaying staff identity, clinic context, and sync mode.
class StaffWorkspaceBanner extends StatelessWidget {
  const StaffWorkspaceBanner({
    super.key,
    required this.user,
    this.subtitle,
  });

  final StaffUser user;
  final String? subtitle;

  RealtimeSyncState? _trySyncState(BuildContext context) {
    try {
      return context.watch<RealtimeSyncCubit>().state;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final clinicState = context.watch<ClinicContextCubit>().state;
    final connectivity = context.watch<ConnectivityCubit>().state;
    final syncState = _trySyncState(context);

    final clinicName = clinicState.clinic?.name ?? 'CareSync Clinic';
    final isOffline = connectivity.status == NetworkStatus.offline;

    final syncBadge = _resolveSyncBadge(isOffline, syncState);

    return CareSyncCard(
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
                label: clinicName,
                tone: StatusBadgeTone.champagne,
              ),
              AppStatusBadge(
                label: user.role.displayLabel,
                tone: StatusBadgeTone.forest,
              ),
              if (user.specialization != null)
                AppStatusBadge(
                  label: user.specialization!,
                  tone: StatusBadgeTone.neutral,
                ),
              AppStatusBadge(
                label: syncBadge.label,
                tone: syncBadge.tone,
                showDot: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${AppFormatters.istGreeting()}, ${user.name}',
            style: textTheme.headlineMedium?.copyWith(color: AppColors.white),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle ?? user.email,
            style: textTheme.bodySmall?.copyWith(
              color: AppColors.warmIvory.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  static ({String label, StatusBadgeTone tone}) _resolveSyncBadge(
    bool isOffline,
    RealtimeSyncState? syncState,
  ) {
    if (isOffline) {
      return (label: 'Offline', tone: StatusBadgeTone.danger);
    }
    if (syncState == null) {
      return (label: 'Up to Date', tone: StatusBadgeTone.success);
    }
    if (syncState.isSyncing) {
      return (label: 'Refreshing…', tone: StatusBadgeTone.champagne);
    }
    switch (syncState.socketStatus) {
      case SocketConnectionStatus.connected:
        return (label: 'Live Updates', tone: StatusBadgeTone.success);
      case SocketConnectionStatus.connecting:
        return (label: 'Connecting', tone: StatusBadgeTone.champagne);
      case SocketConnectionStatus.reconnecting:
        return (label: 'Reconnecting', tone: StatusBadgeTone.warning);
      case SocketConnectionStatus.unconfigured:
      case SocketConnectionStatus.disconnected:
        return (label: 'Auto-Refresh', tone: StatusBadgeTone.champagne);
    }
  }
}
