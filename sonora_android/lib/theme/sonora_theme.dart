import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SonoraColors {
  static const bgVoid = Color(0xFF07070A);
  static const bgAbyss = Color(0xFF0C0C12);
  static const bgSurface = Color(0xFF13131B);
  static const bgSurfaceHover = Color(0xFF1B1B26);

  static const borderHairline = Color(0x18F4F0E8);
  static const borderStrong = Color(0x2BF4F0E8);

  static const textIvory = Color(0xFFF4F0E8);
  static const textSand = Color(0xFFBAB3A6);
  static const textMuted = Color(0xFF938C82);

  static const crimson = Color(0xFFB23A48);
  static const crimsonHover = Color(0xFFC94857);
  static const crimsonSoft = Color(0x29B23A48);

  static const teal = Color(0xFF2E8A8B);
  static const tealSoft = Color(0x262E8A8B);

  static const amber = Color(0xFFC88A5B);
  static const amberSoft = Color(0x24C88A5B);

  static const intelIris = Color(0xFF9D8BF5);
  static const intelIrisSoft = Color(0x247C5CFF);
}

ThemeData buildSonoraTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final uiText = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
    bodyColor: SonoraColors.textIvory,
    displayColor: SonoraColors.textIvory,
  );
  return base.copyWith(
    scaffoldBackgroundColor: SonoraColors.bgVoid,
    colorScheme: const ColorScheme.dark(
      surface: SonoraColors.bgSurface,
      primary: SonoraColors.crimson,
      secondary: SonoraColors.teal,
      onPrimary: SonoraColors.textIvory,
      onSurface: SonoraColors.textIvory,
    ),
    textTheme: uiText,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: SonoraColors.textIvory,
    ),
    cardTheme: CardThemeData(
      color: SonoraColors.bgAbyss,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SonoraColors.borderHairline),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: SonoraColors.crimson,
      inactiveTrackColor: const Color(0x2BF4F0E8),
      thumbColor: SonoraColors.textIvory,
      overlayColor: SonoraColors.crimsonSoft,
      trackHeight: 3.5,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xB307070A),
      hintStyle: const TextStyle(color: SonoraColors.textMuted, fontSize: 13.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SonoraColors.borderHairline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SonoraColors.borderHairline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SonoraColors.intelIris),
      ),
    ),
  );
}

TextStyle displayFont({
  double size = 32,
  Color color = SonoraColors.textIvory,
  FontStyle style = FontStyle.normal,
  double height = 1.04,
}) {
  return GoogleFonts.instrumentSerif(
    fontSize: size,
    color: color,
    fontStyle: style,
    height: height,
    letterSpacing: -0.4,
  );
}

TextStyle monoFont({
  double size = 11.5,
  Color color = SonoraColors.textMuted,
  double letterSpacing = 0.6,
}) {
  return GoogleFonts.jetBrainsMono(
    fontSize: size,
    color: color,
    letterSpacing: letterSpacing,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
}
