// Vibra colour tokens, light (exactly the prototype's :root) and dark (new, same hues).
// Put in app/lib/core/theme/. Widgets read colours only through context.colors, never hex literals.
//   final c = context.colors;  Container(color: c.card)
import 'package:flutter/material.dart';

import '../ui/swipe_back.dart';

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.primary,
    required this.primaryDark,
    required this.primaryText,
    required this.pink,
    required this.lav,
    required this.lav2,
    required this.ink,
    required this.muted,
    required this.subtle,
    required this.line,
    required this.bg,
    required this.card,
    required this.cardAlt,
    required this.online,
    required this.gold,
    required this.danger,
    required this.chipText,
    required this.navInactive,
    required this.bubbleTheirs,
    required this.toast,
    // Added in F-08 from the prototype's component CSS (segment, sheet grab, tags, soft chips, shadows).
    required this.onPrimary,
    required this.segmentBg,
    required this.grab,
    required this.tagText,
    required this.tagChipText,
    required this.softBorder,
    required this.shadow,
    required this.scrim,
    // Added in A-04: onboarding progress track (.progress i).
    required this.stepTrack,
    // Added in P-04: private-tag note (.privnote), "Only you" lock, vibe pill (.vibe-pill), list divider (.mi + .mi).
    required this.privateNoteBg,
    required this.privateNoteText,
    required this.privateLock,
    required this.vibePillBg,
    required this.vibePillText,
    required this.rowDivider,
    // Added in E-01: the "Following" state of .follow-btn (.follow-btn.on).
    required this.followOnBg,
  });
  final Color primary,
      primaryDark,
      primaryText,
      pink,
      lav,
      lav2,
      ink,
      muted,
      subtle,
      line,
      bg,
      card,
      cardAlt,
      online,
      gold,
      danger,
      chipText,
      navInactive,
      bubbleTheirs,
      toast,
      onPrimary,
      segmentBg,
      grab,
      tagText,
      tagChipText,
      softBorder,
      shadow,
      scrim,
      stepTrack,
      privateNoteBg,
      privateNoteText,
      privateLock,
      vibePillBg,
      vibePillText,
      rowDivider,
      followOnBg;

  /// Welcome's floating avatars: 0 10px 30px rgba(40,10,90,.25). Same in both themes.
  static const welcomeAvatarShadow = BoxShadow(color: Color(0x40280A5A), offset: Offset(0, 10), blurRadius: 30);

  /// Gender badge (.gender.f / .m / .n): background and symbol colours. Same in both themes.
  static const genderBadge = <String, (Color, Color)>{
    'f': (Color(0xFFFDE7F1), Color(0xFFF472B6)),
    'm': (Color(0xFFE0EEFF), Color(0xFF3B82F6)),
    'n': (Color(0xFFF3E8FF), Color(0xFF9333EA)),
  };

  /// "N tags in common" card (#F0FDF4, text #16A34A).
  static const commonCardBg = Color(0xFFF0FDF4);
  static const commonCardText = Color(0xFF16A34A);

  /// The vibe cards (Set your vibe): each vibe its own bright two-colour gradient, white text on it.
  /// Same in light and dark (the cards are their own colour either way).
  static const vibeCards = <String, (Color, Color)>{
    'wanna-chat': (Color(0xFF8B5CF6), Color(0xFFEC4899)),
    'new-friends': (Color(0xFFFB923C), Color(0xFFF43F5E)),
    'romantic-mood': (Color(0xFFF43F5E), Color(0xFFEC4899)),
    'low-mood': (Color(0xFF3B82F6), Color(0xFF6366F1)),
    'super-bored': (Color(0xFF14B8A6), Color(0xFF3B82F6)),
    'overthinking': (Color(0xFF6366F1), Color(0xFF8B5CF6)),
    'party-mood': (Color(0xFFEC4899), Color(0xFFF59E0B)),
    'deep-talks': (Color(0xFF312E81), Color(0xFF7C3AED)),
  };
  // R-04: chat streak flame (a warm orange, readable on light and dark cards).
  static const streakFlame = Color(0xFFF97316);

  /// "Online" after the place on S07 (#16A34A).
  static const onlineText = Color(0xFF16A34A);

  /// Profile hero rb on the gradient (.hero .bar .rb): white 22 %.
  static const heroButton = Color(0x38FFFFFF);

  /// Onboarding S03 avatar: 0 18px 50px rgba(137,92,246,.3).
  static const onboardingAvatarShadow = BoxShadow(color: Color(0x4D895CF6), offset: Offset(0, 18), blurRadius: 50);

  /// Avatar Studio stage avatar: 0 14px 40px rgba(137,92,246,.25).
  /// S32 Match background (.match-bg: radial #3B2A7A → #15112A), its glass buttons (white 12–14 %) and the
  /// radar rings (rgba(181,123,247,.5)). Same in both themes.
  static const matchBgInner = Color(0xFF3B2A7A);
  static const matchBgOuter = Color(0xFF15112A);
  static const matchGlass = Color(0x24FFFFFF);
  static const matchRing = Color(0x80B57BF7);
  static const matchGlow = Color(0x80F472B6);
  static const matchMeRing = Color(0x80895CF6);

  /// The full-screen photo viewer's background (C-05). Same in both themes.
  static const photoViewerBg = Color(0xFF000000);

  /// Mixed into the profile band's gradient (30%) so white counts and labels on it stay readable
  /// (at least 4.45:1 even at the pink end, where plain white on the brand gradient is only 2.6:1).
  static const bandShade = Color(0xFF1E1B2E);

  /// E-04: the "1/3" counter on a post's photos (black 45 %). Same in both themes.
  static const photoCounterBg = Color(0x73000000);

  /// E-05: a liked post's like button (.liked: #E11D48 on #FFF1F3). Same in both themes.
  static const likedBg = Color(0xFFFFF1F3);

  /// My posts carousel: the shade under the text on a photo card (black 72 % to clear), the glass heart
  /// button and the "See more" bar (black 45 %). Same in both themes: they always sit on a photo.
  static const postCardScrim = Color(0xB8000000);
  static const postCardScrimClear = Color(0x00000000);
  static const postCardGlass = Color(0x33FFFFFF);
  static const postCardBar = Color(0x73000000);

  /// S24 Settings: the tinted squares behind Privacy (#ECFDF3, green icon) and Notifications (#FEF3C7,
  /// amber icon). Same in both themes.
  static const settingsPrivacyTint = Color(0xFFECFDF3);
  static const settingsPrivacyIcon = Color(0xFF16A34A);
  static const settingsNotifyTint = Color(0xFFFEF3C7);
  static const settingsNotifyIcon = Color(0xFFD97706);

  /// Block list (#FFE4E6, red icon) and Account (#F3F4F6, grey icon).
  static const settingsBlockTint = Color(0xFFFFE4E6);
  static const settingsBlockIcon = Color(0xFFE11D48);
  static const settingsNeutralTint = Color(0xFFF3F4F6);
  static const settingsNeutralIcon = Color(0xFF55516B);

  /// Edit profile (#EDE9FE), Change avatar / About (#FCE7F3), My tags (#E0F2FE), Help center (#F3E8FF).
  static const settingsLavTint = Color(0xFFEDE9FE);
  static const settingsPinkTint = Color(0xFFFCE7F3);
  static const settingsBlueTint = Color(0xFFE0F2FE);
  static const settingsBlueIcon = Color(0xFF0284C7);
  static const settingsPurpleTint = Color(0xFFF3E8FF);
  static const settingsPurpleIcon = Color(0xFF9333EA);

  /// E-08: S20's progress track on the gradient (white 30 %) and the profile row's 🏆 square (#FEF3C7).
  /// Same in both themes.
  static const achievementTrack = Color(0x4DFFFFFF);
  static const achievementTint = Color(0xFFFEF3C7);

  /// The trophy on that square and on Explore's challenge banner (amber, #D97706).
  static const achievementIcon = Color(0xFFD97706);

  /// S-05: an unread row in S19 (#FBF9FF). Same in both themes.
  static const notificationUnreadBg = Color(0xFFFBF9FF);

  /// .toggle: off track (#DDDBE5), the white knob and its shadow (0 1px 3px rgba(0,0,0,.2)). Same in both themes.
  static const toggleOff = Color(0xFFDDDBE5);
  static const toggleKnob = Color(0xFFFFFFFF);
  static const toggleKnobShadow = BoxShadow(color: Color(0x33000000), offset: Offset(0, 1), blurRadius: 3);

  /// S13 system rows (.sys: #6D5BB5 on lav2) and "You both like" (#ECFDF3, #15803D). Same in both themes.
  static const sysText = Color(0xFF6D5BB5);
  static const sysCommonBg = Color(0xFFECFDF3);
  static const sysCommonText = Color(0xFF15803D);

  /// E-09 SOULMATE: the bar behind the letters on S13 (#FBFAFF), a locked letter (#CFCBDB on white),
  /// a locked step in the sheet (#C8C5D3) and S11's empty progress segment (.soulbar i, #ECE9F5).
  /// Same in both themes.
  static const soulBarBg = Color(0xFFFBFAFF);
  static const soulLetterOff = Color(0xFFCFCBDB);
  static const soulStepOff = Color(0xFFC8C5D3);
  static const soulSegmentOff = Color(0xFFECE9F5);

  /// S11 requests banner (.req-banner, #FFF6E5) and its text. Same in both themes.
  static const requestBannerBg = Color(0xFFFFF6E5);
  static const requestBannerText = Color(0xFF1E1B2E);
  static const requestBannerMuted = Color(0xFF6B6782);

  /// S06 vibe button (.vibe-fab): 0 10px 26px rgba(137,92,246,.45). Same in both themes.
  static const vibeFabShadow = BoxShadow(color: Color(0x73895CF6), offset: Offset(0, 10), blurRadius: 26);

  /// The in-app message banner floating over any screen.
  static const bannerShadow = BoxShadow(color: Color(0x2E280A5A), offset: Offset(0, 8), blurRadius: 24);

  static const studioAvatarShadow = BoxShadow(color: Color(0x40895CF6), offset: Offset(0, 14), blurRadius: 40);

  /// The native splash background (Android and iOS launch screens), where the launch intro starts.
  static const splash = Color(0xFF9A68F6);

  /// The white "v." mark and wordmark on the splash.
  static const splashMark = Color(0xFFFFFFFF);

  /// Brand gradient (135deg). Same in both themes.
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF895CF6), Color(0xFFB57BF7), Color(0xFFF472B6)],
    stops: [0, .55, 1],
  );

  static const light = AppColors(
    primary: Color(0xFF895CF6),
    primaryDark: Color(0xFF6D3FE0),
    primaryText: Color(0xFF895CF6),
    pink: Color(0xFFF472B6),
    lav: Color(0xFFF4F0FF),
    lav2: Color(0xFFE9E1FF),
    ink: Color(0xFF1A1530),
    muted: Color(0xFF8B87A0),
    subtle: Color(0xFFC4C0D3),
    line: Color(0xFFEEEBF6),
    bg: Color(0xFFF8F6FD),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFF7F5FC),
    online: Color(0xFF22C55E),
    gold: Color(0xFFFCD34D),
    danger: Color(0xFFE11D48),
    chipText: Color(0xFF55516B),
    navInactive: Color(0xFFA9A5BA),
    bubbleTheirs: Color(0xFFFFFFFF),
    toast: Color(0xFF15112A),
    onPrimary: Color(0xFFFFFFFF),
    segmentBg: Color(0xFFEDE9F8),
    grab: Color(0xFFE2E0EA),
    tagText: Color(0xFF5C4BA8),
    tagChipText: Color(0xFF3F3B55),
    softBorder: Color(0xFFD6C8FF),
    shadow: Color(0x0D462896),
    scrim: Color(0x73140A28),
    stepTrack: Color(0xFFE6E2F2),
    privateNoteBg: Color(0xFFFFF8E6),
    privateNoteText: Color(0xFF7A5A00),
    privateLock: Color(0xFFB45309),
    vibePillBg: Color(0xFFFFF1F8),
    vibePillText: Color(0xFFDB2777),
    rowDivider: Color(0xFFF4F2F9),
    followOnBg: Color(0xFFF3F2F7),
  );

  static const dark = AppColors(
    primary: Color(0xFF895CF6),
    primaryDark: Color(0xFF6D3FE0),
    primaryText: Color(0xFFB9A0FF),
    pink: Color(0xFFF472B6),
    lav: Color(0xFF241D45),
    lav2: Color(0xFF30285E),
    ink: Color(0xFFF3F0FF),
    muted: Color(0xFFA9A3C4),
    subtle: Color(0xFF6E6890),
    line: Color(0xFF2E2850),
    bg: Color(0xFF120F22),
    card: Color(0xFF1C1833),
    cardAlt: Color(0xFF241F40),
    online: Color(0xFF22C55E),
    gold: Color(0xFFFCD34D),
    danger: Color(0xFFFB7185),
    chipText: Color(0xFFD9D4EE),
    navInactive: Color(0xFF7D7799),
    bubbleTheirs: Color(0xFF241F40),
    toast: Color(0xFF2E2850),
    onPrimary: Color(0xFFFFFFFF),
    segmentBg: Color(0xFF241F40),
    grab: Color(0xFF3A3460),
    tagText: Color(0xFFC9B8FF),
    tagChipText: Color(0xFFD9D4EE),
    softBorder: Color(0xFF4A3F80),
    shadow: Color(0x40000000),
    scrim: Color(0x99000000),
    stepTrack: Color(0xFF2E2850),
    privateNoteBg: Color(0xFF3A2E12),
    privateNoteText: Color(0xFFF5D78A),
    privateLock: Color(0xFFF59E0B),
    vibePillBg: Color(0xFF3B1730),
    vibePillText: Color(0xFFF9A8D4),
    rowDivider: Color(0xFF241F40),
    followOnBg: Color(0xFF2A2546),
  );

  @override
  AppColors copyWith() => this;
  @override
  AppColors lerp(AppColors? o, double t) {
    if (o == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      primary: l(primary, o.primary),
      primaryDark: l(primaryDark, o.primaryDark),
      primaryText: l(primaryText, o.primaryText),
      pink: l(pink, o.pink),
      lav: l(lav, o.lav),
      lav2: l(lav2, o.lav2),
      ink: l(ink, o.ink),
      muted: l(muted, o.muted),
      subtle: l(subtle, o.subtle),
      line: l(line, o.line),
      bg: l(bg, o.bg),
      card: l(card, o.card),
      cardAlt: l(cardAlt, o.cardAlt),
      online: l(online, o.online),
      gold: l(gold, o.gold),
      danger: l(danger, o.danger),
      chipText: l(chipText, o.chipText),
      navInactive: l(navInactive, o.navInactive),
      bubbleTheirs: l(bubbleTheirs, o.bubbleTheirs),
      toast: l(toast, o.toast),
      onPrimary: l(onPrimary, o.onPrimary),
      segmentBg: l(segmentBg, o.segmentBg),
      grab: l(grab, o.grab),
      tagText: l(tagText, o.tagText),
      tagChipText: l(tagChipText, o.tagChipText),
      softBorder: l(softBorder, o.softBorder),
      shadow: l(shadow, o.shadow),
      scrim: l(scrim, o.scrim),
      stepTrack: l(stepTrack, o.stepTrack),
      privateNoteBg: l(privateNoteBg, o.privateNoteBg),
      privateNoteText: l(privateNoteText, o.privateNoteText),
      privateLock: l(privateLock, o.privateLock),
      vibePillBg: l(vibePillBg, o.vibePillBg),
      vibePillText: l(vibePillText, o.vibePillText),
      rowDivider: l(rowDivider, o.rowDivider),
      followOnBg: l(followOnBg, o.followOnBg),
    );
  }
}

