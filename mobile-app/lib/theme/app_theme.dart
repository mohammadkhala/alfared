import 'package:flutter/material.dart';

import 'tokens.dart';

class AppColors {
  static const Color blue       = Color(0xFF1B3B8C);
  static const Color blueDark   = Color(0xFF0F2660);
  static const Color blueLight  = Color(0xFFEEF2FF);
  static const Color orange     = Color(0xFFE8711A);
  static const Color orangeDark = Color(0xFFC85E10);
  static const Color orangeLight= Color(0xFFFFF3E8);
  static const Color text       = Color(0xFF1A1A2E);
  static const Color gray       = Color(0xFF6B7280);
  static const Color grayLight  = Color(0xFF9CA3AF);
  static const Color grayBg     = Color(0xFFF5F6FA);
  static const Color border     = Color(0xFFE5E7EB);
  static const Color success    = Color(0xFF10B981);
  static const Color successLight = Color(0xFFECFDF5);
  static const Color danger     = Color(0xFFEF4444);
  static const Color dangerLight  = Color(0xFFFEF2F2);
  static const Color amber      = Color(0xFFFFC107);

  // ── Dark mode tokens ──
  static const Color darkBg     = Color(0xFF0F172A);
  static const Color darkCard   = Color(0xFF1E293B);
  static const Color darkText   = Color(0xFFE2E8F0);
  static const Color darkBorder = Color(0xFF334155);
  static const Color darkGray   = Color(0xFF94A3B8);
}


/// Deprecated: use [AppElevation] in tokens.dart. Kept so untouched screens
/// still compile; the orange glow is gone either way.
class AppShadows {
  static List<BoxShadow> card = [
    BoxShadow(color: const Color(0xFF000000).withValues(alpha: 0.05), blurRadius: 3, offset: const Offset(0, 1)),
  ];
  static List<BoxShadow> elevated = [
    BoxShadow(color: const Color(0xFF000000).withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
  ];
}

class AppTheme {
  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.blue,
      scaffoldBackgroundColor: AppColors.grayBg,
      fontFamily: 'Cairo',
      colorScheme: const ColorScheme.light(
        primary: AppColors.blue, secondary: AppColors.orange,
        surface: Colors.white, error: AppColors.danger,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white, foregroundColor: AppColors.blue, elevation: 0, centerTitle: true,
        titleTextStyle: AppType.title.on(AppColors.blue),
        iconTheme: IconThemeData(color: AppColors.blue),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orange, foregroundColor: Colors.white, elevation: 0,
          textStyle: AppType.button,
          minimumSize: const Size.fromHeight(AppSize.button),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          shape: RoundedRectangleBorder(borderRadius: AppShape.rMd),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: AppShape.rMd, borderSide: const BorderSide(color: AppColors.border, width: 1.2)),
        enabledBorder: OutlineInputBorder(borderRadius: AppShape.rMd, borderSide: const BorderSide(color: AppColors.border, width: 1.2)),
        focusedBorder: OutlineInputBorder(borderRadius: AppShape.rMd, borderSide: const BorderSide(color: AppColors.orange, width: 1.8)),
        labelStyle: AppType.body.on(AppColors.gray),
      ),
      cardTheme: CardThemeData(color: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: AppShape.rMd)),
      textTheme: TextTheme(
        // Seven roles from AppType, tinted for this brightness. Screens should
        // read from Theme.of(context).textTheme rather than restating
        // fontFamily/size/weight inline.
        headlineLarge:  AppType.display.on(AppColors.blue),
        headlineMedium: AppType.title.on(AppColors.blue),
        titleLarge:     AppType.title.on(AppColors.text),
        titleMedium:    AppType.subtitle.on(AppColors.text),
        bodyLarge:      AppType.body.on(AppColors.text),
        bodyMedium:     AppType.body.on(AppColors.text),
        bodySmall:      AppType.caption.on(AppColors.text),
        labelLarge:     AppType.button.on(AppColors.text),
        labelSmall:     AppType.micro.on(AppColors.text),
      ),
    );
  }

  static ThemeData dark() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: AppColors.orange,
      scaffoldBackgroundColor: AppColors.darkBg,
      fontFamily: 'Cairo',
      colorScheme: const ColorScheme.dark(
        primary: AppColors.orange, secondary: AppColors.orange,
        surface: AppColors.darkCard, error: AppColors.danger,
        onSurface: AppColors.darkText,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkCard, foregroundColor: AppColors.darkText, elevation: 0, centerTitle: true,
        titleTextStyle: AppType.title.on(AppColors.darkText),
        iconTheme: IconThemeData(color: AppColors.darkText),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.orange, foregroundColor: Colors.white, elevation: 0,
          textStyle: AppType.button,
          minimumSize: const Size.fromHeight(AppSize.button),
          padding: const EdgeInsets.symmetric(vertical: AppSpace.md),
          shape: RoundedRectangleBorder(borderRadius: AppShape.rMd),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true, fillColor: AppColors.darkCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(borderRadius: AppShape.rMd, borderSide: const BorderSide(color: AppColors.darkBorder, width: 1.2)),
        enabledBorder: OutlineInputBorder(borderRadius: AppShape.rMd, borderSide: const BorderSide(color: AppColors.darkBorder, width: 1.2)),
        focusedBorder: OutlineInputBorder(borderRadius: AppShape.rMd, borderSide: const BorderSide(color: AppColors.orange, width: 1.8)),
        labelStyle: AppType.body.on(AppColors.darkGray),
      ),
      cardTheme: CardThemeData(color: AppColors.darkCard, elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: AppShape.rMd)),
      textTheme: TextTheme(
        // Seven roles from AppType, tinted for this brightness. Screens should
        // read from Theme.of(context).textTheme rather than restating
        // fontFamily/size/weight inline.
        headlineLarge:  AppType.display.on(AppColors.darkText),
        headlineMedium: AppType.title.on(AppColors.darkText),
        titleLarge:     AppType.title.on(AppColors.darkText),
        titleMedium:    AppType.subtitle.on(AppColors.darkText),
        bodyLarge:      AppType.body.on(AppColors.darkText),
        bodyMedium:     AppType.body.on(AppColors.darkText),
        bodySmall:      AppType.caption.on(AppColors.darkText),
        labelLarge:     AppType.button.on(AppColors.darkText),
        labelSmall:     AppType.micro.on(AppColors.darkText),
      ),
    );
  }
}
