import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color(0xFFF5A623);
  static const primaryDeep = Color(0xFFE0921A);
  static const primarySoft = Color(0xFFFEF1DB);
  static const bg = Color(0xFFFAFAFA);
  static const surface = Colors.white;
  static const field = Color(0xFFF3F3F3);
  static const whatsapp = Color(0xFF109C0F);
  static const text = Color(0xFF111111);
  static const textMuted = Color(0xFF757575);
  static const border = Color(0xFFE4E4E4);
  static const success = Color(0xFF22B573);
  static const danger = Color(0xFFE5484D);

  static const gradient = LinearGradient(
    colors: [Color(0xFFF7AB2B), Color(0xFFF5A623)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const softGradient = LinearGradient(
    colors: [Color(0xFFFEF1DB), Color(0xFFFAFAFA)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class AppTheme {
  static final _radius = BorderRadius.circular(16);

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary, surface: AppColors.surface),
        scaffoldBackgroundColor: AppColors.bg,
        splashFactory: InkRipple.splashFactory,
        textTheme: const TextTheme().apply(bodyColor: AppColors.text, displayColor: AppColors.text),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.bg,
          foregroundColor: AppColors.text,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(color: AppColors.text, fontSize: 20, fontWeight: FontWeight.w700),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 15),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          prefixIconColor: AppColors.textMuted,
          suffixIconColor: AppColors.textMuted,
          border: OutlineInputBorder(borderRadius: _radius, borderSide: const BorderSide(color: AppColors.border)),
          enabledBorder: OutlineInputBorder(borderRadius: _radius, borderSide: const BorderSide(color: AppColors.border)),
          focusedBorder: OutlineInputBorder(borderRadius: _radius, borderSide: const BorderSide(color: AppColors.primary, width: 1.6)),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: AppColors.surface,
          indicatorColor: AppColors.primarySoft,
          height: 68,
          labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
                fontSize: 12,
                fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
                color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textMuted,
              )),
          iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
                color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.textMuted,
              )),
        ),
        drawerTheme: const DrawerThemeData(backgroundColor: AppColors.surface),
      );
}
