import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// Custom Mineral Forest & Champagne CareSync Staff brand emblem.
class CareSyncLogo extends StatelessWidget {
  const CareSyncLogo({
    super.key,
    this.size = 40,
    this.showWordmark = false,
    this.inverted = false,
  });

  final double size;
  final bool showWordmark;
  final bool inverted;

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.deepMineral, AppColors.forest],
        ),
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: AppColors.champagne.withValues(alpha: 0.45),
          width: 1.2,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          Icon(
            Icons.local_hospital_rounded,
            size: size * 0.54,
            color: AppColors.warmIvory,
          ),
          Positioned(
            right: size * 0.14,
            top: size * 0.14,
            child: Container(
              width: size * 0.18,
              height: size * 0.18,
              decoration: const BoxDecoration(
                color: AppColors.champagne,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );

    if (!showWordmark) return badge;

    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        badge,
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'CareSync Staff',
              style: theme.textTheme.titleLarge?.copyWith(
                color: inverted ? AppColors.white : AppColors.charcoal,
              ),
            ),
            Text(
              'Clinical Operations Companion',
              style: theme.textTheme.labelSmall?.copyWith(
                color: inverted
                    ? AppColors.warmIvory.withValues(alpha: 0.78)
                    : AppColors.secondaryText,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
