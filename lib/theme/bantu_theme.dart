import 'package:flutter/material.dart';

/// BantuWorld brand palette extracted from the official logo and paired
/// with a warm, fashionable editorial aesthetic.
class BantuColors {
  BantuColors._();

  // Logo greens
  static const Color forestDeep = Color(0xFF0A3D22);
  static const Color forestRich = Color(0xFF0E532E);
  static const Color emeraldVibrant = Color(0xFF00A839);
  static const Color mintSoft = Color(0xFFE7F5EC);

  // Logo amber / flame / sunset accents
  static const Color goldBright = Color(0xFFFFB800);
  static const Color bibleAmber = Color(0xFFD1820A);
  static const Color bibleAmberSoft = Color(0xFFFFF4DF);
  static const Color sunsetOrange = Color(0xFFF35B1A);
  static const Color flameRed = Color(0xFFD9261C);
  static const Color peachSoft = Color(0xFFFFF0E6);

  // Service category signature accents (from BantuWorld service architecture)
  static const Color dictionaryGreen = Color(0xFF0E6B2B);
  static const Color translatorBlue = Color(0xFF155CA9);
  static const Color translatorBlueSoft = Color(0xFFE7F1FC);
  static const Color servicesPurple = Color(0xFF6C1E7E);
  static const Color servicesPurpleSoft = Color(0xFFF5E9F8);

  // Fashionable warm editorial neutrals (inspired by reference video)
  static const Color creamBackground = Color(0xFFFAF8F3);
  static const Color sandSurface = Color(0xFFF2EFE7);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color inkPrimary = Color(0xFF131D17);
  static const Color inkSecondary = Color(0xFF4B5C51);
  static const Color borderSubtle = Color(0xFFE2DFD5);

  // High-contrast accessible palette
  static const Color hcBackground = Color(0xFF07110B);
  static const Color hcSurface = Color(0xFF102017);
  static const Color hcText = Color(0xFFFFFFFF);
  static const Color hcAccent = Color(0xFFFFD43B);
  static const Color hcGreen = Color(0xFF39E575);

  static const LinearGradient brandGradient = LinearGradient(
    colors: [forestRich, emeraldVibrant, goldBright, sunsetOrange],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmAccentGradient = LinearGradient(
    colors: [goldBright, sunsetOrange, flameRed],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient deepGreenGradient = LinearGradient(
    colors: [Color(0xFF072B18), forestDeep, forestRich],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

class BantuTheme {
  BantuTheme._();

  static ThemeData buildTheme({
    required bool highContrast,
    required bool easyReading,
  }) {
    final double letterSpacingDelta = easyReading ? 0.6 : 0.0;
    final double lineHeightMultiplier = easyReading ? 1.55 : 1.35;

    if (highContrast) {
      return ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: BantuColors.hcBackground,
        colorScheme: const ColorScheme.dark(
          primary: BantuColors.hcAccent,
          onPrimary: Color(0xFF000000),
          secondary: BantuColors.hcGreen,
          onSecondary: Color(0xFF000000),
          tertiary: BantuColors.sunsetOrange,
          surface: BantuColors.hcSurface,
          onSurface: BantuColors.hcText,
          outline: Color(0xFF6B8E78),
        ),
        textTheme: _buildTextTheme(
          baseColor: BantuColors.hcText,
          mutedColor: const Color(0xFFD6E5DB),
          letterSpacingDelta: letterSpacingDelta,
          lineHeight: lineHeightMultiplier,
        ),
        cardTheme: CardThemeData(
          color: BantuColors.hcSurface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: BantuColors.hcAccent, width: 1.5),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF0B1810),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: BantuColors.hcAccent, width: 1.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFF6B8E78), width: 1.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: BantuColors.hcAccent, width: 2.2),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: BantuColors.hcAccent,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
          ),
        ),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: BantuColors.creamBackground,
      colorScheme: const ColorScheme.light(
        primary: BantuColors.forestDeep,
        onPrimary: Colors.white,
        secondary: BantuColors.sunsetOrange,
        onSecondary: Colors.white,
        tertiary: BantuColors.emeraldVibrant,
        surface: BantuColors.cardWhite,
        onSurface: BantuColors.inkPrimary,
        outline: BantuColors.borderSubtle,
      ),
      textTheme: _buildTextTheme(
        baseColor: BantuColors.inkPrimary,
        mutedColor: BantuColors.inkSecondary,
        letterSpacingDelta: letterSpacingDelta,
        lineHeight: lineHeightMultiplier,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: BantuColors.creamBackground,
        foregroundColor: BantuColors.inkPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      cardTheme: CardThemeData(
        color: BantuColors.cardWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: BantuColors.borderSubtle, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BantuColors.creamBackground,
        contentPadding: const EdgeInsets.all(18),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: BantuColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: BantuColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: BantuColors.emeraldVibrant, width: 1.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: BantuColors.forestDeep,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 15,
            letterSpacing: 0.2,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: BantuColors.sandSurface,
        selectedColor: BantuColors.mintSoft,
        side: const BorderSide(color: BantuColors.borderSubtle),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static TextTheme _buildTextTheme({
    required Color baseColor,
    required Color mutedColor,
    required double letterSpacingDelta,
    required double lineHeight,
  }) {
    return TextTheme(
      displayLarge: TextStyle(
        fontSize: 36,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.1 + letterSpacingDelta,
        height: 1.08,
        color: baseColor,
      ),
      displaySmall: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7 + letterSpacingDelta,
        height: 1.15,
        color: baseColor,
      ),
      headlineMedium: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4 + letterSpacingDelta,
        height: 1.22,
        color: baseColor,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2 + letterSpacingDelta,
        height: 1.28,
        color: baseColor,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: letterSpacingDelta,
        height: 1.32,
        color: baseColor,
      ),
      bodyLarge: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        letterSpacing: letterSpacingDelta,
        height: lineHeight,
        color: baseColor,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        letterSpacing: letterSpacingDelta,
        height: lineHeight,
        color: mutedColor,
      ),
      labelLarge: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6 + letterSpacingDelta,
        color: baseColor,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.1 + letterSpacingDelta,
        color: mutedColor,
      ),
    );
  }
}
