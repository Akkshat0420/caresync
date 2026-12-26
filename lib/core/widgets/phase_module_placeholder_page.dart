import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_scaffold.dart';
import 'package:caresync_staff/core/widgets/confirmation_sheet.dart';
import 'package:caresync_staff/core/widgets/empty_state_view.dart';
import 'package:caresync_staff/core/widgets/staff_workspace_banner.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_event.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Role-verified workspace shell prior to Phase 4-6 operational workflows.
class PhaseModulePlaceholderPage extends StatelessWidget {
  const PhaseModulePlaceholderPage({
    super.key,
    required this.title,
    required this.description,
    required this.phaseLabel,
    this.icon = Icons.construction_rounded,
  });

  final String title;
  final String description;
  final String phaseLabel;
  final IconData icon;

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await ConfirmationSheet.show(
      context,
      title: 'Sign Out of CareSync Staff?',
      description:
          'Your encrypted session tokens on this device will be revoked immediately.',
      confirmLabel: 'Sign Out',
      isDestructive: true,
    );
    if (confirmed && context.mounted) {
      context.read<AuthBloc>().add(const AuthLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AuthBloc>().state;
    final user = state is AuthAuthenticated ? state.user : null;

    return CareSyncScaffold(
      title: title,
      showBackButton: false,
      actions: <Widget>[
        if (user != null)
          IconButton(
            tooltip: 'Sign Out',
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout_rounded),
          ),
      ],
      body: ListView(
        padding: AppSpacing.screenPadding,
        children: <Widget>[
          if (user != null) ...<Widget>[
            StaffWorkspaceBanner(user: user),
            const SizedBox(height: AppSpacing.md),
          ],
          EmptyStateView(
            icon: icon,
            title: '$title — $phaseLabel',
            message: description,
          ),
          if (user != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            CareSyncButton(
              label: 'Sign Out',
              icon: Icons.logout_rounded,
              variant: CareSyncButtonVariant.outline,
              onPressed: () => _confirmLogout(context),
            ),
          ],
        ],
      ),
    );
  }
}
