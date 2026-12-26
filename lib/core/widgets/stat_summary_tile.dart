import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:flutter/material.dart';

enum StatTileTone {
  white,
  mineral,
  sand,
  sage,
  terracotta,
}

/// Expressive clinical metric tile aligned with CareSync web KPI hierarchy.
class StatSummaryTile extends StatelessWidget {
  const StatSummaryTile({
    super.key,
    required this.label,
    required this.value,
    this.caption,
    this.icon,
    this.tone = StatTileTone.white,
    this.onTap,
  });

  final String label;
  final String value;
  final String? caption;
  final IconData? icon;
  final StatTileTone tone;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final darkSurface =
        tone == StatTileTone.mineral ||
        tone == StatTileTone.sage ||
        tone == StatTileTone.terracotta;

    final fg = darkSurface ? AppColors.white : AppColors.charcoal;
    final muted = darkSurface
        ? AppColors.warmIvory.withValues(alpha: 0.78)
        : AppColors.secondaryText;

    return Material(
      color: _bgFor(tone),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.card,
        side: BorderSide(color: _borderFor(tone)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AppSpacing.cardPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      style: textTheme.labelMedium?.copyWith(color: muted),
                    ),
                  ),
                  if (icon != null)
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: darkSurface
                            ? AppColors.white.withValues(alpha: 0.14)
                            : AppColors.warmIvory,
                        borderRadius: BorderRadius.circular(AppRadii.sm),
                      ),
                      child: Icon(
                        icon,
                        size: 16,
                        color: darkSurface ? AppColors.champagne : AppColors.forest,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                value,
                style: textTheme.displaySmall?.copyWith(
                  color: fg,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              if (caption != null) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  caption!,
                  style: textTheme.labelSmall?.copyWith(color: muted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static Color _bgFor(StatTileTone tone) {
    switch (tone) {
      case StatTileTone.white:
        return AppColors.white;
      case StatTileTone.mineral:
        return AppColors.deepMineral;
      case StatTileTone.sand:
        return AppColors.sandSurface;
      case StatTileTone.sage:
        return AppColors.forest;
      case StatTileTone.terracotta:
        return AppColors.terracotta;
    }
  }

  static Color _borderFor(StatTileTone tone) {
    switch (tone) {
      case StatTileTone.white:
        return AppColors.border;
      case StatTileTone.mineral:
        return AppColors.deepMineral;
      case StatTileTone.sand:
        return const Color(0xFFE3D3B8);
      case StatTileTone.sage:
        return AppColors.forest;
      case StatTileTone.terracotta:
        return AppColors.terracotta;
    }
  }
}
