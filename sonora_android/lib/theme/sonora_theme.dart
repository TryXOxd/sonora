import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SonoraAccentPreset {
  final String id;
  final String label;
  final Color accent;
  final Color accentHover;
  final Color soft;
  final Color bgVoid;
  final Color bgAbyss;
  final Color bgSurface;

  const SonoraAccentPreset({
    required this.id,
    required this.label,
    required this.accent,
    required this.accentHover,
    required this.soft,
    this.bgVoid = const Color(0xFF07070A),
    this.bgAbyss = const Color(0xFF0C0C12),
    this.bgSurface = const Color(0xFF13131B),
  });
}

const List<SonoraAccentPreset> kSonoraPresets = [
  SonoraAccentPreset(
    id: 'obsidian_crimson',
    label: 'Obsidian Crimson',
    accent: Color(0xFFB23A48),
    accentHover: Color(0xFFD15161),
    soft: Color(0x2EB23A48),
  ),
  SonoraAccentPreset(
    id: 'amoled_teal',
    label: 'AMOLED Teal',
    accent: Color(0xFF2E8A8B),
    accentHover: Color(0xFF47B3B4),
    soft: Color(0x2E2E8A8B),
    bgVoid: Color(0xFF000000),
    bgAbyss: Color(0xFF08080A),
    bgSurface: Color(0xFF101216),
  ),
  SonoraAccentPreset(
    id: 'aurora_violet',
    label: 'Aurora Violet',
    accent: Color(0xFF7C5CFF),
    accentHover: Color(0xFF9D8BF5),
    soft: Color(0x2E7C5CFF),
  ),
  SonoraAccentPreset(
    id: 'solar_amber',
    label: 'Solar Amber',
    accent: Color(0xFFC88A5B),
    accentHover: Color(0xFFE5A875),
    soft: Color(0x2EC88A5B),
  ),
  SonoraAccentPreset(
    id: 'rose_dusk',
    label: 'Rose Dusk',
    accent: Color(0xFFC45B7A),
    accentHover: Color(0xFFE07A97),
    soft: Color(0x2EC45B7A),
  ),
  SonoraAccentPreset(
    id: 'pure_amoled',
    label: 'Pure Black',
    accent: Color(0xFFEAE2D3),
    accentHover: Color(0xFFF4F0E8),
    soft: Color(0x24F4F0E8),
    bgVoid: Color(0xFF000000),
    bgAbyss: Color(0xFF070709),
    bgSurface: Color(0xFF111116),
  ),
];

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

SonoraAccentPreset resolvePreset(String id) {
  return kSonoraPresets.firstWhere((p) => p.id == id, orElse: () => kSonoraPresets.first);
}

ThemeData buildSonoraTheme({SonoraAccentPreset? preset, bool amoledBlack = false}) {
  final p = preset ?? kSonoraPresets.first;
  final scaffoldBg = amoledBlack ? Colors.black : p.bgVoid;
  final abyssBg = amoledBlack ? const Color(0xFF070709) : p.bgAbyss;
  final base = ThemeData.dark(useMaterial3: true);
  final uiText = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
    bodyColor: SonoraColors.textIvory,
    displayColor: SonoraColors.textIvory,
  );
  return base.copyWith(
    scaffoldBackgroundColor: scaffoldBg,
    colorScheme: ColorScheme.dark(
      surface: p.bgSurface,
      primary: p.accent,
      secondary: SonoraColors.teal,
      onPrimary: p.accent.computeLuminance() > 0.65 ? Colors.black : SonoraColors.textIvory,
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
      color: abyssBg,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SonoraColors.borderHairline),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.accentHover,
      inactiveTrackColor: const Color(0x2BF4F0E8),
      thumbColor: SonoraColors.textIvory,
      overlayColor: p.soft,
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
        borderSide: BorderSide(color: p.accentHover),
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
