// Ads: the one place that calls Google's Mobile Ads SDK for full-screen ads and consent, behind a small
// interface so the rules in ads_controller.dart can be tested without the SDK. Meta, Unity, InMobi and
// Liftoff fill through AdMob mediation (their adapters are in Gradle and the Podfile); nothing here
// calls them directly.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_placement.dart';

/// A loaded interstitial, rewarded or app-open ad.
abstract interface class FullScreenAd {
  DateTime get loadedAt;

  /// Shows it and completes when it closes: true when it showed. [onReward]: a rewarded ad was
  /// watched to the end.
  Future<bool> show({required void Function() onImpression, required void Function() onReward});
  void dispose();
}

abstract interface class AdsSdk {
  /// Google's consent form where the law needs it (EEA, UK, some US states); otherwise nothing.
  Future<void> consent();

  /// Starts AdMob and every mediation adapter.
  Future<void> init();

  /// Loads a full-screen ad of [format]; null when there is none (no fill, no connection).
  Future<FullScreenAd?> load(AdFormat format, String unit);
}

class GoogleAdsSdk implements AdsSdk {
  @override
  Future<void> consent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => ConsentForm.loadAndShowConsentFormIfRequired((_) {
        if (!done.isCompleted) done.complete();
      }),
      (_) {
        // Couldn't ask now: ads still load (non-personalised where consent is missing).
        if (!done.isCompleted) done.complete();
      },
    );
    return done.future.timeout(const Duration(seconds: 15), onTimeout: () {});
  }

  @override
  Future<void> init() async {
    final status = await MobileAds.instance.initialize();
    if (kDebugMode) {
      // Each mediation network should say READY.
      for (final e in status.adapterStatuses.entries) {
        debugPrint('ads: adapter ${e.key}: ${e.value.state.name} ${e.value.description}');
      }
    }
  }

  @override
  Future<FullScreenAd?> load(AdFormat format, String unit) {
    final done = Completer<FullScreenAd?>();
    void failed(LoadAdError e) {
      debugPrint('ads: $unit failed to load: ${e.code} ${e.message}');
      if (!done.isCompleted) done.complete(null);
    }

    const request = AdRequest();
    switch (format) {
      case AdFormat.interstitial:
        unawaited(
          InterstitialAd.load(
            adUnitId: unit,
            request: request,
            adLoadCallback: InterstitialAdLoadCallback(onAdLoaded: (ad) => done.complete(_Gma(ad)), onAdFailedToLoad: failed),
          ),
        );
      case AdFormat.rewarded:
        unawaited(
          RewardedAd.load(
            adUnitId: unit,
            request: request,
            rewardedAdLoadCallback: RewardedAdLoadCallback(onAdLoaded: (ad) => done.complete(_Gma(ad)), onAdFailedToLoad: failed),
          ),
        );
      case AdFormat.appOpen:
        unawaited(
          AppOpenAd.load(
            adUnitId: unit,
            request: request,
            adLoadCallback: AppOpenAdLoadCallback(onAdLoaded: (ad) => done.complete(_Gma(ad)), onAdFailedToLoad: failed),
          ),
        );
      case AdFormat.banner || AdFormat.native:
        // Banner and native ads are widgets (ad_widgets.dart).
        done.complete(null);
    }
    // A load that never answers counts as no fill.
    return done.future.timeout(const Duration(seconds: 30), onTimeout: () => null);
  }
}

class _Gma implements FullScreenAd {
  _Gma(this.ad);
  final AdWithoutView ad;
  @override
  final DateTime loadedAt = DateTime.now();

  @override
  Future<bool> show({required void Function() onImpression, required void Function() onReward}) {
    final closed = Completer<bool>();
    final callback = FullScreenContentCallback<AdWithoutView>(
      onAdImpression: (_) => onImpression(),
      onAdDismissedFullScreenContent: (_) {
        if (!closed.isCompleted) closed.complete(true);
      },
      onAdFailedToShowFullScreenContent: (_, e) {
        debugPrint('ads: failed to show: ${e.message}');
        if (!closed.isCompleted) closed.complete(false);
      },
    );
    final a = ad;
    switch (a) {
      case InterstitialAd():
        a.fullScreenContentCallback = FullScreenContentCallback(
          onAdImpression: callback.onAdImpression,
          onAdDismissedFullScreenContent: callback.onAdDismissedFullScreenContent,
          onAdFailedToShowFullScreenContent: callback.onAdFailedToShowFullScreenContent,
        );
        unawaited(a.show());
      case RewardedAd():
        a.fullScreenContentCallback = FullScreenContentCallback(
          onAdImpression: callback.onAdImpression,
          onAdDismissedFullScreenContent: callback.onAdDismissedFullScreenContent,
          onAdFailedToShowFullScreenContent: callback.onAdFailedToShowFullScreenContent,
        );
        unawaited(a.show(onUserEarnedReward: (_, _) => onReward()));
      case AppOpenAd():
        a.fullScreenContentCallback = FullScreenContentCallback(
          onAdImpression: callback.onAdImpression,
          onAdDismissedFullScreenContent: callback.onAdDismissedFullScreenContent,
          onAdFailedToShowFullScreenContent: callback.onAdFailedToShowFullScreenContent,
        );
        unawaited(a.show());
      default:
        return Future.value(false);
    }
    // Once on screen it closes by itself; a show that never ends stops waiting after 45 s.
    return closed.future.timeout(const Duration(seconds: 45), onTimeout: () => true);
  }

  @override
  void dispose() => unawaited(ad.dispose());
}

/// The SDK; tests replace it.
final adsSdkProvider = Provider<AdsSdk>((_) => GoogleAdsSdk());
