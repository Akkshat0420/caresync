import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:flutter/material.dart';

enum StatusBadgeTone {
  neutral,
  forest,
  champagne,
  success,
  warning,
  terracotta,
  danger,
}

/// Consistent clinical status pill (e.g., ARRIVED, URGENT, ABNORMAL, DISPENSED).
class AppStatusBadge extends StatelessWidget {
  const AppStatusBadge({
    super.key,
    required this.label,
    this.tone = StatusBadgeTone.neutral,
    this.showDot = false,
  });

  final String label;
  final StatusBadgeTone tone;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final palette = _paletteFor(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          if (showDot) ...<Widget>[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: palette.foreground,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: palette.foreground,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  static _BadgePalette _paletteFor(StatusBadgeTone tone) {
    switch (tone) {
      case StatusBadgeTone.neutral:
        return const _BadgePalette(
          background: AppColors.warmIvory,
          border: AppColors.border,
          foreground: AppColors.secondaryText,
        );
      case StatusBadgeTone.forest:
        return const _BadgePalette(
          background: Color(0xFFE7EFEC),
          border: Color(0xFFBACCC6),
          foreground: AppColors.deepMineral,
        );
      case StatusBadgeTone.champagne:
        return const _BadgePalette(
          background: AppColors.sandSurface,
          border: Color(0xFFDFCFAF),
          foreground: Color(0xFF7A5D30),
        );
      case StatusBadgeTone.success:
        return const _BadgePalette(
          background: AppColors.successSurface,
          border: Color(0xFFBBD9CB),
          foreground: AppColors.success,
        );
      case StatusBadgeTone.warning:
        return const _BadgePalette(
          background: AppColors.warningSurface,
          border: Color(0xFFEBD2A7),
          foreground: AppColors.warning,
        );
      case StatusBadgeTone.terracotta:
        return const _BadgePalette(
          background: Color(0xFFFDF0EB),
          border: Color(0xFFE9C4B6),
          foreground: AppColors.terracotta,
        );
      case StatusBadgeTone.danger:
        return const _BadgePalette(
          background: AppColors.dangerSurface,
          border: Color(0xFFEDC2BC),
          foreground: AppColors.danger,
        );
    }
  }
}

class _BadgePalette {
  const _BadgePalette({
    required this.background,
    required this.border,
    required this.foreground,
  });

  final Color background;
  final Color border;
  final Color foreground;
}
