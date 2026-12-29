import 'package:flutter/material.dart';

class AppColors {
  static const Color pageBg = Color(0xFFF8F8FB);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color sidebarBg = Color(0xFF2A3042);
  static const Color sidebarActiveBg = Color(0xFF242939);
  static const Color sidebarText = Color(0xFFA6B0CF);
  static const Color sidebarIcon = Color(0xFF6A7187);
  static const Color sidebarTextActive = Color(0xFFFFFFFF);
  static const Color footerBg = Color(0xFFF2F2F5);

  static const Color primary = Color(0xFF556EE6);
  static const Color primaryHover = Color(0xFF3452E1);
  static const Color softPrimary = Color(0xFFD5DBFB);
  static const Color danger = Color(0xFFF46A6A);
  static const Color success = Color(0xFF34C38F);
  static const Color creditGreen = Color(0xFF14C755);
  static const Color debitRed = Color(0xFFFF0000);
  static const Color profitGreen = Color(0xFF008000);
  static const Color whatsappGreen = Color(0xFF04AA6D);

  static const Color info = Color(0xFF50A5F1);
  static const Color warning = Color(0xFFF1B44C);
  static const Color sidebarSubText = Color(0xFF79829C);
  static const Color inputBorder = Color(0xFFCED4DA);
  static const Color stripe = Color(0xFFF8F9FA);

  static const Color textDark = Color(0xFF495057);
  static const Color textMuted = Color(0xFF74788D);
  static const Color borderLight = Color(0xFFEFF2F7);
  static const Color tableBorder = Color(0xFF999999);

  static const List<Color> ankColors = [
    Color(0xFF556EE6), // Ank 0
    Color(0xFF34C38F), // Ank 1
    Color(0xFF50A5F1), // Ank 2
    Color(0xFFF1B44C), // Ank 3
    Color(0xFFAF3EDE), // Ank 4
    Color(0xFFF1673E), // Ank 5
    Color(0xFFEA31BA), // Ank 6
    Color(0xFF5A3CFF), // Ank 7
    Color(0xFFFF3C84), // Ank 8
    Color(0xFF0DCEBC), // Ank 9
  ];
}

class AppTheme {
  /// Height of every single-line input, select and regular button.
  static const double controlHeight = 36.5;
  static const String fontFamily = 'Poppins';

  static OutlineInputBorder _inputBorder(Color c) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(4),
        borderSide: BorderSide(color: c),
      );

  static ThemeData get lightTheme {
    final text = ThemeData.light(useMaterial3: false).textTheme.apply(
          fontFamily: fontFamily,
          bodyColor: AppColors.textDark,
          displayColor: AppColors.textDark,
        );
    final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(4));
    const buttonText = TextStyle(fontFamily: fontFamily, fontSize: 13, fontWeight: FontWeight.w400);

    return ThemeData(
      useMaterial3: false,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: AppColors.pageBg,
      primaryColor: AppColors.primary,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.primary,
        error: AppColors.danger,
      ),
      visualDensity: VisualDensity.standard,
      textTheme: text.copyWith(
        // Typed text in inputs and selected dropdown value.
        titleMedium: text.titleMedium?.copyWith(fontSize: 13, fontWeight: FontWeight.w400),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(0, controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: buttonText,
          shape: buttonShape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, controlHeight),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          textStyle: buttonText,
          shape: buttonShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: AppColors.primary, textStyle: buttonText, shape: buttonShape),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: Colors.white,
        hoverColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        hintStyle: const TextStyle(fontFamily: fontFamily, fontSize: 13, color: AppColors.textMuted),
        labelStyle: const TextStyle(fontFamily: fontFamily, fontSize: 13, color: AppColors.textMuted),
        suffixIconConstraints: const BoxConstraints(minWidth: 34, minHeight: 20),
        border: _inputBorder(AppColors.inputBorder),
        enabledBorder: _inputBorder(AppColors.inputBorder),
        focusedBorder: _inputBorder(const Color(0xFF8F9FEF)),
      ),
      dialogTheme: DialogThemeData(
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
        titleTextStyle: const TextStyle(fontFamily: fontFamily, fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textDark),
        contentTextStyle: const TextStyle(fontFamily: fontFamily, fontSize: 13, height: 1.5, color: AppColors.textDark),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        width: 420,
        backgroundColor: AppColors.sidebarBg,
        contentTextStyle: const TextStyle(fontFamily: fontFamily, fontSize: 13, color: Colors.white),
        shape: buttonShape,
      ),
      popupMenuTheme: PopupMenuThemeData(
        elevation: 4,
        shape: buttonShape,
        textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 13, color: AppColors.textDark),
      ),
    );
  }
}
