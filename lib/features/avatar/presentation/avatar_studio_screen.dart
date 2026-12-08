// S15 Avatar Studio (prototype `studio`): the stage with the avatar at 160, Randomize and Reset, a
// chip per part (Body, Color, Eyes, Mouth, Head, Extras, Background) and a 4-column grid of options
// with live previews. Premium options are locked until VIP (phase 2). Save calls PATCH /me/avatar;
// the back button closes without saving.
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/vibra_text_tabs.dart';
import '../../../core/api/api_client.dart';
import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/avatar_parts_repository.dart';
import '../data/avatar_providers.dart';
import '../vibra_avatar.dart';
import '../../../core/ui/ui_state.dart';
import '../../home/live_sync.dart';

class AvatarStudioScreen extends ConsumerStatefulWidget {
  const AvatarStudioScreen({super.key, this.random, this.initial});

  /// Tests pass a seeded Random.
  final math.Random? random;

  /// Draft mode (onboarding S03's Customize): start from this avatar, and Save returns the edit to the
  /// caller (context.pop(config)) instead of calling the API.
  final AvatarConfig? initial;

  @override
  ConsumerState<AvatarStudioScreen> createState() => _AvatarStudioScreenState();
}

class _AvatarStudioScreenState extends ConsumerState<AvatarStudioScreen> with SingleTickerProviderStateMixin, UiStateMixin {
  AvatarConfig? _saved;
  AvatarConfig? _draft;
  String _part = 'body';
  bool _saving = false;
  late final _shuffle = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

  @override
  void dispose() {
    _shuffle.dispose();
    super.dispose();
  }

