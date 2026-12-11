import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/l10n.dart';
import 'core/l10n/language.dart';
import 'core/offline/offline_banner.dart';
import 'core/providers.dart';
import 'core/push/push_providers.dart';
import 'core/realtime/realtime_manager.dart';
import 'core/router/router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/vibra_typography.dart';
import 'core/ui/launch_intro.dart';
import 'features/chats/presentation/chat_banner.dart';
import 'features/live/home_widgets.dart';

TextTheme _textTheme(Color ink, Color muted) => VibraType.textTheme(ink: ink, muted: muted);

// Built once per brightness (and platform, which a theme fixes when made): a new ThemeData on every
// root rebuild would make every screen that reads the theme rebuild.
final _themes = <(Brightness, TargetPlatform), ThemeData>{};
ThemeData _theme(Brightness b) => _themes[(b, defaultTargetPlatform)] ??= vibraTheme(b, _textTheme);

class VibraApp extends ConsumerWidget {
  const VibraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Push: Firebase, device registration and tap handling (does nothing without a Firebase app).
    // Listened to, not watched: they only need to be alive. Watching would rebuild the whole app on
    // every socket connect, drop and reconnect (each trip to the background).
    ref.listen(pushStartupProvider, (_, _) {});
    // One Socket.IO connection while signed in and in the foreground (D-01).
    ref.listen(realtimeProvider, (_, _) {});
    // A new message while the app is open and you are not in that chat: a banner on top.
    ref.listen(chatBannerProvider, (_, _) {});
    // AN-02: signing out empties the home-screen widgets.
    ref.listen(homeWidgetsSignOutProvider, (_, _) {});
    final themeMode = ref.watch(themeModeProvider).value ?? ThemeMode.system;
    // S-07: the chosen language and its server texts (a switch rebuilds every screen, no restart).
    final lang = ref.watch(appLanguageProvider).value ?? deviceLanguage();
    final l10n = L10n.of(lang, ref.watch(stringsTableProvider(lang)).value ?? const {});
    return MaterialApp.router(
      locale: Locale(lang),
      supportedLocales: [for (final l in L10n.supported) Locale(l)],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      title: 'Vibra',
      debugShowCheckedModeBanner: false,
      theme: _theme(Brightness.light),
      darkTheme: _theme(Brightness.dark),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final theme = Theme.of(context);
        return L10nScope(
          l10n: l10n,
          child: Theme(
            // Taller lines and no negative tracking for hi, gu and ja.
            data: theme.copyWith(textTheme: VibraType.forLocale(theme.textTheme, l10n.locale)),
            child: MediaQuery.withClampedTextScaling(
              minScaleFactor: 1.0,
              maxScaleFactor: 1.3,
              child: LaunchIntro(child: OfflineBanner(child: child!)),
            ),
          ),
        );
      },
    );
  }
}

/// The app theme for one brightness (tests and previews).
ThemeData vibraThemeFor(Brightness b) => _theme(b);
