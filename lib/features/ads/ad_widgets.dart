// Ads: the banner and native ad spots. Each shows a shimmer at the ad's final size while it loads (the
// layout doesn't jump), then the ad; when ads are off, the spot has no unit, or nothing loads, it
// collapses to nothing (no empty gap).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/ui_state.dart';
import 'ad_placement.dart';
import 'ads_controller.dart';

enum _Load { loading, loaded, failed }

/// The shimmer moves; tests turn it off (it never settles).
@visibleForTesting
bool adShimmerAnimates = true;

/// A placeholder that shimmers softly at [height].
class AdShimmer extends StatefulWidget {
  const AdShimmer({super.key, required this.height, this.radius = 16});
  final double height;
  final double radius;

  @override
  State<AdShimmer> createState() => _AdShimmerState();
}

class _AdShimmerState extends State<AdShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _t = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));

  @override
  void initState() {
    super.initState();
    if (adShimmerAnimates) _t.repeat();
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return AnimatedBuilder(
      animation: _t,
      builder: (_, _) => Container(
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          gradient: LinearGradient(
            begin: Alignment(-1.5 + 3 * _t.value, 0),
            end: Alignment(-0.5 + 3 * _t.value, 0),
            colors: [c.cardAlt, c.line, c.cardAlt],
          ),
        ),
      ),
    );
  }
}

/// A banner at its adaptive height for the screen's width.
class AdBanner extends ConsumerStatefulWidget {
  const AdBanner(this.placement, {super.key});
  final AdPlacement placement;

  @override
  ConsumerState<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends ConsumerState<AdBanner> with UiStateMixin {
  BannerAd? _ad;
  var _load = _Load.loading;
  AdSize? _size;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ad == null && _load == _Load.loading) _start();
  }

  Future<void> _start() async {
    final ads = ref.read(adsControllerProvider.notifier);
    final unit = ads.unitFor(widget.placement) ?? ads.unitFor(widget.placement.general);
    if (!ref.read(adsControllerProvider).on || unit == null) return ui.update(() => _load = _Load.failed);
    final width = MediaQuery.sizeOf(context).width.truncate();
    final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (!mounted || size == null) return ui.update(() => _load = _Load.failed);
    final m = ads.metrics.putIfAbsent(widget.placement, AdMetrics.new);
    m.requests++;
    _size = size;
    _ad = BannerAd(
      adUnitId: unit,
      size: size,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          m.loaded++;
          ui.update(() => _load = _Load.loaded);
        },
        onAdImpression: (_) => m.impressions++,
        onAdFailedToLoad: (ad, e) {
          m.loadFailures++;
          ad.dispose();
          _ad = null;
          ui.update(() => _load = _Load.failed);
        },
      ),
    );
    ui.update();
    await _ad!.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Ads switched off meanwhile: gone.
    if (!ref.watch(adsControllerProvider.select((s) => s.on)) || _load == _Load.failed) return const SizedBox.shrink();
    final size = _size;
    if (size == null) return const SizedBox.shrink();
    final ad = _ad;
    return SizedBox(
      key: Key('ad-${widget.placement.key}'),
      width: size.width.toDouble(),
      height: size.height.toDouble(),
      child: _load == _Load.loaded && ad != null ? AdWidget(ad: ad) : AdShimmer(height: size.height.toDouble(), radius: 0),
    );
  }
}

/// A native ad: [small] for rows in a list (Discover), medium for cards (the feed).
class AdNative extends ConsumerStatefulWidget {
  const AdNative(this.placement, {super.key, this.small = false});
  final AdPlacement placement;
  final bool small;

  /// The templates' heights (the shimmer is the same size).
  static const smallHeight = 108.0;
  static const mediumHeight = 340.0;

  @override
  ConsumerState<AdNative> createState() => _AdNativeState();
}

class _AdNativeState extends ConsumerState<AdNative> with UiStateMixin {
  NativeAd? _ad;
  var _load = _Load.loading;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _start();
    }
  }

  void _start() {
    final ads = ref.read(adsControllerProvider.notifier);
    final unit = ads.unitFor(widget.placement) ?? ads.unitFor(widget.placement.general);
    if (!ref.read(adsControllerProvider).on || unit == null) {
      _load = _Load.failed;
      return;
    }
    final c = context.colors;
    final m = ads.metrics.putIfAbsent(widget.placement, AdMetrics.new);
    m.requests++;
    _ad = NativeAd(
      adUnitId: unit,
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (_) {
          m.loaded++;
          ui.update(() => _load = _Load.loaded);
        },
        onAdImpression: (_) => m.impressions++,
        onAdFailedToLoad: (ad, e) {
          m.loadFailures++;
          ad.dispose();
          _ad = null;
          ui.update(() => _load = _Load.failed);
        },
      ),
      // Google's templates in Vibra's colours (the theme's, light or dark).
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: widget.small ? TemplateType.small : TemplateType.medium,
        mainBackgroundColor: c.card,
        cornerRadius: 16,
        callToActionTextStyle: NativeTemplateTextStyle(textColor: c.onPrimary, backgroundColor: c.primary, size: 14),
        primaryTextStyle: NativeTemplateTextStyle(textColor: c.ink, size: 15),
        secondaryTextStyle: NativeTemplateTextStyle(textColor: c.muted, size: 13),
        tertiaryTextStyle: NativeTemplateTextStyle(textColor: c.muted, size: 12),
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(adsControllerProvider.select((s) => s.on)) || _load == _Load.failed) return const SizedBox.shrink();
    final c = context.colors;
    final height = widget.small ? AdNative.smallHeight : AdNative.mediumHeight;
    final ad = _ad;
    return Column(
      key: Key('ad-${widget.placement.key}'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // The "Ad" mark (store rules: an ad must say so).
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
          child: Text(context.t('ads.label'), style: VibraType.micro.copyWith(color: c.muted)),
        ),
        SizedBox(
          height: height,
          child: _load == _Load.loaded && ad != null ? AdWidget(ad: ad) : AdShimmer(height: height),
        ),
      ],
    );
  }
}