/// Design colours drawn for the light theme (the prototype's fixed values) with a dark counterpart built
/// from the dark tokens, so the SOULMATE bar, "You both like", the requests banner and toggles do not
/// glow white in dark mode. Read them as context.tones.x.
class Tones {
  const Tones._(this._c, this._dark);
  final AppColors _c;
  final bool _dark;
  Color get soulBarBg => _dark ? _c.card : AppColors.soulBarBg;
  Color get soulLetterOff => _dark ? _c.subtle : AppColors.soulLetterOff;
  Color get soulStepOff => _dark ? _c.subtle : AppColors.soulStepOff;
  Color get soulSegmentOff => _dark ? _c.line : AppColors.soulSegmentOff;
  Color get sysCommonBg => _dark ? _c.online.withValues(alpha: .14) : AppColors.sysCommonBg;
  Color get sysCommonText => _dark ? _c.online : AppColors.sysCommonText;
  Color get requestBannerBg => _dark ? _c.gold.withValues(alpha: .14) : AppColors.requestBannerBg;
  Color get requestBannerText => _dark ? _c.ink : AppColors.requestBannerText;
  Color get requestBannerMuted => _dark ? _c.muted : AppColors.requestBannerMuted;
  Color get toggleOff => _dark ? _c.line : AppColors.toggleOff;
  Color get likedBg => _dark ? _c.pink.withValues(alpha: .16) : AppColors.likedBg;
  Color get settingsPrivacyTint => _dark ? _c.online.withValues(alpha: .16) : AppColors.settingsPrivacyTint;
  Color get settingsNotifyTint => _dark ? _c.gold.withValues(alpha: .18) : AppColors.settingsNotifyTint;
  Color get achievementTint => _dark ? _c.gold.withValues(alpha: .18) : AppColors.achievementTint;
  Color get notificationUnreadBg => _dark ? _c.primary.withValues(alpha: .10) : AppColors.notificationUnreadBg;
}

