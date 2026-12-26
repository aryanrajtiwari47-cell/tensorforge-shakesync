// Serverpod's Flutter packages still build on package:flutter/material.dart.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Core visual palette and typography tokens for ShakeSync.
///
/// Uses an obsidian broadcast palette with two competing team accents:
/// electric cyan (host / player 1 / primary action) and signal coral-amber
/// (rival / player 2 / final-seconds urgency).
class ShakeSyncColors {
  static const Color background = Color(0xFF090D14);
  static const Color surface = Color(0xFF111827);
  static const Color surfaceElevated = Color(0xFF172033);
  static const Color surfaceInset = Color(0xFF0D1320);
  static const Color border = Color(0xFF223047);
  static const Color borderStrong = Color(0xFF334766);

  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF7B8CA6);

  static const Color cyan = Color(0xFF22D3EE);
  static const Color cyanDeep = Color(0xFF062028);
  static const Color coral = Color(0xFFFF6B4A);
  static const Color coralDeep = Color(0xFF260A04);
  static const Color lime = Color(0xFFA3E635);
  static const Color periwinkle = Color(0xFF818CF8);

  static const Color live = Color(0xFF34D399);
  static const Color warning = Color(0xFFFBBF24);
  static const Color error = Color(0xFFFB7185);
  static const Color errorSurface = Color(0xFF2A121A);

  /// Distinct high-contrast lane colors for competing players.
  static const List<Color> playerPalette = [
    cyan,
    coral,
    lime,
    periwinkle,
  ];

  static Color playerColorAt(int index) =>
      playerPalette[index % playerPalette.length];
}

class ShakeSyncTheme {
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle display({
    required double size,
    FontWeight weight = FontWeight.w700,
    Color color = ShakeSyncColors.textPrimary,
    double letterSpacing = 0.0,
    double height = 1.08,
    bool tabular = false,
  }) {
    return GoogleFonts.chakraPetch(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabular ? tabularFigures : null,
    );
  }

  static TextStyle body({
    required double size,
    FontWeight weight = FontWeight.w500,
    Color color = ShakeSyncColors.textPrimary,
    double height = 1.4,
    bool tabular = false,
  }) {
    return GoogleFonts.dmSans(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontFeatures: tabular ? tabularFigures : null,
    );
  }

  static ThemeData build() {
    final baseText =
        GoogleFonts.dmSansTextTheme(
          ThemeData.dark().textTheme,
        ).apply(
          bodyColor: ShakeSyncColors.textPrimary,
          displayColor: ShakeSyncColors.textPrimary,
        );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: ShakeSyncColors.background,
      colorScheme: const ColorScheme.dark(
        surface: ShakeSyncColors.surface,
        primary: ShakeSyncColors.cyan,
        onPrimary: ShakeSyncColors.cyanDeep,
        secondary: ShakeSyncColors.coral,
        onSecondary: ShakeSyncColors.coralDeep,
        error: ShakeSyncColors.error,
        onError: ShakeSyncColors.background,
      ),
      textTheme: baseText,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: ShakeSyncColors.surfaceInset,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        hintStyle: body(size: 15, color: ShakeSyncColors.textMuted),
        labelStyle: body(size: 14, color: ShakeSyncColors.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ShakeSyncColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ShakeSyncColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(
            color: ShakeSyncColors.cyan,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: ShakeSyncColors.error),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ShakeSyncColors.cyan,
          foregroundColor: ShakeSyncColors.cyanDeep,
          disabledBackgroundColor: ShakeSyncColors.surfaceElevated,
          disabledForegroundColor: ShakeSyncColors.textMuted,
          minimumSize: const Size(0, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: display(
            size: 16,
            weight: FontWeight.w700,
            letterSpacing: 0.6,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ShakeSyncColors.textPrimary,
          side: const BorderSide(color: ShakeSyncColors.borderStrong),
          minimumSize: const Size(0, 50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: display(
            size: 15,
            weight: FontWeight.w600,
            letterSpacing: 0.4,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: ShakeSyncColors.textSecondary,
          minimumSize: const Size(44, 44),
          textStyle: body(size: 14, weight: FontWeight.w600),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ShakeSyncColors.surfaceElevated,
        contentTextStyle: body(size: 14, color: ShakeSyncColors.textPrimary),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: ShakeSyncColors.borderStrong),
        ),
      ),
    );
  }
}
