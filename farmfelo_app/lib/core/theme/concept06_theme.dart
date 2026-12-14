import 'package:flutter/material.dart';

/// Exact frozen Concept 06 — Matra Seal / Ink & Harvest (কালি ও ফসল) design tokens.
/// Mapped 1:1 from `Design/Design-System/Tokens/tokens.json`.
@immutable
class FarmFeloTokens extends ThemeExtension<FarmFeloTokens> {
  const FarmFeloTokens({
    required this.brandInk,
    required this.brandOlive,
    required this.brandOliveSoft,
    required this.brandTerracotta,
    required this.brandTerracottaSoft,
    required this.brandBark,
    required this.bgCanvas,
    required this.bgSecondary,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgInset,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.textOnBrand,
    required this.statusPositive,
    required this.statusPositiveBg,
    required this.statusWarning,
    required this.statusWarningBg,
    required this.statusError,
    required this.statusErrorBg,
    required this.statusInfo,
    required this.statusInfoBg,
    required this.chartSeries,
  });

  final Color brandInk;
  final Color brandOlive;
  final Color brandOliveSoft;
  final Color brandTerracotta;
  final Color brandTerracottaSoft;
  final Color brandBark;
  final Color bgCanvas;
  final Color bgSecondary;
  final Color bgSurface;
  final Color bgElevated;
  final Color bgInset;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color textOnBrand;
  final Color statusPositive;
  final Color statusPositiveBg;
  final Color statusWarning;
  final Color statusWarningBg;
  final Color statusError;
  final Color statusErrorBg;
  final Color statusInfo;
  final Color statusInfoBg;
  final List<Color> chartSeries;

  static const FarmFeloTokens light = FarmFeloTokens(
    brandInk: Color(0xFF1C252C),
    brandOlive: Color(0xFF3D6B52),
    brandOliveSoft: Color(0xFFE9F2EC),
    brandTerracotta: Color(0xFFC85D3B),
    brandTerracottaSoft: Color(0xFFFAECE7),
    brandBark: Color(0xFF6E5A4B),
    bgCanvas: Color(0xFFFAF7F2),
    bgSecondary: Color(0xFFF2EDE4),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFFFFFFF),
    bgInset: Color(0xFFEFEAE0),
    borderSubtle: Color(0xFFE5DFD5),
    borderStrong: Color(0xFFCCC4B6),
    textPrimary: Color(0xFF1A2227),
    textSecondary: Color(0xFF535E65),
    textMuted: Color(0xFF68737A),
    textOnBrand: Color(0xFFFAF7F2),
    statusPositive: Color(0xFF266E49),
    statusPositiveBg: Color(0xFFE7F4EC),
    statusWarning: Color(0xFFA26210),
    statusWarningBg: Color(0xFFFDF3E2),
    statusError: Color(0xFFB23D31),
    statusErrorBg: Color(0xFFFCEBE9),
    statusInfo: Color(0xFF245D70),
    statusInfoBg: Color(0xFFE6F2F6),
    chartSeries: <Color>[
      Color(0xFF3D6B52),
      Color(0xFFC85D3B),
      Color(0xFF1C252C),
      Color(0xFFC98223),
      Color(0xFF28667A),
      Color(0xFF7B6656),
    ],
  );

  static const FarmFeloTokens dark = FarmFeloTokens(
    brandInk: Color(0xFFE6ECEF),
    brandOlive: Color(0xFF6AB88D),
    brandOliveSoft: Color(0x246AB88D),
    brandTerracotta: Color(0xFFEA8260),
    brandTerracottaSoft: Color(0x26EA8260),
    brandBark: Color(0xFFB8A392),
    bgCanvas: Color(0xFF11161A),
    bgSecondary: Color(0xFF151C21),
    bgSurface: Color(0xFF1A2228),
    bgElevated: Color(0xFF212B33),
    bgInset: Color(0xFF13191E),
    borderSubtle: Color(0xFF27323B),
    borderStrong: Color(0xFF3B4A56),
    textPrimary: Color(0xFFF3F0EA),
    textSecondary: Color(0xFFA4AEB5),
    textMuted: Color(0xFF849098),
    textOnBrand: Color(0xFF11161A),
    statusPositive: Color(0xFF63C28E),
    statusPositiveBg: Color(0x2463C28E),
    statusWarning: Color(0xFFECB152),
    statusWarningBg: Color(0x24ECB152),
    statusError: Color(0xFFEE7C70),
    statusErrorBg: Color(0x24EE7C70),
    statusInfo: Color(0xFF6DB8CE),
    statusInfoBg: Color(0x246DB8CE),
    chartSeries: <Color>[
      Color(0xFF6AB88D),
      Color(0xFFEA8260),
      Color(0xFFCBD6DD),
      Color(0xFFECB152),
      Color(0xFF6DB8CE),
      Color(0xFFB8A392),
    ],
  );

  @override
  FarmFeloTokens copyWith({Color? brandInk}) => this;

  @override
  FarmFeloTokens lerp(ThemeExtension<FarmFeloTokens>? other, double t) {
    if (other is! FarmFeloTokens) return this;
    return t < 0.5 ? this : other;
  }
}

