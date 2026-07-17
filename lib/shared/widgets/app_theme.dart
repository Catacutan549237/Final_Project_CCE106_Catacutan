import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/theme_provider.dart';

// Brand colors
class AppColors {
  static Color bg = const Color(0xFFFFFFFF);
  static Color bgSubtle = const Color(0xFFF7F7F5);
  static Color primaryGreen = const Color(0xFF9CCA37);
  static Color accentYellow = const Color(0xFFFFDF00);
  static Color textPrimary = const Color(0xFF111111);
  static Color textSecondary = const Color(0xFF6B6B6B);
  static Color cardBorder = const Color(0xFFE5E5E5);
  static Color statusLow = const Color(0xFFE4572E);
  static Color statusStocked = const Color(0xFF9CCA37);
  static Color rawInTag = const Color(0xFFB5651D);

  static void applyStyle(AppThemeStyle style) {
    switch (style) {
      case AppThemeStyle.dark:
        bg = const Color(0xFF121212);
        bgSubtle = const Color(0xFF1E1E1E);
        primaryGreen = const Color(0xFF86B32D);
        accentYellow = const Color(0xFFD4B900);
        textPrimary = const Color(0xFFEEEEEE);
        textSecondary = const Color(0xFFAAAAAA);
        cardBorder = const Color(0xFF333333);
        break;
      case AppThemeStyle.green:
        bg = const Color(0xFF0F1F10);
        bgSubtle = const Color(0xFF162B17);
        primaryGreen = const Color(0xFF9CCA37);
        accentYellow = const Color(0xFFFFDF00);
        textPrimary = const Color(0xFFE8F5E9);
        textSecondary = const Color(0xFFA5D6A7);
        cardBorder = const Color(0xFF2E7D32);
        break;
      case AppThemeStyle.yellow:
        bg = const Color(0xFFFFFDE7);
        bgSubtle = const Color(0xFFFFF9C4);
        primaryGreen = const Color(0xFF7CB342);
        accentYellow = const Color(0xFFFBC02D);
        textPrimary = const Color(0xFF3E2723);
        textSecondary = const Color(0xFF5D4037);
        cardBorder = const Color(0xFFFFF176);
        break;
      case AppThemeStyle.light:
        bg = const Color(0xFFFFFFFF);
        bgSubtle = const Color(0xFFF7F7F5);
        primaryGreen = const Color(0xFF9CCA37);
        accentYellow = const Color(0xFFFFDF00);
        textPrimary = const Color(0xFF111111);
        textSecondary = const Color(0xFF6B6B6B);
        cardBorder = const Color(0xFFE5E5E5);
        break;
    }
  }
}

ThemeData appTheme(AppThemeStyle style) {
  AppColors.applyStyle(style);
  
  return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: ColorScheme.light(
        primary: AppColors.primaryGreen,
        secondary: AppColors.accentYellow,
        surface: AppColors.bg,
        onPrimary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: GoogleFonts.interTextTheme().copyWith(
        displayLarge: GoogleFonts.inter(
          fontSize: 36,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        headlineMedium: GoogleFonts.inter(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
        titleLarge: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        titleMedium: GoogleFonts.inter(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        bodyLarge: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
        ),
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.textPrimary,
        ),
        bodySmall: GoogleFonts.inter(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.textSecondary,
        ),
        labelSmall: GoogleFonts.inter(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
          color: AppColors.textSecondary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryGreen,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 28),
          textStyle: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w600),
          elevation: 0,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          side: BorderSide(color: AppColors.cardBorder),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
          textStyle: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.bgSubtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: AppColors.primaryGreen, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        labelStyle: GoogleFonts.inter(color: AppColors.textSecondary),
        hintStyle: GoogleFonts.inter(color: AppColors.textSecondary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.bg,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: BorderSide(color: AppColors.cardBorder),
        ),
        margin: EdgeInsets.zero,
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        selectedColor: AppColors.primaryGreen,
        backgroundColor: AppColors.bgSubtle,
        labelStyle: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.bg,
        selectedItemColor: AppColors.primaryGreen,
        unselectedItemColor: AppColors.textSecondary,
        selectedLabelStyle: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w600),
        unselectedLabelStyle: GoogleFonts.inter(fontSize: 11),
        elevation: 0,
        type: BottomNavigationBarType.fixed,
      ),
    );
}