  void _close() {
    // Close discards the draft.
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  Future<void> _save() async {
    final draft = _draft;
    if (draft == null || _saving) return;
    if (widget.initial != null) {
      context.pop(draft);
      return;
    }
    ui.update(() => _saving = true);
    try {
      await ref.read(apiProvider).avatar.updateMyAvatar(body: Avatar.fromJson(draft.toJson()));
      ref.invalidate(myAvatarProvider);
      // The profile, the Profile tab and your posts' author show the new avatar.
      ref.read(liveSyncProvider).afterProfileChange();
      if (!mounted) return;
      VibraToast.show(context, context.t('studio.saved'), icon: VIcons.sparkle);
      _close();
    } on DioException catch (e) {
      if (!mounted) return;
      final code = ApiException.from(e).code;
      VibraToast.show(
        context,
        context.t(switch (code) {
          'PREMIUM_REQUIRED' => 'studio.error.premium',
          'AVATAR_PART_HIDDEN' || 'AVATAR_INVALID' => 'studio.error.hidden',
          'OFFLINE' || 'NETWORK' => 'auth.error.offline',
          _ => 'studio.error.generic',
        }),
      );
      ui.update(() => _saving = false);
    }
  }

  void _randomize(AvatarParts parts) {
    ui.update(() => _draft = AvatarConfig.randomFrom(parts.free, widget.random));
    _shuffle.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final AsyncValue<AvatarConfig> mine = widget.initial != null ? AsyncData(widget.initial!) : ref.watch(myAvatarProvider);
    final parts = ref.watch(avatarPartsProvider);
    final saved = mine.value;
    if (saved != null && _saved == null) {
      _saved = saved;
      _draft = saved;
    }
    final ready = _draft != null && parts.value != null;

    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VibraSubHeader(
              title: context.t('studio.title'),
              onBack: _close,
              actionLabel: ready ? context.t('studio.save') : null,
              onAction: _save,
              busy: _saving,
            ),
            if (mine.hasError && saved == null)
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: VibraButton(
                      label: context.t('common.retry'),
                      variant: VibraButtonVariant.ghost,
                      expand: false,
                      onPressed: () => ref.invalidate(myAvatarProvider),
                    ),
                  ),
                ),
              )
            else if (!ready)
              const Expanded(child: Center(child: VibraLoader()))
            else ...[
              _Stage(
                draft: _draft!,
                shuffle: _shuffle,
                onRandomize: () => _randomize(parts.value!),
                onReset: () => ui.update(() => _draft = _saved),
              ),
              VibraTextTabs(
                scrollable: true,
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                selected: avatarPartOrder.indexOf(_part).clamp(0, avatarPartOrder.length - 1),
                onSelect: (i) => ui.update(() => _part = avatarPartOrder[i]),
                tabs: [for (final p in avatarPartOrder) VibraTextTab(key: Key('studio-tab-$p'), label: context.t('studio.part.$p'))],
              ),
              Expanded(
                child: _OptionGrid(
                  part: _part,
                  draft: _draft!,
                  options: parts.value!.parts[_part]!,
                  onPick: (v) => ui.update(() => _draft = _draft!.copyWith(_part, v)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// .studio-stage: radial white → lavender, radius 28, the avatar at 160 with Randomize and Reset.
class _Stage extends StatelessWidget {
  const _Stage({required this.draft, required this.shuffle, required this.onRandomize, required this.onReset});
  final AvatarConfig draft;
  final AnimationController shuffle;
  final VoidCallback onRandomize, onReset;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.fromLTRB(0, 22, 0, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: RadialGradient(center: const Alignment(0, -.2), radius: .9, colors: [c.card, c.lav2]),
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: shuffle,
            builder: (context, child) {
              // @keyframes shuffle: rotate -8deg and scale .9 at the midpoint.
              final t = shuffle.isAnimating ? math.sin(shuffle.value * math.pi) : 0.0;
              return Transform.rotate(
                angle: -8 * math.pi / 180 * t,
                child: Transform.scale(scale: 1 - .1 * t, child: child),
              );
            },
            child: DecoratedBox(
              decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [AppColors.studioAvatarShadow]),
              child: VibraAvatar(draft, size: 160, key: const Key('studio-avatar')),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              VibraButton(
                key: const Key('studio-randomize'),
                label: context.t('studio.randomize'),
                small: true,
                variant: VibraButtonVariant.gradient,
                icon: const VIcon(VIcons.dice, size: 18),
                onPressed: onRandomize,
              ),
              const SizedBox(width: 10),
              VibraButton(
                key: const Key('studio-reset'),
                label: context.t('studio.reset'),
                small: true,
                variant: VibraButtonVariant.white,
                onPressed: onReset,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// .opt-grid: 4 columns, 10 px gaps; each option previews the draft with that value (colours as a
/// swatch). The selected one has a primary border; premium ones are locked.
class _OptionGrid extends StatelessWidget {
  const _OptionGrid({required this.part, required this.draft, required this.options, required this.onPick});
  final String part;
  final AvatarConfig draft;
  final List<AvatarOption> options;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final current = draft.toJson()[part]!;
    // An option the user already wears stays visible even if it was hidden since.
    final shown = [...options, if (!options.any((o) => o.value == current)) AvatarOption(current)];
    final isColor = part == 'color' || part == 'bg';
    return GridView.builder(
      key: Key('studio-grid-$part'),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 60),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisSpacing: 10, crossAxisSpacing: 10),
      itemCount: shown.length,
      itemBuilder: (context, i) {
        final o = shown[i];
        final on = o.value == current;
        final preview = draft.copyWith(part, o.value);
        return Semantics(
          button: !o.premium,
          selected: on,
          label: o.premium ? context.t('studio.locked', {'option': o.value}) : o.value,
          child: GestureDetector(
            key: Key('studio-opt-$part-${o.value}'),
            onTap: o.premium ? null : () => onPick(o.value),
            child: Container(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: on ? c.primary : Colors.transparent, width: 2.5),
                boxShadow: [BoxShadow(color: c.shadow, blurRadius: 10, offset: const Offset(0, 2))],
              ),
              clipBehavior: Clip.antiAlias,
              alignment: Alignment.center,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: o.premium ? .45 : 1,
                    child: isColor
                        ? FractionallySizedBox(
                            widthFactor: .7,
                            heightFactor: .7,
                            child: DecoratedBox(
                              decoration: BoxDecoration(color: _hex(o.value), shape: BoxShape.circle),
                            ),
                          )
                        : VibraAvatar(preview, size: 64),
                  ),
                  if (o.premium)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(color: c.gold, shape: BoxShape.circle),
                        child: VIcon(VIcons.lock, size: 12, color: c.ink),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Option colours come from the avatar engine's palette (data, not theme colours).
  static Color _hex(String hex) => Color(int.parse('FF${hex.substring(1)}', radix: 16));
}
