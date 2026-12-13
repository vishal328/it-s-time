import 'package:flutter/material.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Design phone: 390 x 844 at 2x.
Future<void> setPhoneSize(WidgetTester tester) async {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2;
  tester.view.padding = const FakeViewPadding(top: 88, bottom: 0);
  addTearDown(tester.view.reset);
}

Future<SharedPreferences> fakePrefs([Map<String, Object> values = const {}]) {
  SharedPreferences.setMockInitialValues(values);
  return SharedPreferences.getInstance();
}

/// Pumps [screen] inside the app's theme and localizations.
Future<ProviderContainer> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Map<String, Object> prefs = const {'locale': 'en'},
  ThemeMode themeMode = ThemeMode.light,
  List<Override> overrides = const [],
}) async {
  final p = await fakePrefs(prefs);
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(p), ...overrides],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          locale: ref.watch(profileProvider).locale ?? const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          navigatorObservers: [ScreenObserver()],
          home: screen,
        ),
      ),
    ),
  );
  await tester.pump();
  return container;
}

/// Lets images and SVGs decode (they load off the fake clock).
/// With [settle] false it only pumps, for screens with a running ticker.
Future<void> settleAssets(WidgetTester tester, {bool settle = true}) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      final image = (element.widget as Image).image;
      await precacheImage(image, element);
    }
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 16));
  }
}
