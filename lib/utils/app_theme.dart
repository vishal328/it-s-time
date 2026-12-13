import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:its_time/constant/constant.dart';
import 'package:its_time/utils/app_tokens.dart';

class AppTheme {
  AppTheme._();

  static final ThemeData light = build(Brightness.light);
  static final ThemeData dark = build(Brightness.dark);

  static ThemeData build(Brightness brightness) {
    final t = brightness == Brightness.dark ? AppTokens.dark : AppTokens.light;
    final base = ThemeData(
      brightness: brightness,
      useMaterial3: true,
      fontFamily: Constant.fontFamily,
      fontFamilyFallback: Constant.fontFamilyFallback,
      scaffoldBackgroundColor: t.bg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: t.primary,
        brightness: brightness,
        primary: t.primary,
        onPrimary: t.onPrimary,
        surface: t.surface,
        onSurface: t.text,
        error: t.danger,
      ),
      splashFactory: InkSparkle.splashFactory,
      extensions: [t],
    );
    return base.copyWith(
      textTheme: base.textTheme.apply(
        bodyColor: t.text,
        displayColor: t.text,
        fontFamily: Constant.fontFamily,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: t.primary,
        selectionColor: t.primary.withValues(alpha: 0.25),
        selectionHandleColor: t.primary,
      ),
      appBarTheme: AppBarTheme(systemOverlayStyle: overlayFor(brightness)),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  static SystemUiOverlayStyle overlayFor(Brightness brightness) =>
      brightness == Brightness.dark
      ? SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent)
      : SystemUiOverlayStyle.dark.copyWith(statusBarColor: Colors.transparent);
}