extension AppColorsX on BuildContext {
  Tones get tones => Tones._(colors, Theme.of(this).brightness == Brightness.dark);
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}

/// Build ThemeData for one brightness. Pair with VibraType.textTheme from vibra_typography.dart.
ThemeData vibraTheme(Brightness b, TextTheme Function(Color ink, Color muted) textTheme) {
  final c = b == Brightness.dark ? AppColors.dark : AppColors.light;
  return ThemeData(
    useMaterial3: true,
    brightness: b,
    fontFamily: 'PlusJakartaSans',
    scaffoldBackgroundColor: c.bg,
    colorScheme: ColorScheme(
      brightness: b,
      primary: c.primary,
      onPrimary: Colors.white,
      secondary: c.pink,
      onSecondary: Colors.white,
      error: c.danger,
      onError: Colors.white,
      surface: c.card,
      onSurface: c.ink,
      outline: c.line,
    ),
    dividerColor: c.line,
    // iPhone and Mac: the Cupertino slide with swipe back from anywhere on the screen. Android keeps
    // its predictive back.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: SwipeBackPageTransitionsBuilder(),
        TargetPlatform.macOS: SwipeBackPageTransitionsBuilder(),
      },
    ),
    textTheme: textTheme(c.ink, c.muted),
    extensions: [c],
  );
}
// MaterialApp(theme: vibraTheme(Brightness.light, ...), darkTheme: vibraTheme(Brightness.dark, ...),
//             themeMode: user setting System / Light / Dark, stored locally)
