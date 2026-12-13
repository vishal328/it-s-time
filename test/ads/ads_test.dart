// Ads. Done when: each placement gets the right ad unit (test units in debug, admin's, built-in, or
// none); the admin switch off means nothing loads or shows; full-screen ads are preloaded, fall back to
// the general placement, expire, respect their cooldowns and never stack; a rewarded ad at the match
// limit asks the server for one more match and searches again.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/core/providers.dart';
import 'package:vibra_app/core/router/router.dart';
import 'package:vibra_app/core/config/config_repository.dart';
import 'package:vibra_app/core/auth/session.dart';
import 'package:vibra_app/core/api/generated/vibra_api.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vibra_app/features/ads/ad_placement.dart';
import 'package:vibra_app/features/ads/ads_controller.dart';
import 'package:vibra_app/features/ads/ad_widgets.dart';
import 'package:vibra_app/features/ads/ads_sdk.dart';

import '../chats/chat_list_test.dart' show uid;
import '../helpers.dart';
import '../match/match_test.dart' show FakeMatch, finishSearch;
import '../profile/profile_test.dart' show FakeProfile, tapKey;

class _Config extends ConfigNotifier {
  _Config(this.on, [this.off = const [], this.every = const {}]);
  final bool on;
  final List<String> off;
  final Map<String, int> every;
  @override
  Future<LoadedConfig> build() async => LoadedConfig(
    config: PublicConfig.fromJson(publicConfig(ads: on, adsOff: off, nativeEveryBy: every)),
    source: ConfigSource.network,
  );
}

class FakeAd implements FullScreenAd {
  FakeAd(this.unit, this.loadedAt, {this.rewards = false});
  final String unit;
  final bool rewards;
  @override
  final DateTime loadedAt;
  bool disposed = false;
  int shown = 0;

  @override
  Future<bool> show({required void Function() onImpression, required void Function() onReward}) async {
    shown++;
    onImpression();
    if (rewards) onReward();
    return true;
  }

  @override
  void dispose() => disposed = true;
}

class FakeSdk implements AdsSdk {
  final log = <String>[];
  final loads = <String>[];
  bool fill = true;
  DateTime now = DateTime(2026, 12, 13, 9);

  /// Formats that fill (empty: all).
  Set<AdFormat> only = {};

  @override
  Future<void> consent() async => log.add('consent');

  @override
  Future<void> init() async => log.add('init');

  @override
  Future<FullScreenAd?> load(AdFormat format, String unit) async {
    loads.add(unit);
    if (!fill || (only.isNotEmpty && !only.contains(format))) return null;
    return FakeAd(unit, now, rewards: format == AdFormat.rewarded);
  }
}

/// Waits for [f] while letting the app run (a plain await never gets a turn here).
Future<T> done<T>(WidgetTester tester, Future<T> f) async {
  late T value;
  var finished = false;
  Object? error;
  unawaited(
    f.then(
      (v) {
        value = v;
        finished = true;
      },
      onError: (Object e) {
        error = e;
        finished = true;
      },
    ),
  );
  for (var i = 0; i < 50 && !finished; i++) {
    await tester.pump();
  }
  expect(finished, isTrue, reason: 'still waiting');
  if (error != null) throw error!;
  return value;
}

const _interstitialTest = 'ca-app-pub-3940256099942544/1033173712';

