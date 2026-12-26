import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:flutter/material.dart';

enum CareSyncButtonVariant {
  primary,
  secondary,
  outline,
  accent,
  danger,
}

/// Accessible CareSync action button with loading state and variant styling.
class CareSyncButton extends StatelessWidget {
  const CareSyncButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = CareSyncButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.expanded = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final CareSyncButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final effectiveOnPressed = isLoading ? null : onPressed;

    final content = Row(
      mainAxisSize: expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (isLoading) ...<Widget>[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(
                _foregroundFor(variant),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ] else if (icon != null) ...<Widget>[
          Icon(icon, size: 18),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );

    final style = _styleFor(variant);

    final button = variant == CareSyncButtonVariant.outline
        ? OutlinedButton(
            onPressed: effectiveOnPressed,
            style: style,
            child: content,
          )
        : ElevatedButton(
            onPressed: effectiveOnPressed,
            style: style,
            child: content,
          );

    return expanded
        ? SizedBox(width: double.infinity, child: button)
        : button;
  }

  static Color _foregroundFor(CareSyncButtonVariant variant) {
    switch (variant) {
      case CareSyncButtonVariant.primary:
      case CareSyncButtonVariant.accent:
      case CareSyncButtonVariant.danger:
        return AppColors.white;
      case CareSyncButtonVariant.secondary:
      case CareSyncButtonVariant.outline:
        return AppColors.deepMineral;
    }
  }

  static ButtonStyle _styleFor(CareSyncButtonVariant variant) {
    switch (variant) {
      case CareSyncButtonVariant.primary:
        return ElevatedButton.styleFrom(
          backgroundColor: AppColors.deepMineral,
          foregroundColor: AppColors.white,
          minimumSize: const Size(48, 48),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.control),
        );
      case CareSyncButtonVariant.secondary:
        return ElevatedButton.styleFrom(
          backgroundColor: AppColors.sandSurface,
          foregroundColor: AppColors.deepMineral,
          minimumSize: const Size(48, 48),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.control),
        );
      case CareSyncButtonVariant.outline:
        return OutlinedButton.styleFrom(
          backgroundColor: AppColors.white,
          foregroundColor: AppColors.deepMineral,
          minimumSize: const Size(48, 48),
          side: const BorderSide(color: AppColors.border),
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.control),
        );
      case CareSyncButtonVariant.accent:
        return ElevatedButton.styleFrom(
          backgroundColor: AppColors.terracotta,
          foregroundColor: AppColors.white,
          minimumSize: const Size(48, 48),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.control),
        );
      case CareSyncButtonVariant.danger:
        return ElevatedButton.styleFrom(
          backgroundColor: AppColors.danger,
          foregroundColor: AppColors.white,
          minimumSize: const Size(48, 48),
          elevation: 0,
          shape: const RoundedRectangleBorder(borderRadius: AppRadii.control),
        );
    }
  }
}
