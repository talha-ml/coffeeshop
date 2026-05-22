import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.backgroundColor,
    primaryColor: AppColors.primaryColor,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.primaryColor,
      secondary: AppColors.secondaryColor,
      surface: AppColors.surfaceColor,
    ),
    textTheme: GoogleFonts.soraTextTheme(ThemeData.dark().textTheme).apply(
      bodyColor: AppColors.textColor,
      displayColor: AppColors.textColor,
    ),
    useMaterial3: true,
  );
}
