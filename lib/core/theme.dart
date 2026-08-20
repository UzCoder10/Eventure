import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';

// ─── Palette Names ────────────────────────────────────────────────────────────
class AppPalette {
  static const String midnightNavy = 'Midnight Navy';
  static const String duolingo = 'Duolingo';
  static const String nordicMinimal = 'Nordic Minimal';
  static const String sakura = 'Sakura';
  static const List<String> all = [
    midnightNavy,
    duolingo,
    nordicMinimal,
    sakura,
  ];
}

// ─── Shared helpers ───────────────────────────────────────────────────────────
const _pageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: CupertinoPageTransitionsBuilder(),
    TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
  },
);

ElevatedButtonThemeData _btn(Color primary) => ElevatedButtonThemeData(
  style: ElevatedButton.styleFrom(
    backgroundColor: primary,
    foregroundColor: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
  ),
);

AppBarTheme _appBarTheme(Color bg, Color fg) => AppBarTheme(
  backgroundColor: bg,
  foregroundColor: fg,
  elevation: 0,
  scrolledUnderElevation: 0,
  centerTitle: true,
  titleTextStyle: GoogleFonts.outfit(
    fontSize: 20,
    fontWeight: FontWeight.w700,
    color: fg,
    letterSpacing: -0.3,
  ),
  iconTheme: IconThemeData(color: fg),
);

class AppTheme {
  // Legacy compatibility
  static const Color primaryColor = Color(0xFF2563EB);
  static const Color secondaryColor = Color(0xFFD97706);
  static const Color midnightNavy = Color(0xFF090A0F);
  static const Color deepSlate = Color(0xFF12131C);
  static const Color slateGrey = Color(0xFF1E2030);

  static ThemeData get lightTheme => getLightTheme(AppPalette.midnightNavy);
  static ThemeData get darkTheme => getDarkTheme(AppPalette.midnightNavy);

