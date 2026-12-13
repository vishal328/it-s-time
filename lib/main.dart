import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/constant/constant.dart';
import 'package:its_time/firebase_options.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/constant/app_utility/app_navigation.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/l10n/app_localizations.dart';
import 'package:its_time/modules/alarms/alarm_engine.dart';
import 'package:its_time/modules/alarms/alarm_repository.dart';
import 'package:its_time/modules/alarms/alarm_ring_screen.dart';
import 'package:its_time/modules/location_alarms/location_alarm.dart';
import 'package:its_time/modules/location_alarms/location_arrived_screen.dart';
import 'package:its_time/modules/location_alarms/location_list_screen.dart';
import 'package:its_time/modules/location_alarms/location_repository.dart';
import 'package:its_time/modules/location_alarms/location_services.dart';
import 'package:its_time/modules/planner/task_repository.dart';
import 'package:its_time/modules/reminders/reminder_actions.dart';
import 'package:its_time/modules/reminders/reminder_repository.dart';
import 'package:its_time/modules/reminders/reminder_scheduler.dart';
import 'package:its_time/modules/location_alarms/location_tracking_screen.dart';
import 'package:its_time/services/live_activity/android_live_activity_service.dart';
import 'package:its_time/services/live_activity/ios_live_activity_service.dart';
import 'package:its_time/services/live_activity/live_activity_coordinator.dart';
import 'package:its_time/services/live_activity/live_activity_service.dart';
import 'package:its_time/services/live_activity/live_commands.dart';
import 'package:its_time/services/notification_service.dart';
import 'package:its_time/services/notification_texts.dart';
import 'package:its_time/common/widgets/main_shell.dart';
import 'package:its_time/modules/splash_screen/splash_screen_view.dart';
import 'package:its_time/services/locale_service.dart';
import 'package:its_time/services/profile_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:its_time/services/telemetry/screen_tracking.dart';
import 'package:its_time/services/telemetry/app_log.dart';
import 'package:its_time/services/telemetry/screen_registry.dart';
import 'package:its_time/services/telemetry/telemetry.dart';
import 'package:its_time/services/cloud/cloud_store.dart';
import 'package:its_time/services/cloud/cloud_sync.dart';
import 'package:its_time/services/cloud/device_id.dart';
import 'package:its_time/services/cloud/user_profile_sync.dart';

Future<void> main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  // Keep the native splash up while saved settings load.
  FlutterNativeSplash.preserve(widgetsBinding: binding);
  _installErrorHandlers();
  registerScreenNames();
  // Like every setup step: time-limited and never fatal. Telemetry stays a
  // no-op when Firebase doesn't start.
  await _step('Firebase', () async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await Telemetry.init();
    _firebaseReady = true;
  });
  Constant.appPreferredOrientation();
  _registerFontLicenses();
  final prefs = await SharedPreferences.getInstance();
  late final ProviderContainer container;
  NotificationTexts texts() => container.read(notificationTextsProvider);
  final engine = _alarmEngine();
  container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      if (_firebaseReady)
        cloudStoreProvider.overrideWithValue(FirebaseCloudStore()),
      alarmEngineProvider.overrideWithValue(engine),
      liveActivityServiceProvider.overrideWithValue(_liveService(texts)),
      reminderSchedulerProvider.overrideWithValue(NotificationService.instance),
      taskSchedulerProvider.overrideWithValue(NotificationService.instance),
      // Location alarms ring like clock alarms (sound, lock screen).
      locationRingerProvider.overrideWithValue(
        AlarmLocationRinger(engine, texts),
      ),
    ],
  );
  // Setup must never keep the user on the splash: each step gets a time
  // limit (it carries on in the background) and a failure is only logged.
  await Telemetry.trace('startup_setup', () async {
    await _step('Notifications', () => _initNotifications(container));
    await _step('Alarms', () => _initAlarms(container));
    await _step('Live activities', () async => _initLiveActivities(container));
  });
  final profile = container.read(profileProvider);
  Telemetry.userProperty(
    'app_language',
    AppLocales.effective(profile.localeCode),
  );
  Telemetry.userProperty('theme_mode', profile.themeMode.name);
  Telemetry.userProperty('first_run_done', '${profile.firstRunDone}');
  runApp(UncontrolledProviderScope(container: container, child: const MyApp()));
  FlutterNativeSplash.remove();
  unawaited(_startCloud(container));
}

bool _firebaseReady = false;

/// Backup and the support profile, after the first frame. No accounts or
/// sign-in of any kind: the phone's [DeviceId] is its key, `users/{id}`.
/// Offline or failing, the app works the same; it's tried again on the
/// next start.
Future<void> _startCloud(ProviderContainer container) async {
  if (!_firebaseReady) return;
  try {
    await FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestWithDeviceCheckFallbackProvider(),
    );
    final store = container.read(cloudStoreProvider);
    if (store is FirebaseCloudStore) {
      store.deviceId = await DeviceId.of(
        container.read(sharedPreferencesProvider),
      );
    }
    await container.read(userProfileSyncProvider).start();
    await container.read(cloudSyncProvider).start();
  } on Object catch (e, st) {
    AppLog.error('Cloud backup not started', e, st);
  }
}

