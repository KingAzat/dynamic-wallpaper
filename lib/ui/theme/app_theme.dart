// ui/theme/app_theme.dart
// Cyberpunk-inspired dark theme matching the mockup.

import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  // Brand colors extracted from the new sunset logo
  static const Color primary = Color(0xFF00E5FF); // Vibrant Cyan
  static const Color secondary = Color(0xFF00BFA5); // Deep Teal
  static const Color accent = Color(0xFF7C4DFF); // Deep Purple

  static const Color background = Color(0xFF070B14); // Deep night sky
  static const Color surface = Color(0xFF101625); // Card base
  static const Color surfaceVariant =
      Color(0xFF1A1F2C); // Slightly lighter for legacy support
  static const Color surfaceGlass = Color(0x1AFFFFFF); // Glass translucency

  static const Color onSurface = Color(0xFFF8FAFC);
  static const Color onSurfaceVariant = Color(0xFF94A3B8);
  static const Color divider = Color(0x1FFFFFFF);

  // Gradient definitions
  static const Gradient primaryGradient = LinearGradient(
    colors: [Color(0xFF00E5FF), Color(0xFF00BFA5)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const Gradient surfaceGradient = LinearGradient(
    colors: [Color(0x1AFFFFFF), Color(0x08FFFFFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData get dark => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: const ColorScheme.dark(
          primary: primary,
          secondary: secondary,
          tertiary: accent,
          surface: surface,
          onSurface: onSurface,
          onSurfaceVariant: onSurfaceVariant,
          outline: divider,
          error: Color(0xFFF43F5E),
        ),
        scaffoldBackgroundColor: background,
        fontFamily:
            'Outfit', // High-end rounded font (will fallback if not loaded, but sets the intent)

        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          foregroundColor: onSurface,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: onSurface,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
          ),
        ),

        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: surface,
          indicatorColor: primary.withOpacity(0.12),
          iconTheme: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return const IconThemeData(color: primary, size: 24);
            }
            return const IconThemeData(color: onSurfaceVariant, size: 24);
          }),
          labelTextStyle: WidgetStateProperty.resolveWith((states) {
            final style =
                const TextStyle(fontSize: 11, fontWeight: FontWeight.w500);
            if (states.contains(WidgetState.selected)) {
              return style.copyWith(color: primary);
            }
            return style.copyWith(color: onSurfaceVariant);
          }),
        ),

        cardTheme: CardThemeData(
          color: surface,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: divider, width: 0.5),
          ),
        ),

        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.black,
            minimumSize: const Size(double.infinity, 56),
            elevation: 8,
            shadowColor: primary.withOpacity(0.3),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),

        textTheme: const TextTheme(
          headlineLarge: TextStyle(
              color: onSurface,
              fontSize: 32,
              fontWeight: FontWeight.w800,
              letterSpacing: -1),
          headlineMedium: TextStyle(
              color: onSurface,
              fontSize: 24,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5),
          titleLarge: TextStyle(
              color: onSurface, fontSize: 20, fontWeight: FontWeight.w600),
          bodyLarge: TextStyle(color: onSurface, fontSize: 16, height: 1.5),
          bodyMedium:
              TextStyle(color: onSurfaceVariant, fontSize: 14, height: 1.4),
        ),

        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white.withOpacity(0.05),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          hintStyle: const TextStyle(color: onSurfaceVariant),
        ),
      );

  // Glassmorphism Box Decoration
  static BoxDecoration glassDecoration(
      {double blur = 12.0, double opacity = 0.1, Color? color}) {
    return BoxDecoration(
      color: (color ?? Colors.white).withOpacity(opacity),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withOpacity(0.1), width: 0.5),
    );
  }
}
