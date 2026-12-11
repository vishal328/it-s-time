// The vibe sheet: "Set your vibe" as a swipeable row of big cards, one per vibe from the config. The
// middle card is full size and the ones beside it peek in smaller and fainter, so swiping is obvious.
// Each card is the vibe's own gradient with its icon in a frosted circle, its name and a short line
// about it. As you swipe, the middle card grows, its icon pops, the glow behind the row takes the
// vibe's colour, the dots stretch to show where you are, and the phone ticks once per vibe. It opens
// on your current vibe ("Your vibe now"). "Set this vibe" sets the middle one; tapping a side card
// brings it to the middle, tapping the middle one sets it. Remove vibe when one is set.
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_motion.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/vibe_icon.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_sheet.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/me_controller.dart';
import '../../../core/sound/vibra_sound.dart';

/// One vibe as the carousel shows it.
typedef _Vibe = ({String key, String emoji, String label});

Future<void> showVibeSheet(BuildContext context, WidgetRef ref, {String? current}) {
  final onboarding = ref.read(configProvider).value?.config.onboarding;
  final lang = Localizations.localeOf(context).languageCode;
  final hours = onboarding?.vibeHours ?? 24;
  final vibes = <_Vibe>[
    for (final v in onboarding?.vibes ?? const [])
      (key: v.key, emoji: v.emoji, label: v.labelI18n[lang]?.trim().isNotEmpty == true ? v.labelI18n[lang]! : v.label),
  ];
  return showVibraSheet<void>(
    context,
    title: context.t('profile.vibe.title'),
    builder: (sheet) {
      Future<void> pick(_Vibe? v) async {
        Navigator.of(sheet).pop();
        if (v != null) Feel.success();
        await ref
            .read(meProvider.notifier)
            .setVibe(
              v?.key,
              vibe: v == null
                  ? null
                  : {
                      'key': v.key,
                      'emoji': v.emoji,
                      'label': v.label,
                      'expiresAt': DateTime.now().toUtc().add(Duration(hours: hours)).toIso8601String(),
                    },
            );
        if (context.mounted && v != null) VibraToast.show(context, context.t('profile.vibe.set', {'vibe': v.label}));
      }

      return _VibeCarousel(vibes: vibes, current: current, hours: hours, onPick: pick);
    },
  );
}

/// The two colours of a vibe's card (top left to bottom right): the theme's vibe palette, or the brand
/// colours for a vibe the admin added after this version.
(Color, Color) _colours(BuildContext context, String key) => AppColors.vibeCards[key] ?? (context.colors.primary, context.colors.pink);

class _VibeCarousel extends StatefulWidget {
  const _VibeCarousel({required this.vibes, required this.current, required this.hours, required this.onPick});
  final List<_Vibe> vibes;
  final String? current;
  final int hours;
  final Future<void> Function(_Vibe? vibe) onPick;

  @override
  State<_VibeCarousel> createState() => _VibeCarouselState();
}

class _VibeCarouselState extends State<_VibeCarousel> with UiStateMixin {
  late final int _start = widget.vibes.indexWhere((v) => v.key == widget.current).clamp(0, widget.vibes.length);
  late final _pages = PageController(viewportFraction: .56, initialPage: _start)..addListener(_moved);

  /// Where the row is, in cards (fractional while swiping).
  late double _page = _start.toDouble();
  int get _index => _page.round().clamp(0, widget.vibes.length - 1);

