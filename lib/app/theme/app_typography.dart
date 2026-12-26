import 'package:caresync_staff/app/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography pairing: Manrope for headings & clinical KPIs, Inter for body copy.
abstract final class AppTypography {
  static TextTheme buildTextTheme() {
    final baseBody = GoogleFonts.interTextTheme();

    TextStyle heading(double size, {FontWeight weight = FontWeight.w700}) {
      return GoogleFonts.manrope(
        fontSize: size,
        fontWeight: weight,
        color: AppColors.charcoal,
        letterSpacing: -0.3,
        height: 1.25,
      );
    }

    TextStyle body(
      double size, {
      FontWeight weight = FontWeight.w400,
      Color color = AppColors.charcoal,
      double height = 1.45,
    }) {
      return GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );
    }

    return baseBody.copyWith(
      displayLarge: heading(32, weight: FontWeight.w700),
      displaySmall: heading(26, weight: FontWeight.w700),
      headlineMedium: heading(22, weight: FontWeight.w700),
      headlineSmall: heading(18, weight: FontWeight.w700),
      titleLarge: heading(16, weight: FontWeight.w700),
      titleMedium: body(15, weight: FontWeight.w600),
      titleSmall: body(13, weight: FontWeight.w600),
      bodyLarge: body(15, weight: FontWeight.w400),
      bodyMedium: body(14, weight: FontWeight.w400),
      bodySmall: body(12, weight: FontWeight.w400, color: AppColors.secondaryText),
      labelLarge: body(14, weight: FontWeight.w600),
      labelMedium: body(12, weight: FontWeight.w500, color: AppColors.secondaryText),
      labelSmall: body(11, weight: FontWeight.w500, color: AppColors.secondaryText),
    );
  }
}
