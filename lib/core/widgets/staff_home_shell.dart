import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/core/auth/staff_role.dart';
import 'package:caresync_staff/core/socket/realtime_sync_cubit.dart';
import 'package:caresync_staff/core/widgets/offline_banner.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_bloc.dart';
import 'package:caresync_staff/features/authentication/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';

/// Persistent role-aware bottom navigation shell shared across Doctor, Lab, and Pharmacy.
class StaffHomeShell extends StatelessWidget {
  const StaffHomeShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  int _tryUnreadAlerts(BuildContext context) {
    try {
      return context.watch<RealtimeSyncCubit>().state.unreadAlertCount;
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;
    final role = authState is AuthAuthenticated ? authState.user.role : null;
    final unreadAlerts = _tryUnreadAlerts(context);

    final workspaceMeta = _workspaceTabFor(role);

    return Scaffold(
      backgroundColor: AppColors.warmIvory,
      body: Column(
        children: <Widget>[
          const OfflineBanner(),
          Expanded(child: navigationShell),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: navigationShell.currentIndex,
          onDestinationSelected: (index) {
            if (index == 1) {
              try {
                context.read<RealtimeSyncCubit>().markAlertsRead();
              } catch (_) {}
            }
            navigationShell.goBranch(
              index,
              initialLocation: index == navigationShell.currentIndex,
            );
          },
          destinations: <NavigationDestination>[
            NavigationDestination(
              icon: Icon(workspaceMeta.icon),
              selectedIcon: Icon(
                workspaceMeta.icon,
                color: AppColors.deepMineral,
              ),
              label: workspaceMeta.label,
            ),
            NavigationDestination(
              icon: _NotificationBadgeIcon(
                icon: LucideIcons.bell,
                count: unreadAlerts,
              ),
              selectedIcon: _NotificationBadgeIcon(
                icon: LucideIcons.bellRing,
                color: AppColors.deepMineral,
                count: unreadAlerts,
              ),
              label: 'Notifications',
            ),
            const NavigationDestination(
              icon: Icon(LucideIcons.userCircle2),
              selectedIcon: Icon(
                LucideIcons.userCheck2,
                color: AppColors.deepMineral,
              ),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }

  static ({String label, IconData icon}) _workspaceTabFor(StaffRole? role) {
    switch (role) {
      case StaffRole.doctor:
        return (label: 'Consults', icon: LucideIcons.stethoscope);
      case StaffRole.labTech:
        return (label: 'Pathology', icon: LucideIcons.microscope);
      case StaffRole.pharmacist:
        return (label: 'Pharmacy', icon: LucideIcons.pill);
      case StaffRole.receptionist:
        return (label: 'Reception', icon: LucideIcons.calendarClock);
      case StaffRole.admin:
      case null:
        return (label: 'Workspace', icon: LucideIcons.layoutDashboard);
    }
  }
}

class _NotificationBadgeIcon extends StatelessWidget {
  const _NotificationBadgeIcon({
    required this.icon,
    required this.count,
    this.color,
  });

  final IconData icon;
  final int count;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final child = Icon(icon, color: color);
    if (count <= 0) return child;
    return Badge.count(
      count: count,
      backgroundColor: AppColors.terracotta,
      textColor: AppColors.white,
      child: child,
    );
  }
}
