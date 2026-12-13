// S32 · Match (prototype `match`): a dark radial screen. Searching: the radar (three pulses, online
// faces orbiting, your avatar in the middle), "Finding…", the filters note, VibraLoader and Cancel.
// Found: "It's a match! ✨", the white card (both avatars, name, age, gender, flag, place, vibe, bio,
// tags in common, View profile) with Skip and Chat now. Nobody: the match-none empty state with Try
// again and Change filters. Vibe Match and Tag Match ask the server (POST /match/vibe or /tags) with
// your Discover filters; Chat now starts a chat under the C-01 rules.
import 'dart:async';

import '../../core/ui/vibra_toast.dart';
import '../ads/ad_placement.dart';
import '../ads/ads_controller.dart';
import '../../core/ui/vibe_icon.dart';

import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_client.dart';
import '../../core/api/generated/vibra_api.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/empty_state.dart';
import '../../core/ui/gender_sign.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_icons.dart';
import '../../core/ui/vibra_loader.dart';
import '../avatar/vibra_avatar.dart';
import '../chats/presentation/conversation_screen.dart';
import '../discover/data/discover_controller.dart';
import '../discover/data/discover_filters.dart';
import '../discover/presentation/discover_filter_sheet.dart';
import '../home/home_shell.dart';
import '../profile/data/me_controller.dart';
import '../../core/ui/ui_state.dart';
import '../live/live_activities.dart';
import '../../../core/ui/icon_text.dart';

enum MatchMode { vibe, tags }

String matchRoute(MatchMode m) => '/match/${m.name}';

enum _Phase { search, found, none, limit, error }

/// The search is shown at least this long (the radar is the point of the screen).
const matchMinSearch = Duration(milliseconds: 1500);

class MatchScreen extends ConsumerStatefulWidget {
  const MatchScreen({super.key, required this.mode});
  final MatchMode mode;

