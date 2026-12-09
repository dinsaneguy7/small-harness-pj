import 'package:flutter/material.dart';

class SmarPalette {
  SmarPalette._();

  static const Color vellum = Color(0xFFF5F5F5);
  static const Color paper = Color(0xFFFFFFFF);
  static const Color slate900 = Color(0xFF101828);
  static const Color slate700 = Color(0xFF364153);
  static const Color slate600 = Color(0xFF4A5565);
  static const Color steel = Color(0xFF676767);
  static const Color iron = Color(0xFF8A8A8A);
  static const Color mist = Color(0xFF99A1AF);
  static const Color cloud = Color(0xFFD4D4D4);
  static const Color frost = Color(0xFFE5E7EB);
  static const Color vermillion = Color(0xFFE42B0C);
  static const Color carbon = Color(0xFF1F1F1F);
  static const Color ink = Color(0xFF000000);
}

@immutable
class SmarColors extends ThemeExtension<SmarColors> {
  const SmarColors({
    required this.canvas,
    required this.soft,
    required this.soft2,
    required this.text,
    required this.text2,
    required this.muted,
    required this.line,
    required this.lineStrong,
    required this.accent,
    required this.onAccent,
    required this.artInk,
    required this.bubbleMe,
    required this.bubbleMeText,
    required this.isDark,
  });

  final Color canvas;
  final Color soft;
  final Color soft2;
  final Color text;
  final Color text2;
  final Color muted;
  final Color line;
  final Color lineStrong;
  final Color accent;
  final Color onAccent;
  final Color artInk;
  final Color bubbleMe;
  final Color bubbleMeText;
  final bool isDark;

  static const light = SmarColors(
    canvas: SmarPalette.paper,
    soft: SmarPalette.vellum,
    soft2: SmarPalette.frost,
    text: SmarPalette.slate900,
    text2: SmarPalette.slate600,
    muted: SmarPalette.steel,
    line: SmarPalette.frost,
    lineStrong: SmarPalette.cloud,
    accent: SmarPalette.vermillion,
    onAccent: SmarPalette.paper,
    artInk: SmarPalette.slate600,
    bubbleMe: SmarPalette.carbon,
    bubbleMeText: SmarPalette.vellum,
    isDark: false,
  );

  static const dark = SmarColors(
    canvas: SmarPalette.ink,
    soft: SmarPalette.carbon,
    soft2: SmarPalette.slate700,
    text: SmarPalette.vellum,
    text2: SmarPalette.cloud,
    muted: SmarPalette.mist,
    line: SmarPalette.slate700,
    lineStrong: SmarPalette.steel,
    accent: SmarPalette.vermillion,
    onAccent: SmarPalette.paper,
    artInk: SmarPalette.mist,
    bubbleMe: SmarPalette.slate700,
    bubbleMeText: SmarPalette.vellum,
    isDark: true,
  );

  @override
  SmarColors copyWith({
    Color? canvas,
    Color? soft,
    Color? soft2,
    Color? text,
    Color? text2,
    Color? muted,
    Color? line,
    Color? lineStrong,
    Color? accent,
    Color? onAccent,
    Color? artInk,
    Color? bubbleMe,
    Color? bubbleMeText,
    bool? isDark,
  }) {
    return SmarColors(
      canvas: canvas ?? this.canvas,
      soft: soft ?? this.soft,
      soft2: soft2 ?? this.soft2,
      text: text ?? this.text,
      text2: text2 ?? this.text2,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      artInk: artInk ?? this.artInk,
      bubbleMe: bubbleMe ?? this.bubbleMe,
      bubbleMeText: bubbleMeText ?? this.bubbleMeText,
      isDark: isDark ?? this.isDark,
    );
  }

