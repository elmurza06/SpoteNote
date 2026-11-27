
import 'package:flutter/material.dart';
import '../constants/app_colors.dart';

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.kBg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.kAccentBright,
        onPrimary: AppColors.kBg,
        error: AppColors.kDanger,
        surface: AppColors.kBg,
        onSurface: AppColors.kText,
        surfaceContainerHigh: AppColors.kSurfaceElevated,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.kBg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.kText,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: AppColors.kAccent,
        foregroundColor: AppColors.kBg,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      highlightColor: Colors.white10,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: AppColors.kAccentBright,
        selectionColor: Color(0x55FFFFFF),
        selectionHandleColor: AppColors.kAccentBright,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.kCard,
        elevation: 8,
        shadowColor: Colors.black,
        surfaceTintColor: Colors.transparent,
        textStyle: const TextStyle(color: AppColors.kText, fontSize: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: AppColors.kBorder, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.kCard,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.kSurfaceElevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.kBorder, width: 1),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.kCard,
        contentTextStyle: const TextStyle(color: AppColors.kText),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.kBorder, width: 1),
        ),
      ),
    );
  }
}