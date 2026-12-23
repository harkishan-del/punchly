import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const ink = Color(0xff30445b);
const muted = Color(0xff587086);
const hint = Color(0xff667d90);
const line = Color(0xffe7edf1);
const mist = Color(0xfff0f6fa);
const white = Colors.white;
const ease = Cubic(.2, .72, .27, 1);

enum Tone {
  mint(0xffd7f6e7, 0xff19755b),
  peach(0xffffedda, 0xffac5d25),
  blue(0xffe0f1ff, 0xff335e8a),
  lilac(0xffece9ff, 0xff6c57a3),
  rose(0xffffebe6, 0xffb94e38),
  apricot(0xffffdbb5, 0xff7c3b18),
  plain(0xffffffff, 0xff44596d);

  const Tone(this._bg, this._fg);
  final int _bg, _fg;
  Color get background => Color(_bg);
  Color get foreground => Color(_fg);
}

TextStyle type(
  double size, {
  int weight = 500,
  Color color = ink,
  double? spacing,
  double height = 1.4,
  bool display = false,
  bool numbers = false,
}) => TextStyle(
  fontFamily: display ? 'Bricolage' : 'DM Sans',
  fontSize: size,
  color: color,
  height: height,
  fontWeight: FontWeight.values[(weight / 100).round().clamp(1, 9) - 1],
  fontVariations: [
    FontVariation('wght', weight.toDouble()),
    FontVariation(
      'opsz',
      display
          ? 22
          : numbers
          ? 14
          : size.clamp(9, 40).toDouble(),
    ),
  ],
  letterSpacing: spacing ?? (display ? -.035 * size : -.16),
  fontFeatures: numbers ? const [FontFeature.tabularFigures()] : null,
);

TextStyle heading(double size) => type(size, weight: 735, display: true, height: 1.15);

const bars = SystemUiOverlayStyle.dark;
ThemeData get daylight {
  final colors = ColorScheme.fromSeed(seedColor: const Color(0xffff8c49), brightness: Brightness.light).copyWith(
    surface: white,
    primary: const Color(0xff99502e),
    onSurface: ink,
    onSurfaceVariant: muted,
    primaryContainer: Tone.apricot.background,
    onPrimaryContainer: Tone.apricot.foreground,
    secondaryContainer: Tone.blue.background,
    outlineVariant: line,
    error: Tone.rose.foreground,
  );
  return ThemeData(
    useMaterial3: true,
    fontFamily: 'DM Sans',
    colorScheme: colors,
    scaffoldBackgroundColor: white,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      systemOverlayStyle: bars,
      surfaceTintColor: Colors.transparent,
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: PredictiveBackPageTransitionsBuilder()},
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(29)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xfff9fcfe),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(color: Color(0xffdbe5ee), width: 1.4),
      ),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: white,
      contentTextStyle: type(14, weight: 630),
      elevation: 5,
      actionTextColor: Tone.blue.foreground,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: const BorderSide(color: Color(0xffd8e6ee)),
      ),
    ),
  );
}