  void _moved() {
    final before = _index;
    ui.update(() => _page = _pages.page ?? _page);
    // One soft tick each time a new vibe reaches the middle.
    if (_index != before) Feel.tick();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(int i) => VibraMotion.reduced(context)
      ? _pages.jumpToPage(i)
      : _pages.animateToPage(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final vibes = widget.vibes;
    if (vibes.isEmpty) return const SizedBox.shrink();
    final now = vibes[_index];
    final (glow, _) = _colours(context, now.key);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${context.t('profile.vibe.body', {'hours': '${widget.hours}'})} · ${context.t('profile.vibe.swipe')}',
          textAlign: TextAlign.center,
          style: VibraType.bodySmall.copyWith(color: c.muted),
        ),
        const SizedBox(height: 8),
        // The row of cards, with a soft glow of the middle vibe's colour behind it.
        AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          height: 270,
          decoration: BoxDecoration(
            gradient: RadialGradient(radius: .75, colors: [glow.withValues(alpha: .18), glow.withValues(alpha: 0)]),
          ),
          child: PageView.builder(
            key: const Key('vibe-carousel'),
            controller: _pages,
            // The side cards peek past the sheet's padding.
            clipBehavior: Clip.none,
            itemCount: vibes.length,
            itemBuilder: (context, i) {
              // 0 in the middle, 1 a whole card away.
              final d = (_page - i).abs().clamp(0.0, 1.0);
              return Center(
                child: Transform.translate(
                  offset: Offset(0, 16 * d),
                  child: Transform.scale(
                    scale: lerpDouble(1, .84, d)!,
                    child: _Card(
                      vibe: vibes[i],
                      middle: 1 - d,
                      current: vibes[i].key == widget.current,
                      onTap: () => i == _index ? widget.onPick(vibes[i]) : _goTo(i),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        // Where you are: the middle vibe's dot stretches; any dot jumps to its vibe.
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final (i, v) in vibes.indexed)
              GestureDetector(
                key: Key('vibe-dot-${v.key}'),
                behavior: HitTestBehavior.opaque,
                onTap: () => _goTo(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 8),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    width: i == _index ? 20 : 7,
                    height: 7,
                    decoration: BoxDecoration(color: i == _index ? glow : c.line, borderRadius: BorderRadius.circular(4)),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        VibraButton(
          key: const Key('vibe-set'),
          label: context.t('profile.vibe.setButton'),
          variant: VibraButtonVariant.gradient,
          icon: VibeGlyph(vibeKey: now.key, emoji: now.emoji, size: 20, color: c.onPrimary),
          onPressed: () => widget.onPick(now),
        ),
        if (widget.current != null) ...[
          const SizedBox(height: 8),
          VibraButton(
            key: const Key('vibe-remove'),
            label: context.t('profile.vibe.remove'),
            variant: VibraButtonVariant.white,
            onPressed: () => widget.onPick(null),
          ),
        ],
      ],
    );
  }
}

/// One vibe card: its gradient, the icon in a frosted circle (popping as it reaches the middle), the
/// name and its line. [middle] is 1 in the middle and 0 a card away.
class _Card extends StatelessWidget {
  const _Card({required this.vibe, required this.middle, required this.current, required this.onTap});
  final _Vibe vibe;
  final double middle;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (a, b) = _colours(context, vibe.key);
    final tagline = 'vibe.tagline.${vibe.key}';
    final hasTagline = L10nScope.of(context).has(tagline);
    final white = c.onPrimary;
    final shadow = [Shadow(color: c.shadow, blurRadius: 6)];
    return Semantics(
      button: true,
      selected: current,
      label: vibe.label,
      excludeSemantics: true,
      child: GestureDetector(
        key: Key('vibe-${vibe.key}'),
        onTap: onTap,
        child: Container(
          width: 210,
          height: 240,
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          // The side cards fade under a veil of the sheet's colour (no transparency layer).
          foregroundDecoration: BoxDecoration(
            color: c.card.withValues(alpha: .5 * (1 - middle)),
            borderRadius: BorderRadius.circular(30),
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [a, b]),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: a.withValues(alpha: .4 * middle),
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              SizedBox(
                height: 24,
                child: current
                    ? Container(
                        key: const Key('vibe-current'),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: white.withValues(alpha: .25), borderRadius: BorderRadius.circular(999)),
                        child: Text(
                          context.t('profile.vibe.current'),
                          style: VibraType.micro.copyWith(color: white, fontWeight: FontWeight.w800),
                        ),
                      )
                    : null,
              ),
              const Spacer(),
              Transform.scale(
                scale: lerpDouble(.85, 1.08, Curves.easeOutBack.transform(middle))!,
                child: Container(
                  width: 92,
                  height: 92,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: white.withValues(alpha: .22),
                    shape: BoxShape.circle,
                    border: Border.all(color: white.withValues(alpha: .35), width: 1.5),
                  ),
                  child: vibeStyle(context, vibe.key) == null
                      ? Text(vibe.emoji, style: VibraType.emojiHero)
                      : VibeGlyph(vibeKey: vibe.key, emoji: vibe.emoji, size: 50, color: white),
                ),
              ),
              const Spacer(),
              // A long name shrinks to fit rather than being cut.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  vibe.label,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: VibraType.titleMedium.copyWith(color: white, fontWeight: FontWeight.w800, shadows: shadow),
                ),
              ),
              if (hasTagline) ...[
                const SizedBox(height: 4),
                Text(
                  context.t(tagline),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: VibraType.bodySmall.copyWith(color: white.withValues(alpha: .92), fontWeight: FontWeight.w600, shadows: shadow),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
