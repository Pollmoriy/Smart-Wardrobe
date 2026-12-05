import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // Brand Colors - Coquette pink & bordeaux palette
  static const Color primaryColor = Color(0xFFEA8EAB); // Pink
  static const Color secondaryColor = Color(0xFF5A0016); // Bordeaux
  static const Color accentColor = Color(0xFFEA8EAB); // Pink (CTA)
  static const Color highlightColor = Color(0xFFFFC9E2); // Cotton Candy

  static const Color inkColor = Color(0xFF5A0016); // Bordeaux (nav bg)
  static const Color backgroundColor = Color(0xFFFEF1F7); // Soft Pink
  static const Color surfaceColor = Colors.white;
  static const Color cardColor = Colors.white;
  static const Color mutedColor = Color(0xFFFFC9E2); // Cotton Candy

  static const Color textPrimary = Color(0xFF5A0016);
  static const Color textSecondary = Color(0xFF9C5A6B);
  static const Color textLight = Color(0xFFC9909F);

  // Gradient - diagonal, ink to deep burgundy
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [inkColor, secondaryColor, primaryColor],
    stops: [0.0, 0.5, 1.0],
  );

  static const LinearGradient warmGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [backgroundColor, mutedColor],
  );

  // Typography
  static TextStyle get _displayFont => GoogleFonts.playfairDisplay(fontStyle: FontStyle.italic);
  static TextStyle get _bodyFont => GoogleFonts.inter();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,

      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryColor,
        primary: primaryColor,
        secondary: accentColor,
        tertiary: mutedColor,
        surface: surfaceColor,
        brightness: Brightness.light,
      ),

      appBarTheme: AppBarTheme(
        elevation: 0,
        centerTitle: true,
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        titleTextStyle: _displayFont.copyWith(
          color: textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: mutedColor.withValues(alpha: 0.3)),
        ),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          backgroundColor: accentColor,
          foregroundColor: Colors.white,
          textStyle: _bodyFont.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.3,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: accentColor,
          textStyle: _bodyFont.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: mutedColor.withValues(alpha: 0.12),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 20,
          vertical: 18,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: mutedColor.withValues(alpha: 0.5)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: accentColor, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Colors.red),
        ),
        labelStyle: _bodyFont.copyWith(color: textSecondary),
        hintStyle: _bodyFont.copyWith(color: textLight),
      ),

      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        elevation: 2,
        backgroundColor: accentColor,
        foregroundColor: Colors.white,
        shape: CircleBorder(),
      ),

      chipTheme: ChipThemeData(
        backgroundColor: mutedColor.withValues(alpha: 0.25),
        selectedColor: accentColor.withValues(alpha: 0.15),
        labelStyle: _bodyFont.copyWith(fontSize: 13, color: textPrimary),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
      ),

      textTheme: TextTheme(
        displayLarge: _displayFont.copyWith(
          fontSize: 34,
          fontWeight: FontWeight.w800,
          color: textPrimary,
          letterSpacing: -0.5,
        ),
        displayMedium: _displayFont.copyWith(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        displaySmall: _displayFont.copyWith(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: textPrimary,
        ),
        headlineMedium: _displayFont.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        titleLarge: _displayFont.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        titleMedium: _bodyFont.copyWith(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: textPrimary,
        ),
        bodyLarge: _bodyFont.copyWith(fontSize: 16, color: textPrimary),
        bodyMedium: _bodyFont.copyWith(fontSize: 14, color: textSecondary),
        labelLarge: _bodyFont.copyWith(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
    );
  }
}

// Reusable Widgets

/// Dark gradient container for hero sections
class GradientContainer extends StatelessWidget {
  final Widget child;
  final bool useWarmGradient;

  const GradientContainer({
    super.key,
    required this.child,
    this.useWarmGradient = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: useWarmGradient
            ? AppTheme.warmGradient
            : AppTheme.primaryGradient,
      ),
      child: child,
    );
  }
}

/// Clean card with subtle styling
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final Color? backgroundColor;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding ?? const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.inkColor.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// Accent tag/badge widget
class AccentTag extends StatelessWidget {
  final String text;
  final Color? color;

  const AccentTag({super.key, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color ?? AppTheme.mutedColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
    );
  }
}