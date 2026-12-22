import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const Color pageBg = Color(0xFFF8F8FB);
  static const Color cardBg = Color(0xFFFFFFFF);
  static const Color sidebarBg = Color(0xFF2A3042);
  static const Color sidebarActiveBg = Color(0xFF242939);
  static const Color sidebarText = Color(0xFFA6B0CF);
  static const Color sidebarTextActive = Color(0xFFFFFFFF);

  static const Color primary = Color(0xFF556EE6);
  static const Color softPrimary = Color(0xFFD4DBF9);
  static const Color danger = Color(0xFFF46A6A);
  static const Color success = Color(0xFF34C38F);
  static const Color profitGreen = Color(0xFF008000);
  static const Color whatsappGreen = Color(0xFF04AA6D);

  static const Color textDark = Color(0xFF495057);
  static const Color textMuted = Color(0xFF74788D);
  static const Color borderLight = Color(0xFFEFF2F7);
  static const Color tableBorder = Color(0xFF999999);

  static const List<Color> ankColors = [
    Color(0xFF556EE6), // Ank 0: Indigo/Periwinkle
    Color(0xFF34C38F), // Ank 1: Mint/Emerald
    Color(0xFF50A5F1), // Ank 2: Sky blue
    Color(0xFFF1B44C), // Ank 3: Warm amber/ochre
    Color(0xFF6F42C1), // Ank 4: Vibrant purple
    Color(0xFFF46A6A), // Ank 5: Burnt coral/orange
    Color(0xFFE83E8C), // Ank 6: Hot magenta/fuchsia
    Color(0xFF4B38B3), // Ank 7: Deep electric indigo
    Color(0xFFF06595), // Ank 8: Rose/hot pink
    Color(0xFF20C997), // Ank 9: Teal/turquoise
  ];
}

class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: false,
      scaffoldBackgroundColor: AppColors.pageBg,
      primaryColor: AppColors.primary,
      textTheme: GoogleFonts.poppinsTextTheme().apply(
        bodyColor: AppColors.textDark,
        displayColor: AppColors.textDark,
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardBg,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}
