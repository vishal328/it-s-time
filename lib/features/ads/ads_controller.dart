// Ads: one controller for the whole app. It asks for consent (Google's UMP form, where the law needs
// it), starts AdMob once, keeps one loaded full-screen ad per placement, and shows interstitial,
// rewarded and app-open ads by the rules that keep the show rate high:
//  - preload before it is needed (when a screen opens, and right after the last one closed);
//  - one cached ad per placement, no parallel loads of the same placement;
//  - a cached ad older than 50 minutes is dropped (AdMob's limit is an hour);
//  - nothing ready: the placement's general fallback, else carry on at once (never block the user);
//  - one full-screen ad at a time; cooldowns for interstitial and app open (admin config ads.*).
// Admin's ads.enabled is the master switch: off, nothing loads or shows and the spots collapse.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/auth/session.dart';
import '../../core/providers.dart';
import 'ad_placement.dart';
import 'ads_sdk.dart';

/// A loaded full-screen ad older than this is dropped and loaded again.
const adMaxAge = Duration(minutes: 50);

/// Show-rate counters for one placement (AdMob's dashboard has the money; this has why).
class AdMetrics {
  int requests = 0;
  int loaded = 0;
  int loadFailures = 0;
  int showAttempts = 0;
  int impressions = 0;
  int rewards = 0;

  double get matchRate => requests == 0 ? 0 : loaded * 100 / requests;
  double get showRate => loaded == 0 ? 0 : impressions * 100 / loaded;

  @override
  String toString() =>
      'req $requests, loaded $loaded (${matchRate.toStringAsFixed(0)}%), failed $loadFailures, '
      'shows $showAttempts, impressions $impressions (${showRate.toStringAsFixed(0)}%), rewards $rewards';
}

/// Whether ads may show now: admin's switch is on, and AdMob is started (consent asked).
class AdsState {
  const AdsState({this.enabled = false, this.ready = false});
  final bool enabled;
  final bool ready;
  bool get on => enabled && ready;
}

class AdsController extends Notifier<AdsState> {
  final _cache = <AdPlacement, FullScreenAd>{};
  final _loading = <AdPlacement, Future<FullScreenAd?>>{};
  final metrics = <AdPlacement, AdMetrics>{};
  bool _showing = false;
  bool _starting = false;
  DateTime? _lastInterstitial;
  DateTime? _lastAppOpen;
  DateTime Function() clock = DateTime.now;

  @override
  AdsState build() {
    final signedIn = ref.watch(currentUserIdProvider) != null;
    final enabled = signedIn && (ref.watch(configProvider).value?.config.ads?.enabled ?? false);
    ref.onDispose(_disposeAll);
    if (!enabled) _disposeAll();
    return AdsState(enabled: enabled, ready: stateOrNull?.ready ?? false);
  }

  AdsSdk get _sdk => ref.read(adsSdkProvider);
  bool get fullScreenShowing => _showing;

  void _disposeAll() {
    for (final a in _cache.values) {
      a.dispose();
    }
    _cache.clear();
  }

  /// Asks for consent where needed and starts AdMob (once, when ads are on). Home calls it.
  Future<void> start() async {
    if (!state.enabled || state.ready || _starting) return;
    _starting = true;
    try {
      await _sdk.consent();
      await _sdk.init();
      if (ref.mounted) state = AdsState(enabled: state.enabled, ready: true);
    } catch (e) {
      debugPrint('ads: start failed: $e');
    } finally {
      _starting = false;
    }
  }

  /// Whether [p] may show: ads on, and admin hasn't switched that spot off (config ads.disabled).
  bool spotOn(AdPlacement p) {
    if (!state.on) return false;
    final off = ref.read(configProvider).value?.config.ads?.disabled ?? const <String>[];
    return !off.contains(p.key);
  }

  /// A native ad after every this many rows in [p]'s list (admin: per list, else the shared number).
  int nativeEvery(AdPlacement p) {
    final a = ref.read(configProvider).value?.config.ads;
    return a?.nativeEveryBy[p.key] ?? a?.nativeEvery ?? 8;
  }

  /// The ad unit for [p] here (null: no ad there).
  String? unitFor(AdPlacement p) {
    final units = ref.read(configProvider).value?.config.ads?.units ?? const {};
    return adUnitFor(
      p,
      platform: ref.read(platformProvider),
      admin: {for (final e in units.entries) e.key: (android: e.value.android, ios: e.value.ios)},
      testIds: ref.read(adsTestIdsProvider),
    );
  }

