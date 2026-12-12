import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Application theme configuration using a flat style, 12px border radius,
/// Bricolage Grotesque for headings, and Figtree for body copy.
abstract final class AppTheme {
  static const double borderRadius = 12;

  static ThemeData get light {
    final baseColorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.spruce,
      brightness: Brightness.light,
      primary: AppColors.spruce,
      onPrimary: AppColors.white,
      surface: AppColors.white,
      onSurface: AppColors.slate,
      error: AppColors.brick,
      onError: AppColors.white,
      outline: AppColors.stone,
    );

    final radius = BorderRadius.circular(borderRadius);
    final roundedShape = RoundedRectangleBorder(borderRadius: radius);

    final baseTextTheme = ThemeData.light().textTheme;
    final figtreeBase = GoogleFonts.figtreeTextTheme(baseTextTheme).apply(
      bodyColor: AppColors.slate,
      displayColor: AppColors.slate,
    );

    final textTheme = figtreeBase.copyWith(
      displaySmall: GoogleFonts.bricolageGrotesque(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        color: AppColors.slate,
        height: 1.2,
      ),
      headlineMedium: GoogleFonts.bricolageGrotesque(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.slate,
        height: 1.25,
      ),
      titleLarge: GoogleFonts.bricolageGrotesque(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: AppColors.slate,
        height: 1.3,
      ),
      titleMedium: GoogleFonts.bricolageGrotesque(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.slate,
        height: 1.35,
      ),
      bodyLarge: GoogleFonts.figtree(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        color: AppColors.slate,
        height: 1.45,
      ),
      bodyMedium: GoogleFonts.figtree(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        color: AppColors.slate,
        height: 1.45,
      ),
      labelLarge: GoogleFonts.figtree(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.slate,
      ),
      labelMedium: GoogleFonts.figtree(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.slate,
      ),
    );

    OutlineInputBorder outlineBorder(Color color, {double width = 1}) {
      return OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      colorScheme: baseColorScheme,
      scaffoldBackgroundColor: AppColors.mist,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.mist,
        foregroundColor: AppColors.slate,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.stone),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: outlineBorder(AppColors.stone),
        enabledBorder: outlineBorder(AppColors.stone),
        focusedBorder: outlineBorder(AppColors.spruce, width: 1.5),
        errorBorder: outlineBorder(AppColors.brick),
        focusedErrorBorder: outlineBorder(AppColors.brick, width: 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.spruce,
          foregroundColor: AppColors.white,
          minimumSize: const Size(0, 52),
          shape: roundedShape,
          elevation: 0,
          textStyle: GoogleFonts.figtree(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.spruce,
          minimumSize: const Size(0, 52),
          shape: roundedShape,
          side: const BorderSide(color: AppColors.stone),
          textStyle: GoogleFonts.figtree(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.stone,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
