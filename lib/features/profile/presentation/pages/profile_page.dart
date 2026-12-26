import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/utils/formatters.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/confirmation_sheet.dart';
import 'package:caresync_staff/core/widgets/error_state_view.dart';
import 'package:caresync_staff/core/widgets/loading_shimmer_list.dart';
import 'package:caresync_staff/core/widgets/section_header.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_cubit.dart';
import 'package:caresync_staff/features/profile/presentation/bloc/clinic_context_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Verified Staff Profile, Clinic Configuration Summary, and Security Controls.
class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await ConfirmationSheet.show(
      context,
      title: 'Sign Out of CareSync Staff?',
      description:
          'You will be signed out and your session cleared from this device.',
      confirmLabel: 'Sign Out',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final clinicState = context.watch<ClinicContextCubit>().state;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Staff Profile'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh clinic details',
            onPressed: () => context.read<ClinicContextCubit>().loadClinic(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: RefreshIndicator(
        color: AppColors.deepMineral,
        onRefresh: () => context.read<ClinicContextCubit>().loadClinic(),
        child: ListView(
          padding: AppSpacing.screenPadding,
          children: <Widget>[
            if (user != null) ...<Widget>[
              CareSyncCard(
                backgroundColor: AppColors.deepMineral,
                borderColor: AppColors.deepMineral,
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        CircleAvatar(
                          radius: 24,
                          backgroundColor: AppColors.champagne,
                          child: Text(
                            user.name.isNotEmpty
                                ? user.name.substring(0, 1).toUpperCase()
                                : 'S',
                            style: textTheme.headlineSmall?.copyWith(
                              color: AppColors.deepMineral,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                user.name,
                                style: textTheme.headlineSmall?.copyWith(
                                  color: AppColors.white,
                                ),
                              ),
                              Text(
                                user.email,
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.warmIvory.withValues(
                                    alpha: 0.8,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        AppStatusBadge(
                          label: user.role.displayLabel,
                          tone: StatusBadgeTone.champagne,
                          showDot: true,
                        ),
                        if (user.specialization != null)
                          AppStatusBadge(
                            label: user.specialization!,
                            tone: StatusBadgeTone.forest,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
            ],
            const SectionHeader(
              title: 'Assigned Clinic',
              subtitle: 'Your clinic details and consultation hours',
            ),
            const SizedBox(height: AppSpacing.sm),
            if (clinicState.status == ClinicContextStatus.loading &&
                clinicState.clinic == null)
              const LoadingShimmerList(itemCount: 1, itemHeight: 140)
            else if (clinicState.status == ClinicContextStatus.error &&
                clinicState.clinic == null)
              ErrorStateView(
                message:
                    clinicState.errorMessage ?? 'Unable to load clinic details.',
                onRetry: () => context.read<ClinicContextCubit>().loadClinic(),
              )
            else
              CareSyncCard(
                child: Column(
                  children: <Widget>[
                    _InfoRow(
                      icon: LucideIcons.building2,
                      label: 'Clinic Name',
                      value: clinicState.clinic?.name ?? 'CareSync Clinic',
                    ),
                    if (clinicState.clinic?.address != null)
                      _InfoRow(
                        icon: LucideIcons.mapPin,
                        label: 'Address',
                        value: clinicState.clinic!.address!,
                      ),
                    if (clinicState.clinic?.phone != null)
                      _InfoRow(
                        icon: LucideIcons.phone,
                        label: 'Phone',
                        value: clinicState.clinic!.phone!,
                      ),
                    if (clinicState.clinic?.formattedHours != null)
                      _InfoRow(
                        icon: LucideIcons.clock,
                        label: 'Working Hours',
                        value: clinicState.clinic!.formattedHours!,
                      ),
                    if (clinicState.clinic?.defaultConsultationFee != null)
                      _InfoRow(
                        icon: LucideIcons.indianRupee,
                        label: 'Consultation Fee',
                        value: AppFormatters.formatInr(
                          clinicState.clinic!.defaultConsultationFee,
                        ),
                      ),
                    if (clinicState.clinic?.avgConsultationMinutes != null)
                      _InfoRow(
                        icon: LucideIcons.timer,
                        label: 'Avg Visit Pace',
                        value:
                            '${clinicState.clinic!.avgConsultationMinutes} min',
                      ),
                  ],
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            const SectionHeader(
              title: 'Account & Security',
              subtitle: 'Session protection and clinic alerts',
            ),
            const SizedBox(height: AppSpacing.sm),
            const CareSyncCard(
              child: Column(
                children: <Widget>[
                  _InfoRow(
                    icon: LucideIcons.shieldCheck,
                    label: 'Credential Storage',
                    value: 'Encrypted on this device',
                  ),
                  _InfoRow(
                    icon: LucideIcons.refreshCw,
                    label: 'Session Protection',
                    value: 'Automatic session renewal active',
                  ),
                  _InfoRow(
                    icon: LucideIcons.bellRing,
                    label: 'Clinic Alerts',
                    value: 'In-app live alerts active',
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            CareSyncButton(
              label: 'Sign Out',
              icon: Icons.logout_rounded,
              variant: CareSyncButtonVariant.danger,
              onPressed: () => _confirmSignOut(context),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 16, color: AppColors.forest),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: textTheme.bodySmall?.copyWith(color: AppColors.secondaryText),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
