import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