  AdMetrics _m(AdPlacement p) => metrics.putIfAbsent(p, AdMetrics.new);

  /// Loads [p]'s full-screen ad into the cache (no-op when one is ready or loading).
  Future<FullScreenAd?> preload(AdPlacement p) {
    if (!spotOn(p)) return Future.value();
    final cached = _cache[p];
    if (cached != null && clock().difference(cached.loadedAt) < adMaxAge) return Future.value(cached);
    if (cached != null) {
      cached.dispose();
      _cache.remove(p);
    }
    // (A block, not an arrow: whenComplete waits for a returned future, and remove() returns this one.)
    return _loading[p] ??= _load(p).whenComplete(() {
      _loading.remove(p);
    });
  }

  Future<FullScreenAd?> _load(AdPlacement p) async {
    final unit = unitFor(p);
    if (unit == null) return null;
    final m = _m(p);
    m.requests++;
    final ad = await _sdk.load(p.format, unit);
    if (ad == null) {
      m.loadFailures++;
      return null;
    }
    m.loaded++;
    if (!state.on) {
      ad.dispose();
      return null;
    }
    _cache[p] = ad;
    return ad;
  }

  /// The ready ad for [p], else its general fallback's; null when neither is ready.
  FullScreenAd? _take(AdPlacement p) {
    for (final q in {p, p.general}) {
      final a = _cache[q];
      if (a == null) continue;
      if (clock().difference(a.loadedAt) >= adMaxAge) {
        a.dispose();
        _cache.remove(q);
        continue;
      }
      _cache.remove(q);
      return a;
    }
    return null;
  }

  /// Shows [p]'s ad if one is ready and nothing else is on screen; true when it showed (and closed).
  /// Loads the next one right after.
  Future<bool> _show(AdPlacement p, {void Function()? onReward}) async {
    if (!spotOn(p) || _showing) return false;
    final ad = _take(p);
    unawaited(preload(p));
    if (ad == null) return false;
    final m = _m(p);
    m.showAttempts++;
    _showing = true;
    try {
      final shown = await ad.show(
        onImpression: () => m.impressions++,
        onReward: () {
          m.rewards++;
          onReward?.call();
        },
      );
      return shown;
    } finally {
      _showing = false;
      ad.dispose();
      unawaited(preload(p));
    }
  }

  /// A full-screen ad at a natural break, at most once per ads.interstitialCooldownSeconds.
  Future<bool> showInterstitial(AdPlacement p) async {
    final cooldown = Duration(seconds: ref.read(configProvider).value?.config.ads?.interstitialCooldownSeconds ?? 180);
    final last = _lastInterstitial;
    if (last != null && clock().difference(last) < cooldown) return false;
    final shown = await _show(p);
    if (shown) _lastInterstitial = clock();
    return shown;
  }

  /// A rewarded ad; true only when it was watched to the end (the reward was earned).
  Future<bool> showRewarded(AdPlacement p) async {
    var earned = false;
    await _show(p, onReward: () => earned = true);
    return earned;
  }

  /// Back in the app: an app-open ad, at most once per ads.appOpenCooldownSeconds, never over another
  /// full-screen ad (or a call: [blocked]).
  Future<void> onResume({bool blocked = false}) async {
    if (!state.on || blocked || _showing) return;
    final cooldown = Duration(seconds: ref.read(configProvider).value?.config.ads?.appOpenCooldownSeconds ?? 300);
    final last = _lastAppOpen;
    if (last != null && clock().difference(last) < cooldown) {
      unawaited(preload(AdPlacement.appOpen));
      return;
    }
    if (await _show(AdPlacement.appOpen)) _lastAppOpen = clock();
  }

  /// One log line per placement (debug).
  void printMetricsReport() {
    for (final e in metrics.entries) {
      debugPrint('ads: ${e.key.key}: ${e.value}');
    }
  }
}

final adsControllerProvider = NotifierProvider<AdsController, AdsState>(AdsController.new);

/// Google's test ad units (debug builds); tests and staging can change it.
final adsTestIdsProvider = Provider<bool>((_) => kDebugMode);