  @override
  SmarColors lerp(ThemeExtension<SmarColors>? other, double t) {
    if (other is! SmarColors) return this;
    return SmarColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      soft: Color.lerp(soft, other.soft, t)!,
      soft2: Color.lerp(soft2, other.soft2, t)!,
      text: Color.lerp(text, other.text, t)!,
      text2: Color.lerp(text2, other.text2, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      artInk: Color.lerp(artInk, other.artInk, t)!,
      bubbleMe: Color.lerp(bubbleMe, other.bubbleMe, t)!,
      bubbleMeText: Color.lerp(bubbleMeText, other.bubbleMeText, t)!,
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension SmarThemeContext on BuildContext {
  SmarColors get smar =>
      Theme.of(this).extension<SmarColors>() ?? SmarColors.light;
}

class SmarChatIdentityStyle {
  const SmarChatIdentityStyle({
    required this.hue,
    required this.onHue,
    required this.identityBg,
    required this.identityFg,
    required this.identityAccent,
  });

  final Color hue;
  final Color onHue;
  final Color identityBg;
  final Color identityFg;
  final Color identityAccent;

  static SmarChatIdentityStyle of(String themeKey, {required bool isDark}) {
    if (isDark) {
      final accent = switch (themeKey) {
        'ocean' => const Color(0xFF38BDF8),
        'forest' => const Color(0xFF86EFAC),
        'dusk' => const Color(0xFFF472B6),
        'sand' => const Color(0xFFFDE047),
        'midnight' => const Color(0xFFA78BFA),
        'moss' => const Color(0xFFBBF7D0),
        'flint' => const Color(0xFFFB923C),
        'pearl' => const Color(0xFFE2E8F0),
        'ember' => const Color(0xFFF87171),
        _ => SmarPalette.vermillion,
      };
      final onHue = ThemeData.estimateBrightnessForColor(accent) ==
              Brightness.dark
          ? SmarPalette.paper
          : SmarPalette.slate900;
      return SmarChatIdentityStyle(
        hue: accent,
        onHue: onHue,
        identityBg: SmarPalette.slate700,
        identityFg: SmarPalette.mist,
        identityAccent: accent,
      );
    }

    final (bg, fg, hue) = switch (themeKey) {
      'ocean' => (
          const Color(0xFF0EA5E9),
          SmarPalette.paper,
          const Color(0xFF0284C7),
        ),
      'forest' => (
          const Color(0xFF22C55E),
          SmarPalette.paper,
          const Color(0xFF15803D),
        ),
      'dusk' => (
          const Color(0xFFEC4899),
          SmarPalette.paper,
          const Color(0xFFBE185D),
        ),
      'sand' => (
          const Color(0xFFEAB308),
          SmarPalette.slate900,
          const Color(0xFFA16207),
        ),
      'midnight' => (
          const Color(0xFF4F46E5),
          SmarPalette.paper,
          const Color(0xFF4F46E5),
        ),
      'moss' => (
          const Color(0xFF84CC16),
          SmarPalette.slate900,
          const Color(0xFF4D7C0F),
        ),
      'flint' => (
          const Color(0xFFF97316),
          SmarPalette.paper,
          const Color(0xFFC2410C),
        ),
      'pearl' => (
          const Color(0xFFF1F5F9),
          SmarPalette.slate900,
          SmarPalette.slate700,
        ),
      'ember' => (
          const Color(0xFFEF4444),
          SmarPalette.paper,
          const Color(0xFFDC2626),
        ),
      _ => (SmarPalette.slate900, SmarPalette.paper, SmarPalette.slate900),
    };

    final onHue =
        ThemeData.estimateBrightnessForColor(hue) == Brightness.dark
            ? SmarPalette.paper
            : SmarPalette.slate900;

    return SmarChatIdentityStyle(
      hue: hue,
      onHue: onHue,
      identityBg: bg,
      identityFg: fg,
      identityAccent: SmarPalette.vermillion,
    );
  }
}

class SmarTheme {
  SmarTheme._();

  static const double radius = 8.0;
  static const double space1 = 4.0;
  static const double space2 = 8.0;
  static const double space3 = 16.0;
  static const double space4 = 24.0;
  static const double space5 = 32.0;
  static const double space6 = 48.0;

  static ThemeData light() => _build(SmarColors.light, Brightness.light);
  static ThemeData dark() => _build(SmarColors.dark, Brightness.dark);

  static ThemeData _build(SmarColors colors, Brightness brightness) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: colors.canvas,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: colors.accent,
        onPrimary: colors.onAccent,
        secondary: colors.text,
        onSecondary: colors.canvas,
        error: SmarPalette.vermillion,
        onError: SmarPalette.paper,
        surface: colors.canvas,
        onSurface: colors.text,
      ),
      dividerColor: colors.line,
      extensions: [colors],
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: colors.canvas,
        foregroundColor: colors.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w400,
          letterSpacing: -0.8,
          height: 1.15,
          color: colors.text,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w500,
          letterSpacing: -0.6,
          height: 1.2,
          color: colors.text,
        ),
        titleMedium: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.4,
          height: 1.25,
          color: colors.text,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w400,
          letterSpacing: -0.1,
          height: 1.5,
          color: colors.text,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          height: 1.45,
          color: colors.text2,
        ),
        labelSmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.9,
          color: colors.muted,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colors.isDark ? colors.soft2 : SmarPalette.carbon,
        contentTextStyle: TextStyle(
          color: colors.isDark ? colors.text : SmarPalette.vellum,
          fontSize: 14,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}