final class FarmFeloTheme {
  static ThemeData build({
    required Brightness brightness,
    required bool isBangla,
  }) {
    final tk = brightness == Brightness.dark ? FarmFeloTokens.dark : FarmFeloTokens.light;
    final displayFont = isBangla ? 'Hind Siliguri' : 'Manrope';
    final bodyFont = isBangla ? 'Noto Sans Bengali' : 'Inter';
    final fallbackFonts = isBangla
        ? const <String>['Noto Sans Bengali', 'Inter']
        : const <String>['Inter', 'Noto Sans Bengali'];

    // Never apply positive letter-spacing to Bengali text (preserves continuous matra).
    final ls = isBangla ? 0.0 : -0.2;

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tk.brandInk,
      onPrimary: tk.textOnBrand,
      secondary: tk.brandOlive,
      onSecondary: brightness == Brightness.dark ? const Color(0xFF0D1912) : Colors.white,
      tertiary: tk.brandTerracotta,
      onTertiary: Colors.white,
      error: tk.statusError,
      onError: Colors.white,
      surface: tk.bgSurface,
      onSurface: tk.textPrimary,
      surfaceContainerHighest: tk.bgSecondary,
      outline: tk.borderStrong,
      outlineVariant: tk.borderSubtle,
    );

    final baseText = TextTheme(
      headlineLarge: TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 26 : 24,
        height: isBangla ? 1.34 : 1.24,
        fontWeight: FontWeight.w700,
        letterSpacing: ls,
        color: tk.textPrimary,
      ),
      headlineMedium: TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 22 : 20,
        height: isBangla ? 1.38 : 1.28,
        fontWeight: FontWeight.w700,
        letterSpacing: ls,
        color: tk.textPrimary,
      ),
      titleLarge: TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 18 : 17,
        height: isBangla ? 1.42 : 1.32,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: tk.textPrimary,
      ),
      titleMedium: TextStyle(
        fontFamily: displayFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 15.5 : 14.5,
        height: isBangla ? 1.46 : 1.38,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: tk.textPrimary,
      ),
      bodyLarge: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 15 : 14,
        height: isBangla ? 1.60 : 1.50,
        letterSpacing: 0,
        color: tk.textPrimary,
      ),
      bodyMedium: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 14 : 13.5,
        height: isBangla ? 1.56 : 1.48,
        letterSpacing: 0,
        color: tk.textPrimary,
      ),
      bodySmall: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 12.5 : 12,
        height: 1.45,
        letterSpacing: 0,
        color: tk.textSecondary,
      ),
      labelLarge: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: isBangla ? 13.5 : 13,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: tk.textPrimary,
      ),
      labelMedium: TextStyle(
        fontFamily: bodyFont,
        fontFamilyFallback: fallbackFonts,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
        color: tk.textSecondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tk.bgCanvas,
      fontFamily: bodyFont,
      textTheme: baseText,
      dividerColor: tk.borderSubtle,
      extensions: <ThemeExtension<dynamic>>[tk],
      appBarTheme: AppBarTheme(
        backgroundColor: tk.bgSurface,
        foregroundColor: tk.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: tk.borderSubtle)),
      ),
      cardTheme: CardThemeData(
        color: tk.bgSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: tk.borderSubtle),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tk.bgSurface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: tk.borderStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: tk.borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: tk.brandOlive, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: tk.statusError),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tk.brandInk,
          foregroundColor: tk.textOnBrand,
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tk.textPrimary,
          side: BorderSide(color: tk.borderStrong),
          minimumSize: const Size(0, 42),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tk.bgSurface,
        indicatorColor: tk.brandOliveSoft,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: bodyFont,
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? tk.brandOlive : tk.textSecondary,
          );
        }),
      ),
    );
  }
}

extension FarmFeloThemeX on BuildContext {
  FarmFeloTokens get ff => Theme.of(this).extension<FarmFeloTokens>() ?? FarmFeloTokens.light;
}
