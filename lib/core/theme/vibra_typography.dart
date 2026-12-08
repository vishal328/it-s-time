// Vibra type system. Source of truth: vibra_v5.html prototype (Plus Jakarta Sans).
// Bundle the static TTFs (Regular 400, Medium 500, SemiBold 600, Bold 700, ExtraBold 800)
// under assets/fonts/ and declare them in pubspec.yaml as family "PlusJakartaSans".
// Hindi, Gujarati and Japanese fall back to the platform's system fonts (Noto / Hiragino),
// so nothing extra is bundled. See vibra-typography page for the rules.
import 'package:flutter/material.dart';

abstract final class VibraType {
  static const family = 'PlusJakartaSans';

  // Role                       size  weight  tracking  line-height  where in the prototype
  static const emojiFab = TextStyle(fontSize: 26, height: 1.1); // my vibe emoji on S06's vibe button
  static const emojiHero = TextStyle(fontSize: 48, height: 1.2); // big emoji above a modal title (Allow location?)
  static const display = TextStyle(
    fontFamily: family,
    fontSize: 46,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.5,
    height: 1.05,
  ); // welcome logo text
  static const statLarge = TextStyle(
    fontFamily: family,
    fontSize: 34,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.8,
    height: 1.1,
  ); // VIP / wallet big numbers
  static const titleLarge = TextStyle(
    fontFamily: family,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
    height: 1.1,
  ); // tab screen titles (Discover, Chats)
  static const titleMedium = TextStyle(
    fontFamily: family,
    fontSize: 24,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.4,
    height: 1.2,
  ); // profile name
  static const onboardingTitle = TextStyle(
    fontFamily: family,
    fontSize: 27,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    height: 1.2,
  ); // .ob-title
  static const fieldLabel = TextStyle(
    fontFamily: family,
    fontSize: 13,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.5,
    height: 1.3,
  ); // label.lb (uppercase)
  static const stat = TextStyle(
    fontFamily: family,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    height: 1.2,
  ); // .statcards b
  static const lead = TextStyle(
    fontFamily: family,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.26,
  ); // welcome tagline
  static const bodyLarge = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    letterSpacing: 0,
    height: 1.26,
  ); // welcome subline
  static const titleSmall = TextStyle(
    fontFamily: family,
    fontSize: 20,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
    height: 1.25,
  ); // sub-page header, sheet title
  static const headline = TextStyle(
    fontFamily: family,
    fontSize: 17,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.1,
    height: 1.3,
  ); // section headers, tile titles
  static const button = TextStyle(
    fontFamily: family,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    letterSpacing: 0,
    height: 1.2,
  ); // primary buttons
  static const bodyStrong = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.4,
  ); // list rows, names on cards
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.4,
  ); // chat bubbles, inputs, posts
  static const label = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    letterSpacing: 0,
    height: 1.3,
  ); // chips, segments, small buttons
  static const note = TextStyle(
    fontFamily: family,
    fontSize: 14,
    fontWeight: FontWeight.w500,
    letterSpacing: 0,
    height: 1.4,
  ); // sheet explanations (p.muted 14px)
  static const bodySmall = TextStyle(
    fontFamily: family,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.4,
  ); // meta, tags, notes
  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0,
    height: 1.35,
  ); // timestamps, card meta
  static const overline = TextStyle(
    fontFamily: family,
    fontSize: 12,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.8,
    height: 1.3,
  ); // UPPERCASE group labels
  static const micro = TextStyle(
    fontFamily: family,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 0.1,
    height: 1.25,
  ); // tab bar labels, small tags
  static const badge = TextStyle(
    fontFamily: family,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 0.3,
    height: 1.2,
  ); // counters, pills

  /// Material TextTheme so stock widgets pick up the right roles.
  static TextTheme textTheme({Color ink = const Color(0xFF1A1530), Color muted = const Color(0xFF8B87A0)}) => TextTheme(
    displayLarge: display.copyWith(color: ink),
    displayMedium: statLarge.copyWith(color: ink),
    headlineLarge: titleLarge.copyWith(color: ink),
    headlineMedium: titleMedium.copyWith(color: ink),
    headlineSmall: titleSmall.copyWith(color: ink),
    titleLarge: headline.copyWith(color: ink),
    titleMedium: bodyStrong.copyWith(color: ink),
    titleSmall: label.copyWith(color: ink),
    bodyLarge: body.copyWith(color: ink),
    bodyMedium: bodySmall.copyWith(color: ink),
    bodySmall: caption.copyWith(color: muted),
    labelLarge: button.copyWith(color: ink),
    labelMedium: overline.copyWith(color: muted),
    labelSmall: micro.copyWith(color: muted),
  );

  /// Scripts like Devanagari, Gujarati and Japanese need more vertical room and
  /// never take negative tracking. Apply when the active locale is hi, gu or ja.
  static TextTheme forLocale(TextTheme t, Locale locale) {
    const tall = {'hi', 'gu', 'ja'};
    if (!tall.contains(locale.languageCode)) return t;
    TextStyle? fix(TextStyle? s) =>
        s?.copyWith(letterSpacing: (s.letterSpacing ?? 0) < 0 ? 0 : s.letterSpacing, height: ((s.height ?? 1.3) + 0.15).clamp(1.25, 1.7));
    return t.copyWith(
      displayLarge: fix(t.displayLarge),
      displayMedium: fix(t.displayMedium),
      headlineLarge: fix(t.headlineLarge),
      headlineMedium: fix(t.headlineMedium),
      headlineSmall: fix(t.headlineSmall),
      titleLarge: fix(t.titleLarge),
      titleMedium: fix(t.titleMedium),
      titleSmall: fix(t.titleSmall),
      bodyLarge: fix(t.bodyLarge),
      bodyMedium: fix(t.bodyMedium),
      bodySmall: fix(t.bodySmall),
      labelLarge: fix(t.labelLarge),
      labelMedium: fix(t.labelMedium),
      labelSmall: fix(t.labelSmall),
    );
  }
}

// In MaterialApp.builder, cap system text scaling so layouts built for the prototype hold:
//   MediaQuery.withClampedTextScaling(minScaleFactor: 1.0, maxScaleFactor: 1.3, child: child!)