Future<void> _step(String name, Future<void> Function() run) async {
  try {
    await run().timeout(const Duration(seconds: 4));
  } on TimeoutException {
    AppLog.info('$name: still setting up, starting the app anyway');
  } on Object catch (e, st) {
    AppLog.error('$name not set up', e, st);
  }
}

/// Errors anywhere are logged, never fatal. In release a broken widget
/// shows as empty space instead of a grey error box.
void _installErrorHandlers() {
  final present = FlutterError.onError;
  FlutterError.onError = (details) {
    if (kDebugMode) {
      present?.call(details);
    } else {
      debugPrint('Flutter error: ${details.exceptionAsString()}');
    }
    Telemetry.flutterError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    Telemetry.fatal(error, stack, reason: 'uncaught');
    return true;
  };
  if (!kDebugMode) ErrorWidget.builder = (_) => const SizedBox.shrink();
}

/// Reminder notifications: tap the body to open Reminders; Mark done and
/// Snooze tapped while the app is open are handled here, in the
/// background otherwise (see `onReminderActionInBackground`).
Future<void> _initNotifications(ProviderContainer container) async {
  final service = NotificationService.instance;
  void openReminders([String? payload]) {
    final nav = AppNavigation.navigatorKey.currentState;
    if (nav == null || !container.read(profileProvider).firstRunDone) return;
    if (payload != null && payload.startsWith('itstime://')) {
      _openLiveLink(container, payload);
      return;
    }
    const location = NotificationService.locationPayloadPrefix;
    if (payload != null && payload.startsWith(location)) {
      _openArrival(container, payload.substring(location.length));
      return;
    }
    nav.popUntil((r) => r.isFirst);
    final isTask =
        payload?.startsWith(NotificationService.taskPayloadPrefix) ?? false;
    AppNavigation.openReminders(nav.context, planner: isTask);
  }

  try {
    await service.init(
      texts: container.read(notificationTextsProvider),
      onOpen: openReminders,
      onAction: (response) async {
        if (LiveCommand.isLive(response.actionId)) {
          await container
              .read(liveActivityCoordinatorProvider)
              .apply(
                LiveCommand(
                  response.actionId!,
                  id: LiveLinks.idOf(response.payload),
                  at: AppUtils.now(),
                ),
              );
          return;
        }
        await ReminderActions.handle(
          prefs: container.read(sharedPreferencesProvider),
          actionId: response.actionId,
          reminderId: response.payload,
          scheduler: service,
          now: AppUtils.now(),
        );
        container.invalidate(remindersProvider);
      },
    );
    // Keep the repository listened to (Riverpod pauses unlistened
    // providers), so a language change re-schedules right away.
    container.listen(remindersProvider, (_, _) {});
    container.listen(tasksProvider, (_, _) {});
    // Location alarms: keep watching while one is on; show the arrival
    // screen when one rings with the app open.
    container.listen(locationTrackerProvider.select((s) => s.arrival), (
      before,
      arrival,
    ) {
      if (arrival != null && arrival != before) {
        _openArrival(container, arrival.alarm.id);
      }
    });
    final launch = await service.launchResponse();
    if (launch != null && launch.actionId == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => openReminders(launch.payload),
      );
    }
  } on Object catch (e, st) {
    // Never block the app on notifications.
    AppLog.error('Notifications not set up', e, st);
  }
}

/// The `alarm` plugin on phones; a memory stand-in elsewhere.
AlarmEngine _alarmEngine() {
  if (kIsWeb) return MemoryAlarmEngine();
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS || TargetPlatform.android => PluginAlarmEngine(),
    _ => MemoryAlarmEngine(),
  };
}

/// Alarms: arm what's on (again on every return to the app, so missed
/// changes catch up) and show the ring screen while one rings, including
/// when the alarm itself opened the app.
Future<void> _initAlarms(ProviderContainer container) async {
  try {
    await container
        .read(alarmEngineProvider)
        .init(container.read(notificationTextsProvider));
  } on Object catch (e, st) {
    AppLog.error('Alarms not set up', e, st);
  }
  final repo = container.read(alarmsProvider.notifier);
  container.listen(alarmsProvider, (_, _) {});
  unawaited(repo.resync());
  AppLifecycleListener(onResume: repo.resync);
  container.listen(
    ringingAlarmIdsProvider,
    (_, ids) => _showRinging(container, ids.value ?? const {}),
  );
  WidgetsBinding.instance.addPostFrameCallback(
    (_) =>
        _showRinging(container, container.read(alarmEngineProvider).ringingNow),
  );
}

final _ringShown = <int>{};