  @override
  ConsumerState<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends ConsumerState<MatchScreen> with TickerProviderStateMixin, UiStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 8))..repeat();
  _Phase _phase = _Phase.search;
  MatchResultPerson? _person;
  int _run = 0;

  /// AN-01: the match stays live on the lock screen and in the status bar while the app is away.
  late final LiveMatch _live = ref.read(liveMatchProvider.notifier);
  late final LiveMatchSearching _liveSearching = ref.read(liveMatchSearchingProvider.notifier);

  @override
  void initState() {
    super.initState();
    _search();
    // Ads: ready before they are needed (closing a result; the bonus match at the limit).
    Future.microtask(() {
      final ads = ref.read(adsControllerProvider.notifier);
      unawaited(ads.preload(AdPlacement.interstitialMatchClose));
      unawaited(ads.preload(AdPlacement.interstitialMatchRetry));
      unawaited(ads.preload(AdPlacement.rewardExtraMatch));
    });
  }

  @override
  void dispose() {
    final live = _live;
    final searching = _liveSearching;
    Future.microtask(() {
      live.show(null);
      searching.set(false);
    });
    _pulse.dispose();
    _spin.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final run = ++_run;
    ui.update(() {
      _phase = _Phase.search;
      _person = null;
    });
    _live.show(null);
    Future.microtask(() => _liveSearching.set(true));
    final f = ref.read(discoverFiltersProvider).value ?? DiscoverFilters.initial;
    final body = MatchBody(
      nearby: f.nearby ? true : null,
      countries: f.countries.isEmpty ? null : f.countries,
      genders: f.genders.isEmpty ? null : f.genders.map(MatchBodyGendersItem.fromJson).toList(),
      orientations: f.orientations.isEmpty ? null : f.orientations,
      minAge: f.minAgeQuery,
      maxAge: f.maxAgeQuery,
    );
    final api = ref.read(apiProvider).discover;
    final started = DateTime.now();
    _Phase phase;
    MatchResultPerson? person;
    try {
      final res = widget.mode == MatchMode.vibe ? await api.vibeMatch(body: body) : await api.tagMatch(body: body);
      person = res.data!.person;
      phase = person == null ? _Phase.none : _Phase.found;
    } on DioException catch (e) {
      phase = ApiException.from(e).code == 'MATCH_LIMIT' ? _Phase.limit : _Phase.error;
    }
    final wait = matchMinSearch - DateTime.now().difference(started);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (!mounted || run != _run) return;
    ui.update(() {
      _phase = phase;
      _person = person;
    });
    _liveSearching.set(false);
    _live.show(person);
  }

  /// Leaving Match: an interstitial at this natural break (cooldown and readiness permitting; never
  /// waits for one), then back.
  Future<void> _close() async {
    await ref.read(adsControllerProvider.notifier).showInterstitial(AdPlacement.interstitialMatchClose);
    if (!mounted) return;
    context.canPop() ? context.pop() : context.go('/');
  }

  /// Try again after nobody was found: an interstitial first (cooldown and readiness permitting; never
  /// waits for one), then the search.
  Future<void> _tryAgain() async {
    await ref.read(adsControllerProvider.notifier).showInterstitial(AdPlacement.interstitialMatchRetry);
    if (mounted) await _search();
  }

  /// Watch a rewarded ad for one more match: the server grants it, then the search runs again.
  Future<void> _rewardedMatch() async {
    final ads = ref.read(adsControllerProvider.notifier);
    final none = context.t('ads.rewardNone');
    final limit = context.t('ads.rewardLimit');
    final earned = await ads.showRewarded(AdPlacement.rewardExtraMatch);
    if (!mounted) return;
    if (!earned) {
      VibraToast.show(context, none);
      return;
    }
    try {
      await ref.read(apiProvider).ads.claimAdReward(body: const AdRewardBody(kind: AdRewardBodyKind.match));
      if (mounted) await _search();
    } on DioException catch (e) {
      if (mounted) VibraToast.show(context, ApiException.from(e).code == 'REWARD_LIMIT' ? limit : none);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final title = context.t(widget.mode == MatchMode.vibe ? 'match.vibe' : 'match.tags');
    // A dark screen in either theme: white status and nav bar icons (dark ones vanished on it).
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -.3),
              radius: 1.1,
              colors: [AppColors.matchBgInner, AppColors.matchBgOuter],
              stops: [0, .7],
            ),
          ),
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // .sub on the dark background: a glass close button and the mode.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(
                    children: [
                      Semantics(
                        button: true,
                        label: context.t('match.close'),
                        child: GestureDetector(
                          key: const Key('match-close'),
                          onTap: _close,
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: const BoxDecoration(color: AppColors.matchGlass, shape: BoxShape.circle),
                            alignment: Alignment.center,
                            child: VIcon(VIcons.close, size: 22, color: c.onPrimary),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconText(
                        widget.mode == MatchMode.vibe ? VIcons.bolt : VIcons.target,
                        title,
                        style: VibraType.titleSmall.copyWith(color: c.onPrimary),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: switch (_phase) {
                    _Phase.search => _searching(context),
                    _Phase.found => _found(context, _person!),
                    _ => _nobody(context),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _searching(BuildContext context) {
    final c = context.colors;
    final me = ref.watch(meProvider).value?.me;
    final orbit = (ref.watch(discoverProvider).value?.items ?? const <DiscoverPerson>[]).where((p) => p.online).take(6).toList();
    final filtered = (ref.watch(discoverFiltersProvider).value?.activeCount ?? 0) > 0;
    return Column(
      key: const Key('match-searching'),
      children: [
        const SizedBox(height: 30),
        SizedBox(
          width: 300,
          height: 300,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, _) {
                    final t = (_pulse.value + i / 3) % 1;
                    return Opacity(
                      opacity: (1 - t).clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: .35 + t * .65,
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.matchRing, width: 2),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              AnimatedBuilder(
                animation: _spin,
                builder: (_, child) => Transform.rotate(angle: _spin.value * 2 * pi, child: child),
                child: Stack(
                  children: [
                    for (final (i, p) in orbit.indexed)
                      Positioned(
                        left: 150 + cos(i / orbit.length * 2 * pi) * 125 - 21,
                        top: 150 + sin(i / orbit.length * 2 * pi) * 125 - 21,
                        child: VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 42),
                      ),
                    const SizedBox(width: 300, height: 300),
                  ],
                ),
              ),
              if (me != null)
                Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: AppColors.matchMeRing, spreadRadius: 6),
                      BoxShadow(color: AppColors.matchGlow, blurRadius: 40),
                    ],
                  ),
                  child: VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 110),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            context.t(widget.mode == MatchMode.vibe ? 'match.findingVibe' : 'match.findingTags'),
            textAlign: TextAlign.center,
            style: VibraType.titleSmall.copyWith(color: c.onPrimary),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          context.t(filtered ? 'match.usingFilters' : 'match.worldwide'),
          style: VibraType.note.copyWith(color: c.onPrimary.withValues(alpha: .7)),
        ),
        const SizedBox(height: 16),
        const VibraLoader(size: 40, onBrand: true),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
          child: Center(
            child: SizedBox(
              width: 200,
              child: VibraButton(
                key: const Key('match-cancel'),
                label: context.t('match.cancel'),
                variant: VibraButtonVariant.glass,
                onPressed: _close,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _found(BuildContext context, MatchResultPerson p) {
    final c = context.colors;
    final me = ref.watch(meProvider).value?.me;
    final common = p.tags.where((t) => t.common).toList();
    final g = GenderSign.codeOf(p.gender);
    final place = [if (p.city != null && p.city!.isNotEmpty) p.city!, if (p.country != null) p.country!.name].join(', ');
    return Column(
      key: const Key('match-found'),
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 6),
                IconText(
                  VIcons.sparkle,
                  context.t('match.found'),
                  trailing: true,
                  style: VibraType.titleMedium.copyWith(color: c.onPrimary),
                ),
                Text(
                  context.t(widget.mode == MatchMode.tags ? 'match.foundTags' : 'match.foundVibe'),
                  style: VibraType.note.copyWith(color: c.onPrimary.withValues(alpha: .75)),
                ),
                // .match-card
                Container(
                  margin: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                  decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(30)),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (me != null)
                            Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: c.card, width: 4),
                              ),
                              child: VibraAvatar(AvatarConfig.fromJson(me.avatar.toJson()), size: 92),
                            ),
                          Transform.translate(
                            offset: Offset(me == null ? 0 : -18, 0),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: c.card, width: 4),
                              ),
                              child: VibraAvatar(AvatarConfig.fromJson(p.avatar.toJson()), size: 92, online: true),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              p.age == null ? (p.displayName ?? '') : '${p.displayName ?? ''}, ${p.age}',
                              key: const Key('match-name'),
                              overflow: TextOverflow.ellipsis,
                              style: VibraType.titleMedium.copyWith(color: c.ink),
                            ),
                          ),
                          if (g != null) ...[const SizedBox(width: 6), GenderSign(g)],
                          if (p.country != null) ...[const SizedBox(width: 6), Text(p.country!.flag, style: VibraType.headline)],
                        ],
                      ),
                      if (place.isNotEmpty)
                        Text(
                          place,
                          style: VibraType.note.copyWith(color: c.muted, fontWeight: FontWeight.w600),
                        ),
                      if (p.vibe != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(color: c.vibePillBg, borderRadius: BorderRadius.circular(8)),
                          child: VibeLabel(
                            vibeKey: p.vibe!.key,
                            emoji: p.vibe!.emoji,
                            label: p.vibe!.label,
                            iconColor: c.vibePillText,
                            style: VibraType.bodySmall.copyWith(color: c.vibePillText, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                      if ((p.bio ?? '').isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          '“${p.bio}”',
                          textAlign: TextAlign.center,
                          style: VibraType.body.copyWith(color: c.ink),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (common.isEmpty)
                        Text(
                          context.t('match.sayHiFind'),
                          style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w800),
                        )
                      else
                        IconText(
                          VIcons.target,
                          common.length == 1 ? context.t('match.commonOne') : context.t('match.common', {'n': '${common.length}'}),
                          style: VibraType.bodySmall.copyWith(color: AppColors.commonCardText, fontWeight: FontWeight.w800),
                        ),
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final t in (common.isEmpty ? p.tags : common).take(5))
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: t.common ? AppColors.commonCardBg : c.cardAlt,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                t.label,
                                style: VibraType.bodySmall.copyWith(
                                  color: t.common ? AppColors.commonCardText : c.chipText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      GestureDetector(
                        key: const Key('match-profile'),
                        onTap: () => context.push('/users/${p.id}?via=match'),
                        child: Text(
                          context.t('match.viewProfile'),
                          style: VibraType.label.copyWith(color: c.primary, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // .match-acts
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 36),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Semantics(
                button: true,
                label: context.t('match.skip'),
                child: GestureDetector(
                  key: const Key('match-skip'),
                  onTap: _search,
                  child: Container(
                    width: 62,
                    height: 62,
                    decoration: const BoxDecoration(color: AppColors.matchGlass, shape: BoxShape.circle),
                    alignment: Alignment.center,
                    child: VIcon(VIcons.close, size: 26, color: c.onPrimary),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 240),
                  child: VibraButton(
                    key: const Key('match-chat'),
                    label: context.t('match.chatNow'),
                    variant: VibraButtonVariant.gradient,
                    icon: const VIcon(VIcons.chat, size: 20),
                    onPressed: () => openChatWith(context, ref, p.id),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _nobody(BuildContext context) {
    final c = context.colors;
    return Column(
      key: const Key('match-none'),
      children: [
        const SizedBox(height: 60),
        if (_phase == _Phase.none)
          const EmptyState('match-none', onDark: true)
        else
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              context.t(_phase == _Phase.limit ? 'match.limit' : 'match.error'),
              key: const Key('match-message'),
              textAlign: TextAlign.center,
              style: VibraType.headline.copyWith(color: c.onPrimary),
            ),
          ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 36),
          child: Column(
            children: [
              // Ads: today's matches are used up: a rewarded ad gives one more (the server grants it).
              if (_phase == _Phase.limit &&
                  ref.watch(adsControllerProvider.select((a) => a.on)) &&
                  ref.read(adsControllerProvider.notifier).spotOn(AdPlacement.rewardExtraMatch))
                SizedBox(
                  // Full width: the label is long in some languages.
                  width: double.infinity,
                  child: VibraButton(
                    key: const Key('match-reward'),
                    label: context.t('ads.rewardMatch'),
                    icon: VIcon(VIcons.play, size: 20, color: c.onPrimary),
                    variant: VibraButtonVariant.gradient,
                    onPressed: _rewardedMatch,
                  ),
                ),
              if (_phase != _Phase.limit)
                SizedBox(
                  width: 280,
                  child: VibraButton(
                    key: const Key('match-again'),
                    label: context.t('match.tryAgain'),
                    variant: VibraButtonVariant.gradient,
                    onPressed: _tryAgain,
                  ),
                ),
              const SizedBox(height: 12),
              GestureDetector(
                key: const Key('match-filters'),
                onTap: () {
                  // Back on Discover, the filter sheet opens (prototype: endMatch(); filterSheet()). Close
                  // first: asked before, the sheet opened over this screen and the close took the sheet away.
                  final sheet = ref.read(filterSheetRequestProvider.notifier);
                  final tab = ref.read(homeTabProvider.notifier);
                  _close();
                  tab.select(0);
                  WidgetsBinding.instance.addPostFrameCallback((_) => sheet.request());
                },
                child: Text(
                  context.t('match.changeFilters'),
                  style: VibraType.button.copyWith(color: c.onPrimary.withValues(alpha: .8), fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
