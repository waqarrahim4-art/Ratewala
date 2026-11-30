import 'package:material_ui/material_ui.dart';

const brandGreen = Color(0xFF0F6B4F);
const brandGold = Color(0xFFC9A227);
const upColor = Color(0xFF1E8E3E);
const downColor = Color(0xFFD93025);

/// Font for numbers (always Latin digits, big and clear).
const numberFont = 'Inter';

ThemeData buildTheme(Brightness b, String lang) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brandGreen,
    brightness: b,
    primary: dark ? const Color(0xFF6FD3A8) : brandGreen,
    secondary: brandGold,
    surface: dark ? const Color(0xFF101614) : const Color(0xFFF7F6F1),
  );
  final urdu = lang == 'ur';
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: urdu ? 'Nastaliq' : 'Inter',
    fontFamilyFallback: const ['Inter', 'Nastaliq'],
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? const Color(0xFF18211E) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: dark ? const Color(0xFF26332E) : const Color(0xFFE6E3D8)),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      isDense: true,
    ),
  );
}

/// Style for big price numbers.
TextStyle bigNumber(BuildContext c, {double size = 34}) => TextStyle(
      fontFamily: numberFont,
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1.1,
      color: Theme.of(c).colorScheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

TextStyle numberStyle(BuildContext c, {double size = 17, FontWeight w = FontWeight.w700, Color? color}) => TextStyle(
      fontFamily: numberFont,
      fontSize: size,
      fontWeight: w,
      color: color ?? Theme.of(c).colorScheme.onSurface,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
