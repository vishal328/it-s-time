// Ads: every ad spot in Vibra is one placement, keyed "<format>_<screen>" (the AdMob ad unit's name),
// so the AdMob dashboard reports each screen on its own and each can have its own mediation group
// (Meta, Unity, InMobi and Liftoff run inside AdMob mediation; the app only ever calls AdMob).
//
// Which ad unit a placement uses: debug builds always Google's test units; release builds the admin's
// (config ads.units[key]), else the built-in one below, else none (the spot stays empty).
import 'package:flutter/foundation.dart';

enum AdFormat { banner, native, interstitial, rewarded, appOpen }

enum AdPlacement {
  /// A small native row in the Discover list, every ads.nativeEvery people.
  nativeDiscover('native_discover', AdFormat.native),

  /// A native card in the Explore feed, every ads.nativeEvery posts.
  nativeFeed('native_feed', AdFormat.native),

  /// A banner under the notifications list.
  bannerNotifications('banner_notifications', AdFormat.banner),

  /// A banner at the bottom of Settings.
  bannerSettings('banner_settings', AdFormat.banner),

  /// Full screen after closing a Vibe or Tag Match result (with a cooldown).
  interstitialMatchClose('interstitial_match_close', AdFormat.interstitial),

  /// Full screen when trying again after nobody was found (shares the interstitial cooldown).
  interstitialMatchRetry('interstitial_match_retry', AdFormat.interstitial),

  /// Watch an ad for one more match when today's are used up.
  rewardExtraMatch('reward_extra_match', AdFormat.rewarded),

  /// Viewed me: watch an ad to see a few more visitors (ads.visitorsPerAd).
  rewardVisitors('reward_visitors', AdFormat.rewarded),

  /// Full screen after changing the Discover filters (shares the interstitial cooldown).
  interstitialFilterChange('interstitial_filter_change', AdFormat.interstitial),

  /// Coming back to the app (with a cooldown).
  appOpen('app_open', AdFormat.appOpen),

  // One general fallback per format: used when a placement has nothing ready.
  bannerGeneral('banner_general', AdFormat.banner),
  nativeGeneral('native_general', AdFormat.native),
  interstitialGeneral('interstitial_general', AdFormat.interstitial),
  rewardGeneral('reward_general', AdFormat.rewarded);

  const AdPlacement(this.key, this.format);
  final String key;
  final AdFormat format;

  /// The general placement of the same format (itself for a general one or app open).
  AdPlacement get general => switch (format) {
    AdFormat.banner => bannerGeneral,
    AdFormat.native => nativeGeneral,
    AdFormat.interstitial => interstitialGeneral,
    AdFormat.rewarded => rewardGeneral,
    AdFormat.appOpen => appOpen,
  };
}

/// Google's public test ad units (safe in debug builds; never real money).
const _testUnits = <AdFormat, ({String android, String ios})>{
  AdFormat.banner: (android: 'ca-app-pub-3940256099942544/6300978111', ios: 'ca-app-pub-3940256099942544/2934735716'),
  AdFormat.native: (android: 'ca-app-pub-3940256099942544/2247696110', ios: 'ca-app-pub-3940256099942544/3986624511'),
  AdFormat.interstitial: (android: 'ca-app-pub-3940256099942544/1033173712', ios: 'ca-app-pub-3940256099942544/4411468910'),
  AdFormat.rewarded: (android: 'ca-app-pub-3940256099942544/5224354917', ios: 'ca-app-pub-3940256099942544/1712485313'),
  AdFormat.appOpen: (android: 'ca-app-pub-3940256099942544/9257395921', ios: 'ca-app-pub-3940256099942544/5575463023'),
};

/// Vibra's own ad units built into the app (admin's config ads.units overrides each one). No
/// interstitial units yet: those spots stay empty in release builds until admin sets one.
const _builtInIos = <String, String>{
  'native_discover': 'ca-app-pub-4001133323215050/7112686640',
  'native_feed': 'ca-app-pub-4001133323215050/7112686640',
  'native_general': 'ca-app-pub-4001133323215050/7112686640',
  'banner_notifications': 'ca-app-pub-4001133323215050/9547278293',
  'banner_settings': 'ca-app-pub-4001133323215050/9547278293',
  'banner_general': 'ca-app-pub-4001133323215050/9547278293',
  'reward_extra_match': 'ca-app-pub-4001133323215050/2320679913',
  'reward_visitors': 'ca-app-pub-4001133323215050/2320679913',
  'reward_general': 'ca-app-pub-4001133323215050/2320679913',
  'app_open': 'ca-app-pub-4001133323215050/2612148942',
};
const _builtInAndroid = <String, String>{
  'native_discover': 'ca-app-pub-4001133323215050/6760111668',
  'native_feed': 'ca-app-pub-4001133323215050/6760111668',
  'native_general': 'ca-app-pub-4001133323215050/6760111668',
  'banner_notifications': 'ca-app-pub-4001133323215050/3111017401',
  'banner_settings': 'ca-app-pub-4001133323215050/3111017401',
  'banner_general': 'ca-app-pub-4001133323215050/3111017401',
  'reward_extra_match': 'ca-app-pub-4001133323215050/6371605561',
  'reward_visitors': 'ca-app-pub-4001133323215050/6371605561',
  'reward_general': 'ca-app-pub-4001133323215050/6371605561',
  'app_open': 'ca-app-pub-4001133323215050/9003131629',
};

/// The ad unit for [p] on [platform]; null: no ad there (release build with no unit set).
String? adUnitFor(
  AdPlacement p, {
  required TargetPlatform platform,
  required Map<String, ({String android, String ios})> admin,
  bool testIds = kDebugMode,
}) {
  final ios = platform == TargetPlatform.iOS;
  if (testIds) {
    final t = _testUnits[p.format]!;
    return ios ? t.ios : t.android;
  }
  final fromAdmin = admin[p.key];
  final set = ios ? fromAdmin?.ios : fromAdmin?.android;
  if (set != null && set.isNotEmpty) return set;
  final builtIn = (ios ? _builtInIos : _builtInAndroid)[p.key];
  return builtIn != null && builtIn.isNotEmpty ? builtIn : null;
}
