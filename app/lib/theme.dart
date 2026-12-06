import 'package:material_ui/material_ui.dart';

// Design B "Fintech Clean": deep green header, white floating cards, gold accents.
const brandGreen = Color(0xFF0D5C44);
const brandGreenDeep = Color(0xFF0A3F30);
const brandGold = Color(0xFFC9A227);
const goldLight = Color(0xFFF0C85A);
const upColor = Color(0xFF14804A);
const downColor = Color(0xFFC42B2B);

/// Font for numbers (always Latin digits, big and clear).
const numberFont = 'Inter';

const headerGradient = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF0E6449), brandGreenDeep]);

ThemeData buildTheme(Brightness b, String lang) {
  final dark = b == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: brandGreen,
    brightness: b,
    primary: dark ? const Color(0xFF6FD3A8) : brandGreen,
    secondary: brandGold,
    surface: dark ? const Color(0xFF0E1513) : const Color(0xFFF4F3EE),
    onSurface: dark ? const Color(0xFFEAF1EE) : const Color(0xFF10231C),
    onSurfaceVariant: dark ? const Color(0xFF9DB0A9) : const Color(0xFF5D6F68),
  );
  final urdu = lang == 'ur';
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    fontFamily: urdu ? 'Nastaliq' : 'Inter',
    fontFamilyFallback: const ['Inter', 'Nastaliq'],
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: SlidePageTransitionsBuilder(),
        TargetPlatform.iOS: SlidePageTransitionsBuilder(),
        TargetPlatform.windows: SlidePageTransitionsBuilder(),
        TargetPlatform.macOS: SlidePageTransitionsBuilder(),
        TargetPlatform.linux: SlidePageTransitionsBuilder(),
      },
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        color: scheme.onSurface,
        fontFamily: urdu ? 'Nastaliq' : 'Inter',
      ),
    ),
    cardTheme: CardThemeData(
      elevation: dark ? 0 : 6,
      shadowColor: const Color(0x260D3C2D),
      surfaceTintColor: Colors.transparent,
      color: dark ? const Color(0xFF17211D) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: dark ? const BorderSide(color: Color(0xFF223029)) : BorderSide.none,
      ),
      margin: EdgeInsets.zero,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 66,
      elevation: 0,
      backgroundColor: dark ? const Color(0xFF111A17) : Colors.white,
      indicatorColor: dark ? const Color(0xFF1F3A30) : const Color(0xFFE3F1EB),
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 11,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF17211D) : Colors.white,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: dark ? const Color(0xFF223029) : const Color(0xFFE4E8E5)),
      ),
      isDense: true,
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)))),
    ),
    dividerTheme: DividerThemeData(color: dark ? const Color(0xFF223029) : const Color(0xFFEDEFEC)),
  );
}

/// Pages slide in from the side (from the left in Urdu), the old page drifts back a little.
class SlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const SlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final dir = rtl ? -1.0 : 1.0;
    final inCurve = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    final outCurve = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic);
    return SlideTransition(
      position: Tween(begin: Offset.zero, end: Offset(-0.25 * dir, 0)).animate(outCurve),
      child: SlideTransition(
        position: Tween(begin: Offset(dir, 0), end: Offset.zero).animate(inCurve),
        child: DecoratedBox(
          decoration: const BoxDecoration(boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 24)]),
          child: child,
        ),
      ),
    );
  }
}

/// Style for big price numbers.
TextStyle bigNumber(BuildContext c, {double size = 34, Color? color}) => TextStyle(
  fontFamily: numberFont,
  fontSize: size,
  fontWeight: FontWeight.w800,
  height: 1.1,
  letterSpacing: -size * 0.03,
  color: color ?? Theme.of(c).colorScheme.onSurface,
  fontFeatures: const [FontFeature.tabularFigures()],
);

TextStyle numberStyle(BuildContext c, {double size = 17, FontWeight w = FontWeight.w700, Color? color}) => TextStyle(
  fontFamily: numberFont,
  fontSize: size,
  fontWeight: w,
  color: color ?? Theme.of(c).colorScheme.onSurface,
  fontFeatures: const [FontFeature.tabularFigures()],
);