void _showRinging(ProviderContainer container, Set<int> ids) {
  _ringShown.retainAll(ids);
  final nav = AppNavigation.navigatorKey.currentState;
  if (nav == null || !container.read(profileProvider).firstRunDone) return;
  for (final id in ids) {
    if (!_ringShown.add(id)) continue;
    final place = container
        .read(locationAlarmsProvider)
        .where((a) => a.notificationId == id)
        .firstOrNull;
    if (place != null) {
      _showArrival(nav, place, place.lastRangAt ?? AppUtils.now());
      continue;
    }
    nav.push(
      appRoute<void>(
        AlarmRingScreen(notificationId: id),
        fullscreenDialog: true,
      ),
    );
  }
}

/// Live Activities (iOS) or ongoing notifications (Android).
LiveActivityService _liveService(NotificationTexts Function() texts) {
  if (kIsWeb) return const NoopLiveActivityService();
  return switch (defaultTargetPlatform) {
    TargetPlatform.iOS => IosLiveActivityService(texts),
    TargetPlatform.android => AndroidLiveActivityService(texts),
    _ => const NoopLiveActivityService(),
  };
}

/// Keeps the activities in step, applies their buttons and opens their
/// links.
void _initLiveActivities(ProviderContainer container) {
  container.listen(liveActivityCoordinatorProvider, (_, _) {});
  final coordinator = container.read(liveActivityCoordinatorProvider)
    ..onLink = (link) => _openLiveLink(container, link);
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
    LiveNativeBridge(
      onCommand: coordinator.apply,
      onLink: (link) => _openLiveLink(container, link),
    ).start();
  }
}

/// itstime://stopwatch, itstime://location[/<id>], itstime://alarms.
void _openLiveLink(ProviderContainer container, String link) {
  final nav = AppNavigation.navigatorKey.currentState;
  final uri = Uri.tryParse(link);
  if (nav == null ||
      uri == null ||
      uri.scheme != 'itstime' ||
      !container.read(profileProvider).firstRunDone) {
    return;
  }
  nav.popUntil((r) => r.isFirst);
  switch (uri.host) {
    case 'stopwatch':
      AppNavigation.openStopwatch(nav.context);
    case 'location':
      final id = LiveLinks.idOf(link);
      final known =
          id.isNotEmpty &&
          container.read(locationAlarmsProvider.notifier).byId(id) != null;
      nav.push(
        appRoute<void>(
          known
              ? LocationTrackingScreen(alarmId: id)
              : const LocationListScreen(),
        ),
      );
    default:
      AppNavigation.openAlarms(nav.context);
  }
}

/// The ring screen for [alarm], unless it's up already.
void _showArrival(NavigatorState nav, LocationAlarm alarm, DateTime at) {
  if (LocationArrivedScreen.isShowing(alarm.id)) return;
  unawaited(LocationArrivedScreen.open(nav.context, alarm, at: at));
}

/// The ring screen for location alarm [id] if it rang in the last hour,
/// else the location alarm list.
void _openArrival(ProviderContainer container, String id) {
  final nav = AppNavigation.navigatorKey.currentState;
  if (nav == null || !container.read(profileProvider).firstRunDone) return;
  final alarm = container.read(locationAlarmsProvider.notifier).byId(id);
  final rang = alarm?.lastRangAt;
  final recent =
      rang != null &&
      AppUtils.now().difference(rang) < const Duration(hours: 1);
  if (recent) {
    _showArrival(nav, alarm!, rang);
    return;
  }
  nav.push(appRoute<void>(const LocationListScreen()));
}

/// Bundled Noto fonts are OFL: list them on the licences page.
void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (pkg, file) in const [
      ('Noto Sans Devanagari', 'NotoSansDevanagari_OFL.txt'),
      ('Noto Sans Gujarati', 'NotoSansGujarati_OFL.txt'),
      ('Noto Sans JP', 'NotoSansJP_OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        pkg,
      ], await rootBundle.loadString('assets/licenses/$file'));
    }
  });
}

final _screenObserver = ScreenObserver();

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(profileProvider.select((p) => p.locale));
    final themeMode = ref.watch(profileProvider.select((p) => p.themeMode));

    return MaterialApp(
      title: Constant.appName,
      navigatorKey: AppNavigation.navigatorKey,
      navigatorObservers: [_screenObserver],
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      localeListResolutionCallback: resolveLocale,
      home: const StartupGate(),
    );
  }

  /// Follow the phone when its language is one of ours, else English.
  /// Called with `[locale]` when a language is saved, so `intl` is kept in
  /// step here for both cases (including a phone language change).
  static Locale resolveLocale(
    List<Locale>? device,
    Iterable<Locale> supported,
  ) {
    final code = AppLocales.phoneCode(device ?? const <Locale>[]);
    AppLocales.applyIntl(code);
    return Locale(code);
  }
}

/// First run: brand splash and the setup flow. Afterwards: Home directly
/// (the native splash covers loading).
class StartupGate extends ConsumerWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final done = ref.read(profileProvider).firstRunDone;
    return done ? const MainShell() : const SplashScreenView();
  }
}
