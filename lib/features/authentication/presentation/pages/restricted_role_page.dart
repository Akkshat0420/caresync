import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/app_status_badge.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:caresync_staff/core/widgets/caresync_scaffold.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Notice shown when an ADMIN or RECEPTIONIST signs in on the mobile staff app.
class RestrictedRolePage extends StatelessWidget {
  const RestrictedRolePage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final state = context.watch<AuthBloc>().state;
    final user = state is AuthRestrictedRole ? state.user : null;

    return CareSyncScaffold(
      title: 'Web Portal Role',
      showBackButton: false,
      body: Padding(
        padding: AppSpacing.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: CareSyncCard(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: AppColors.sandSurface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.desktop_windows_outlined,
                      color: AppColors.deepMineral,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (user != null) ...<Widget>[
                    AppStatusBadge(
                      label: '${user.name} · ${user.role.apiValue}',
                      tone: StatusBadgeTone.champagne,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Text(
                    'Use CareSync Web Portal',
                    style: textTheme.headlineSmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'Clinic Administrator workflows are available on the CareSync Web Portal. This mobile app supports Doctors, Lab Technicians, Pharmacists, and Receptionists.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: AppColors.secondaryText,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  CareSyncButton(
                    label: 'Sign Out & Switch Account',
                    icon: Icons.logout_rounded,
                    variant: CareSyncButtonVariant.primary,
                    onPressed: () {
                      context.read<AuthBloc>().add(const AuthLogoutRequested());
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
