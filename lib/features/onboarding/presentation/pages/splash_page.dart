import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:caresync_staff/app/theme/app_spacing.dart';
import 'package:caresync_staff/core/widgets/caresync_logo.dart';
import 'package:flutter/material.dart';

/// Restrained Mineral Forest launch screen displayed while verifying encrypted session tokens.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.deepMineral,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: AppSpacing.screenPadding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const CareSyncLogo(size: 68),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'CareSync Staff',
                  style: textTheme.displaySmall?.copyWith(
                    color: AppColors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Verifying clinic staff session…',
                  style: textTheme.bodyMedium?.copyWith(
                    color: AppColors.warmIvory.withValues(alpha: 0.8),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.4,
                    valueColor: AlwaysStoppedAnimation<Color>(
                      AppColors.champagne,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
