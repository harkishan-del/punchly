import 'package:flutter/material.dart';

/// Font constants and the tabular-numeral mono text style. All other
/// colors come from the M3 ColorScheme (Theme.of(context).colorScheme) or
/// [StatusColors] - see theme/status_colors.dart.
class AppColors {
  AppColors._();

  static const sansFamily = 'Inter';
  static const monoFamily = 'JetBrainsMono';

  static TextStyle mono({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w500,
    required Color color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