  // ── 1. Midnight Navy ──────────────────────────────────────────────────────
  static final _navyLight = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      primary: const Color(0xFF2563EB),
      secondary: const Color(0xFFD97706),
      brightness: Brightness.light,
      surface: const Color(0xFFF8FAFC),
      onSurface: const Color(0xFF0F172A),
    ),
    textTheme: GoogleFonts.interTextTheme(
      ThemeData.light().textTheme.apply(
        bodyColor: const Color(0xFF0F172A),
        displayColor: const Color(0xFF0F172A),
      ),
    ),
    scaffoldBackgroundColor: const Color(0xFFF8FAFC),
    cardColor: Colors.white,
    appBarTheme: _appBarTheme(const Color(0xFFF8FAFC), const Color(0xFF0F172A)),
    elevatedButtonTheme: _btn(const Color(0xFF2563EB)),
    pageTransitionsTheme: _pageTransitions,
  );
  static final _navyDark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      primary: const Color(0xFF2563EB),
      secondary: const Color(0xFFD97706),
      brightness: Brightness.dark,
      surface: const Color(0xFF12131C),
      onSurface: Colors.white,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    scaffoldBackgroundColor: const Color(0xFF090A0F),
    cardColor: const Color(0xFF12131C),
    appBarTheme: _appBarTheme(const Color(0xFF090A0F), Colors.white),
    elevatedButtonTheme: _btn(const Color(0xFF2563EB)),
    pageTransitionsTheme: _pageTransitions,
  );

  // ── 2. Duolingo ───────────────────────────────────────────────────────────
  static final _duoLight = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF58CC02),
      primary: const Color(0xFF58CC02),
      secondary: const Color(0xFFFFC800),
      brightness: Brightness.light,
      surface: const Color(0xFFF7F7F7),
      onSurface: const Color(0xFF1C1C1C),
    ),
    textTheme: GoogleFonts.interTextTheme(
      ThemeData.light().textTheme.apply(
        bodyColor: const Color(0xFF1C1C1C),
        displayColor: const Color(0xFF1C1C1C),
      ),
    ),
    scaffoldBackgroundColor: const Color(0xFFFFFFFF),
    cardColor: const Color(0xFFF7F7F7),
    appBarTheme: _appBarTheme(const Color(0xFFFFFFFF), const Color(0xFF1C1C1C)),
    elevatedButtonTheme: _btn(const Color(0xFF58CC02)),
    pageTransitionsTheme: _pageTransitions,
  );
  static final _duoDark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF58CC02),
      primary: const Color(0xFF58CC02),
      secondary: const Color(0xFFFFC800),
      brightness: Brightness.dark,
      surface: const Color(0xFF1F2937),
      onSurface: Colors.white,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    scaffoldBackgroundColor: const Color(0xFF111827),
    cardColor: const Color(0xFF1F2937),
    appBarTheme: _appBarTheme(const Color(0xFF111827), Colors.white),
    elevatedButtonTheme: _btn(const Color(0xFF58CC02)),
    pageTransitionsTheme: _pageTransitions,
  );

  // ── 3. Nordic Minimal ─────────────────────────────────────────────────────
  static final _nordicLight = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF0F172A),
      primary: const Color(0xFF0F172A),
      secondary: const Color(0xFF64748B),
      brightness: Brightness.light,
      surface: const Color(0xFFF1F5F9),
      onSurface: const Color(0xFF0F172A),
    ),
    textTheme: GoogleFonts.interTextTheme(
      ThemeData.light().textTheme.apply(
        bodyColor: const Color(0xFF0F172A),
        displayColor: const Color(0xFF0F172A),
      ),
    ),
    scaffoldBackgroundColor: const Color(0xFFFAFAFA),
    cardColor: Colors.white,
    appBarTheme: _appBarTheme(const Color(0xFFFAFAFA), const Color(0xFF0F172A)),
    elevatedButtonTheme: _btn(const Color(0xFF0F172A)),
    pageTransitionsTheme: _pageTransitions,
  );
  static final _nordicDa = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF64748B),
      primary: const Color(0xFF94A3B8),
      secondary: const Color(0xFF64748B),
      brightness: Brightness.dark,
      surface: const Color(0xFF1E293B),
      onSurface: Colors.white,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    scaffoldBackgroundColor: const Color(0xFF0F172A),
    cardColor: const Color(0xFF1E293B),
    appBarTheme: _appBarTheme(const Color(0xFF0F172A), Colors.white),
    elevatedButtonTheme: _btn(const Color(0xFF94A3B8)),
    pageTransitionsTheme: _pageTransitions,
  );

  // ── 4. Sakura ─────────────────────────────────────────────────────────────
  static final _sakuraLight = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFFDB2777),
      primary: const Color(0xFFDB2777),
      secondary: const Color(0xFFF472B6),
      brightness: Brightness.light,
      surface: const Color(0xFFFBCFE8),
      onSurface: const Color(0xFF831843),
    ),
    textTheme: GoogleFonts.interTextTheme(
      ThemeData.light().textTheme.apply(
        bodyColor: const Color(0xFF831843),
        displayColor: const Color(0xFF831843),
      ),
    ),
    scaffoldBackgroundColor: const Color(0xFFFFF0F3),
    cardColor: Colors.white,
    appBarTheme: _appBarTheme(const Color(0xFFFFF0F3), const Color(0xFF831843)),
    elevatedButtonTheme: _btn(const Color(0xFFDB2777)),
    pageTransitionsTheme: _pageTransitions,
  );
  static final _sakuraDark = ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFFDB2777),
      primary: const Color(0xFFF472B6),
      secondary: const Color(0xFFDB2777),
      brightness: Brightness.dark,
      surface: const Color(0xFF2D1B25),
      onSurface: Colors.white,
    ),
    textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
    scaffoldBackgroundColor: const Color(0xFF1A0D12),
    cardColor: const Color(0xFF2D1B25),
    appBarTheme: _appBarTheme(const Color(0xFF1A0D12), Colors.white),
    elevatedButtonTheme: _btn(const Color(0xFFF472B6)),
    pageTransitionsTheme: _pageTransitions,
  );

  // ── Palette Lookups ───────────────────────────────────────────────────────
  static ThemeData getLightTheme(String palette) {
    switch (palette) {
      case AppPalette.duolingo:
        return _duoLight;
      case AppPalette.nordicMinimal:
        return _nordicLight;
      case AppPalette.sakura:
        return _sakuraLight;
      default:
        return _navyLight;
    }
  }

  static ThemeData getDarkTheme(String palette) {
    switch (palette) {
      case AppPalette.duolingo:
        return _duoDark;
      case AppPalette.nordicMinimal:
        return _nordicLight;
      case AppPalette.sakura:
        return _sakuraDark;
      default:
        return _navyDark;
    }
  }

  static Color getPaletteAccent(String palette) {
    switch (palette) {
      case AppPalette.duolingo:
        return const Color(0xFF58CC02);
      case AppPalette.nordicMinimal:
        return const Color(0xFF0F172A);
      case AppPalette.sakura:
        return const Color(0xFFDB2777);
      default:
        return const Color(0xFF2563EB);
    }
  }

  static Color getPaletteBase(String palette) {
    switch (palette) {
      case AppPalette.duolingo:
        return const Color(0xFFFFFFFF);
      case AppPalette.nordicMinimal:
        return const Color(0xFFFAFAFA);
      case AppPalette.sakura:
        return const Color(0xFFFFF0F3);
      default:
        return const Color(0xFF090A0F);
    }
  }

  static Color getPaletteStructure(String palette) {
    switch (palette) {
      case AppPalette.duolingo:
        return const Color(0xFFF7F7F7);
      case AppPalette.nordicMinimal:
        return const Color(0xFFF1F5F9);
      case AppPalette.sakura:
        return const Color(0xFFFBCFE8);
      default:
        return const Color(0xFF12131C);
    }
  }
}
