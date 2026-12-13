import 'package:flutter/material.dart';

/// Design tokens from the "Launch and first run" design, light and dark.
/// Read them with `context.tokens`.
@immutable
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.border,
    required this.text,
    required this.muted,
    required this.faint,
    required this.primary,
    required this.onPrimary,
    required this.tint,
    required this.tintText,
    required this.hero,
    required this.heroMuted,
    required this.danger,
    required this.dangerTint,
    required this.switchOff,
    required this.navBg,
    required this.onbBg,
    required this.glow,
    required this.inputBg,
    required this.scrim,
    required this.mapLand,
    required this.mapRoad,
    required this.cardShadow,
  });

  final bool isDark;
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color border;
  final Color text;
  final Color muted;
  final Color faint;
  final Color primary;
  final Color onPrimary;
  final Color tint;
  final Color tintText;
  final Color hero;
  final Color heroMuted;
  final Color danger;
  final Color dangerTint;
  final Color switchOff;
  final Color navBg;
  final Color onbBg;
  final Color glow;
  final Color inputBg;
  final Color scrim;

  /// Home's mini map (location tile): land and roads.
  final Color mapLand;
  final Color mapRoad;
  final List<BoxShadow> cardShadow;

  /// Shadow under primary buttons: 0 8 18 rgba(37,99,235,.28).
  static const List<BoxShadow> buttonShadow = [
    BoxShadow(color: Color(0x472563EB), offset: Offset(0, 8), blurRadius: 18),
  ];

  static const light = AppTokens(
    isDark: false,
    bg: Color(0xFFF6F8FC),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEEF3FD),
    border: Color(0xFFDBEAFE),
    text: Color(0xFF0F172A),
    muted: Color(0xFF5F6B7A),
    faint: Color(0xFF8A94A3),
    primary: Color(0xFF2563EB),
    onPrimary: Color(0xFFFFFFFF),
    tint: Color(0xFFDBEAFE),
    tintText: Color(0xFF2563EB),
    hero: Color(0xFF2563EB),
    heroMuted: Color(0xFFDBEAFE),
    danger: Color(0xFFDC2626),
    dangerTint: Color(0xFFFEE2E2),
    switchOff: Color(0xFFD5DFEE),
    navBg: Color(0xFFFFFFFF),
    onbBg: Color(0xFFF5F8FF),
    glow: Color(0x1A2563EB),
    inputBg: Color(0xFFFFFFFF),
    scrim: Color(0x8C0F172A),
    mapLand: Color(0xFFE7EEF7),
    mapRoad: Color(0xFFFFFFFF),
    cardShadow: [
      BoxShadow(color: Color(0x142563EB), offset: Offset(0, 6), blurRadius: 18),
    ],
  );

  static const dark = AppTokens(
    isDark: true,
    bg: Color(0xFF0B1120),
    surface: Color(0xFF141E33),
    surface2: Color(0xFF1A2742),
    border: Color(0xFF22314F),
    text: Color(0xFFF1F5F9),
    muted: Color(0xFFA3B1C6),
    faint: Color(0xFF7C8BA3),
    primary: Color(0xFF3B82F6),
    onPrimary: Color(0xFFFFFFFF),
    tint: Color(0x2E3B82F6),
    tintText: Color(0xFF93C5FD),
    hero: Color(0xFF13234A),
    heroMuted: Color(0xFF93C5FD),
    danger: Color(0xFFF87171),
    dangerTint: Color(0x26F87171),
    switchOff: Color(0xFF2B3A57),
    navBg: Color(0xFF111A2E),
    onbBg: Color(0xFF0B1120),
    glow: Color(0x383B82F6),
    inputBg: Color(0xFF111A2E),
    scrim: Color(0xB3020617),
    mapLand: Color(0xFF172238),
    mapRoad: Color(0xFF26354F),
    cardShadow: [],
  );

  @override
  AppTokens copyWith() => this;

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppTokens(
      isDark: t < 0.5 ? isDark : other.isDark,
      bg: c(bg, other.bg),
      surface: c(surface, other.surface),
      surface2: c(surface2, other.surface2),
      border: c(border, other.border),
      text: c(text, other.text),
      muted: c(muted, other.muted),
      faint: c(faint, other.faint),
      primary: c(primary, other.primary),
      onPrimary: c(onPrimary, other.onPrimary),
      tint: c(tint, other.tint),
      tintText: c(tintText, other.tintText),
      hero: c(hero, other.hero),
      heroMuted: c(heroMuted, other.heroMuted),
      danger: c(danger, other.danger),
      dangerTint: c(dangerTint, other.dangerTint),
      switchOff: c(switchOff, other.switchOff),
      navBg: c(navBg, other.navBg),
      onbBg: c(onbBg, other.onbBg),
      glow: c(glow, other.glow),
      inputBg: c(inputBg, other.inputBg),
      scrim: c(scrim, other.scrim),
      mapLand: c(mapLand, other.mapLand),
      mapRoad: c(mapRoad, other.mapRoad),
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
    );
  }
}

extension AppTokensContext on BuildContext {
  AppTokens get tokens => Theme.of(this).extension<AppTokens>()!;
}