void main() {
  setUpAll(() => adShimmerAnimates = false);
  setUp(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.physicalSize = const Size(1170, 2532);
    view.devicePixelRatio = 3;
  });
  tearDown(() {
    final view = TestWidgetsFlutterBinding.instance.platformDispatcher.views.first;
    view.resetPhysicalSize();
    view.resetDevicePixelRatio();
  });

  group('adUnitFor', () {
    test('debug builds: Google test units only', () {
      expect(
        adUnitFor(AdPlacement.interstitialMatchClose, platform: TargetPlatform.android, admin: const {}, testIds: true),
        _interstitialTest,
      );
      expect(
        adUnitFor(
          AdPlacement.nativeDiscover,
          platform: TargetPlatform.iOS,
          admin: {'native_discover': (android: 'a', ios: 'x')},
          testIds: true,
        ),
        'ca-app-pub-3940256099942544/3986624511',
      );
    });

    test('release: admin first, then the built-in unit, else none', () {
      final admin = {'native_discover': (android: 'ca-app-pub-1/1', ios: '')};
      expect(adUnitFor(AdPlacement.nativeDiscover, platform: TargetPlatform.android, admin: admin, testIds: false), 'ca-app-pub-1/1');
      // iOS has the built-in unit.
      expect(
        adUnitFor(AdPlacement.nativeDiscover, platform: TargetPlatform.iOS, admin: admin, testIds: false),
        'ca-app-pub-4001133323215050/7112686640',
      );
      // Android's built-in units (admin's set none for these).
      expect(
        adUnitFor(AdPlacement.rewardExtraMatch, platform: TargetPlatform.android, admin: admin, testIds: false),
        'ca-app-pub-4001133323215050/6371605561',
      );
      expect(
        adUnitFor(AdPlacement.appOpen, platform: TargetPlatform.android, admin: admin, testIds: false),
        'ca-app-pub-4001133323215050/9003131629',
      );
      // No interstitial unit yet: no ad.
      expect(adUnitFor(AdPlacement.interstitialMatchClose, platform: TargetPlatform.android, admin: admin, testIds: false), isNull);
    });
  });

  Future<({FakeSdk sdk, AdsController ads, dynamic app})> open(
    WidgetTester tester, {
    bool on = true,
    FakeMatch? match,
    List<String>? calls,
  }) async {
    final sdk = FakeSdk();
    final profile = FakeProfile();
    final app = await pumpVibraApp(
      tester,
      server: (o) {
        if (o.path.endsWith('/config')) return FakeResponse(200, publicConfig(ads: on));
        if (o.path.endsWith('/me/ad-rewards')) {
          calls?.add('POST ad-rewards ${jsonDecode(o.data as String)}');
          return const FakeResponse(200, {'granted': true, 'remainingToday': 2});
        }
        if (match != null && o.path.contains('/match/')) return match.call(o);
        return profile.call(o);
      },
      overrides: [adsSdkProvider.overrideWithValue(sdk), adsTestIdsProvider.overrideWithValue(true)],
    );
    await settle(tester);
    final ads = app.container.read(adsControllerProvider.notifier);
    ads.clock = () => sdk.now;
    return (sdk: sdk, ads: ads, app: app);
  }

  testWidgets('ads on: consent, then AdMob starts once', (tester) async {
    final r = await open(tester);
    expect(r.sdk.log, ['consent', 'init']);
    expect(r.app.container.read(adsControllerProvider).on, isTrue);
  });

  group('controller (unit)', () {
    late FakeSdk sdk;
    late ProviderContainer c;
    late AdsController ads;

    Future<void> make({bool on = true, List<String> off = const []}) async {
      sdk = FakeSdk();
      c = ProviderContainer(
        overrides: [
          adsSdkProvider.overrideWithValue(sdk),
          adsTestIdsProvider.overrideWithValue(true),
          currentUserIdProvider.overrideWithValue('u1'),
          platformProvider.overrideWithValue(TargetPlatform.android),
          configProvider.overrideWith(() => _Config(on, off)),
        ],
      );
      await c.read(configProvider.future);
      ads = c.read(adsControllerProvider.notifier)..clock = () => sdk.now;
      await ads.start();
    }

    tearDown(() => c.dispose());

    test('interstitial: one request for two preloads, shown, reloaded; cooldown; expiry and fallback', () async {
      await make();
      await Future.wait([ads.preload(AdPlacement.interstitialMatchClose), ads.preload(AdPlacement.interstitialMatchClose)]);
      expect(sdk.loads, [_interstitialTest]);

      expect(await ads.showInterstitial(AdPlacement.interstitialMatchClose), isTrue);
      await pumpEventQueue();
      final m = ads.metrics[AdPlacement.interstitialMatchClose]!;
      expect([m.requests, m.loaded, m.showAttempts, m.impressions], [2, 2, 1, 1]); // reloaded right after

      sdk.now = sdk.now.add(const Duration(seconds: 60));
      expect(await ads.showInterstitial(AdPlacement.interstitialMatchClose), isFalse); // in the 180 s cooldown
      sdk.now = sdk.now.add(const Duration(seconds: 200));
      expect(await ads.showInterstitial(AdPlacement.interstitialMatchClose), isTrue);
      await pumpEventQueue();

      // Cached for longer than 50 minutes: dropped; the general one fills in.
      sdk.now = sdk.now.add(const Duration(minutes: 55));
      await ads.preload(AdPlacement.interstitialGeneral);
      sdk.fill = false;
      expect(await ads.showInterstitial(AdPlacement.interstitialMatchClose), isTrue);
    });

    test('nothing ready: carries on at once (never blocks)', () async {
      await make();
      sdk.fill = false;
      expect(await ads.showInterstitial(AdPlacement.interstitialMatchClose), isFalse);
      expect(await ads.showRewarded(AdPlacement.rewardExtraMatch), isFalse);
    });

    test('rewarded: true only when watched to the end', () async {
      await make();
      await ads.preload(AdPlacement.rewardExtraMatch);
      expect(await ads.showRewarded(AdPlacement.rewardExtraMatch), isTrue);
      expect(ads.metrics[AdPlacement.rewardExtraMatch]!.rewards, 1);
    });

    test('app open: at most once per cooldown, never while blocked', () async {
      await make();
      await ads.preload(AdPlacement.appOpen);
      await ads.onResume(blocked: true);
      expect(ads.metrics[AdPlacement.appOpen]!.impressions, 0);
      await ads.onResume();
      expect(ads.metrics[AdPlacement.appOpen]!.impressions, 1);
      await pumpEventQueue();
      sdk.now = sdk.now.add(const Duration(minutes: 1));
      await ads.onResume(); // in the 300 s cooldown
      expect(ads.metrics[AdPlacement.appOpen]!.impressions, 1);
    });

    test('native ads: each list its own frequency, else the shared one', () async {
      sdk = FakeSdk();
      c = ProviderContainer(
        overrides: [
          adsSdkProvider.overrideWithValue(sdk),
          adsTestIdsProvider.overrideWithValue(true),
          currentUserIdProvider.overrideWithValue('u1'),
          platformProvider.overrideWithValue(TargetPlatform.android),
          configProvider.overrideWith(() => _Config(true, const [], const {'native_feed': 5})),
        ],
      );
      await c.read(configProvider.future);
      ads = c.read(adsControllerProvider.notifier);
      expect(ads.nativeEvery(AdPlacement.nativeFeed), 5);
      expect(ads.nativeEvery(AdPlacement.nativeDiscover), 8); // the shared default
    });

    test('a spot switched off in admin: that spot never loads or shows, the others do', () async {
      await make(off: ['interstitial_match_close']);
      expect(ads.spotOn(AdPlacement.interstitialMatchClose), isFalse);
      expect(await ads.preload(AdPlacement.interstitialMatchClose), isNull);
      expect(await ads.showInterstitial(AdPlacement.interstitialMatchClose), isFalse);
      expect(ads.spotOn(AdPlacement.interstitialMatchRetry), isTrue);
      await ads.preload(AdPlacement.interstitialMatchRetry);
      expect(await ads.showInterstitial(AdPlacement.interstitialMatchRetry), isTrue);
    });

    test("admin's switch off: nothing starts, loads or shows", () async {
      await make(on: false);
      expect(sdk.log, isEmpty);
      expect(await ads.preload(AdPlacement.interstitialMatchClose), isNull);
      expect(await ads.showInterstitial(AdPlacement.interstitialMatchClose), isFalse);
      expect(sdk.loads, isEmpty);
    });
  });

  testWidgets('match limit: watch a rewarded ad, the server grants one more, the search runs again', (tester) async {
    final calls = <String>[];
    final match = FakeMatch()..queue.addAll(['MATCH_LIMIT', null]);
    await open(tester, match: match, calls: calls);
    await tapKey(tester, 'discover-vibe-match');
    await finishSearch(tester);
    expect(find.text("That's all the matches for today. Come back tomorrow."), findsOneWidget);
    expect(find.text('Watch ad · +1 match'), findsOneWidget);
    await tapKey(tester, 'match-reward');
    await finishSearch(tester);
    expect(calls, ['POST ad-rewards {kind: match}']);
    expect(match.paths.where((p) => p.contains('/match/')).length, 2); // searched again
    expect(find.text('No one available right now'), findsOneWidget);
  });

  testWidgets('nobody found: Try again shows an interstitial first, then searches again', (tester) async {
    final match = FakeMatch()..queue.addAll([null, null]);
    final r = await open(tester, match: match);
    final sdk = r.sdk;
    await tapKey(tester, 'discover-vibe-match');
    await finishSearch(tester);
    expect(find.text('No one available right now'), findsOneWidget);
    await tapKey(tester, 'match-again');
    await finishSearch(tester);
    final m = r.ads.metrics[AdPlacement.interstitialMatchRetry]!;
    expect(m.impressions, 1);
    expect(sdk.loads, contains(_interstitialTest));
    expect(match.paths.where((p) => p.contains('/match/')).length, 2); // searched again after the ad
  });

  testWidgets('Viewed me: a few visitors, the rest locked; a watched ad shows more', (tester) async {
    final calls = <String>[];
    var shown = 3;
    final sdk = FakeSdk();
    final profile = FakeProfile();
    Map<String, Object?> visit(int i) => {
      'id': uid(700 + i),
      'handle': 'v$i',
      'displayName': 'Visitor $i',
      'flag': null,
      'avatar': const {'body': 'blob', 'color': '#B9A3F5', 'eyes': 'dots', 'mouth': 'smile', 'top': 'none', 'extra': 'none', 'bg': '#EDE7FF'},
      'via': 'discover',
      'lastViewedAt': DateTime.now().toUtc().toIso8601String(),
      'count': 1,
    };
    final app = await pumpVibraApp(
      tester,
      server: (o) {
        if (o.path.endsWith('/config')) return FakeResponse(200, publicConfig(ads: true));
        if (o.path.endsWith('/me/visitors')) {
          return FakeResponse(200, {
            'items': [for (var i = 0; i < shown; i++) visit(i)],
            'nextCursor': null,
            'locked': 8 - shown,
          });
        }
        if (o.path.endsWith('/me/ad-rewards')) {
          calls.add('POST ad-rewards ${jsonDecode(o.data as String)}');
          shown += 3;
          return const FakeResponse(200, {'granted': true, 'remainingToday': 9});
        }
        return profile.call(o);
      },
      overrides: [adsSdkProvider.overrideWithValue(sdk), adsTestIdsProvider.overrideWithValue(true)],
    );
    await settle(tester);
    sdk.now = DateTime.now();
    app.container.read(adsControllerProvider.notifier).clock = () => sdk.now;
    app.container.read(routerProvider).push('/profile/visitors');
    await settle(tester);
    expect(find.text('Visitor 2'), findsOneWidget);
    expect(find.text('5 more people viewed you'), findsOneWidget);
    expect(find.text('Watch ad · see 3 more'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('visitors-unlock')));
    await tapKey(tester, 'visitors-unlock');
    await settle(tester);
    expect(calls, ['POST ad-rewards {kind: visitors}']);
    expect(find.text('Visitor 5'), findsOneWidget);
    expect(find.text('2 more people viewed you'), findsOneWidget);
    expect(find.text('Watch ad · see 2 more'), findsOneWidget);
  });

  testWidgets('no reward button when ads are off', (tester) async {
    final match = FakeMatch()..queue.add('MATCH_LIMIT');
    await open(tester, on: false, match: match);
    await tapKey(tester, 'discover-vibe-match');
    await finishSearch(tester);
    expect(find.byKey(const Key('match-reward')), findsNothing);
  });

  test('metrics', () {
    final m = AdMetrics()
      ..requests = 4
      ..loaded = 2
      ..impressions = 1;
    expect(m.matchRate, 50);
    expect(m.showRate, 50);
  });
}
