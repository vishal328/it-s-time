import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/l10n.dart';
import 'core/l10n/language.dart';
import 'core/providers.dart';
import 'core/push/push_providers.dart';
import 'core/realtime/realtime_manager.dart';
import 'core/router/router.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/vibra_typography.dart';

TextTheme _textTheme(Color ink, Color muted) => VibraType.textTheme(ink: ink, muted: muted);

class VibraApp extends ConsumerWidget {
  const VibraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Push: Firebase, device registration and tap handling (does nothing without a Firebase app).
    ref.watch(pushStartupProvider);
    // One Socket.IO connection while signed in and in the foreground (D-01).
    ref.watch(realtimeProvider);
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
      theme: vibraTheme(Brightness.light, _textTheme),
      darkTheme: vibraTheme(Brightness.dark, _textTheme),
      themeMode: themeMode,
      routerConfig: router,
      builder: (context, child) {
        final theme = Theme.of(context);
        return L10nScope(
          l10n: l10n,
          child: Theme(
            // Taller lines and no negative tracking for hi, gu and ja.
            data: theme.copyWith(textTheme: VibraType.forLocale(theme.textTheme, l10n.locale)),
            child: MediaQuery.withClampedTextScaling(minScaleFactor: 1.0, maxScaleFactor: 1.3, child: child!),
          ),
        );
      },
    );
  }
}

/// The app theme for one brightness (tests and previews).
ThemeData vibraThemeFor(Brightness b) => vibraTheme(b, _textTheme);
