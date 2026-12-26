import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/caresync_button.dart';
import 'package:caresync_staff/core/widgets/caresync_card.dart';
import 'package:flutter/material.dart';

/// Restrained empty state shown when no queue items, orders, or results exist.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.title,
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String message;
  final IconData icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return CareSyncCard(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: AppColors.sandSurface,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.forest, size: 24),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
            style: textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            message,
            style: textTheme.bodyMedium?.copyWith(color: AppColors.secondaryText),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...<Widget>[
            const SizedBox(height: AppSpacing.md),
            CareSyncButton(
              label: actionLabel!,
              onPressed: onAction,
              variant: CareSyncButtonVariant.outline,
              expanded: false,
            ),
          ],
        ],
      ),
    );
  }
}
