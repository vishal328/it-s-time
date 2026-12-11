// S03 · Meet your avatar: a random avatar made once on this phone (kept until the step is saved, so
// Back or a relaunch never re-rolls it), shown big with your name under it, the way others will see
// you. Under it a row of other avatars to tap: the one you had moves into the row, so nothing you
// liked is lost; Shuffle deals a new row. Customize opens Avatar Studio in draft mode. "Looks good!"
// saves it.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/pressable.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/data/avatar_providers.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/onboarding_controller.dart';
import 'onboarding_shell.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/sound/vibra_sound.dart';

class AvatarStepScreen extends ConsumerStatefulWidget {
  const AvatarStepScreen({super.key, required this.state, this.random});
  final OnboardingState state;
  final math.Random? random;

  @override
  ConsumerState<AvatarStepScreen> createState() => _AvatarStepScreenState();
}

class _AvatarStepScreenState extends ConsumerState<AvatarStepScreen> with SingleTickerProviderStateMixin, UiStateMixin {
  AvatarConfig? _avatar;

  /// The row of other avatars to pick from.
  List<AvatarConfig> _options = const [];
  bool _busy = false;
  static const _optionCount = 5;
  late final _shuffle = AnimationController(vsync: this, duration: const Duration(milliseconds: 350));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final controller = ref.read(onboardingProvider.notifier);
    // Already saved (came back from a later step): the saved avatar. Else this phone's draft.
    final saved = onboardingSteps.indexOf(widget.state.step.toJson()) > onboardingSteps.indexOf('avatar');
    final avatar = saved ? AvatarConfig.fromJson(widget.state.avatar.toJson()) : await controller.avatarDraft();
    if (mounted) ui.update(() => _avatar = avatar);
    await _deal();
  }

  /// A new row of options, none the same as the avatar shown.
  Future<void> _deal() async {
    final parts = await ref.read(avatarPartsProvider.future);
    final seen = {?_avatar?.key};
    final next = <AvatarConfig>[];
    for (var tries = 0; next.length < _optionCount && tries < 50; tries++) {
      final a = AvatarConfig.randomFrom(parts.free, widget.random);
      if (seen.add(a.key)) next.add(a);
    }
    if (mounted) ui.update(() => _options = next);
  }

  /// Puts [picked] on the big circle; the one it replaces takes its place in the row.
  Future<void> _pick(int i) async {
    Feel.pop();
    final picked = _options[i];
    final old = _avatar;
    ui.update(() {
      _avatar = picked;
      _options = [..._options]..[i] = old ?? picked;
    });
    _shuffle.forward(from: 0);
    await ref.read(onboardingProvider.notifier).setAvatarDraft(picked);
  }

  @override
  void dispose() {
    _shuffle.dispose();
    super.dispose();
  }

  Future<void> _customize() async {
    final edited = await context.push<AvatarConfig>('/me/avatar', extra: _avatar);
    if (edited == null || !mounted) return;
    await ref.read(onboardingProvider.notifier).setAvatarDraft(edited);
    ui.update(() => _avatar = edited);
  }

  Future<void> _save() async {
    final avatar = _avatar;
    if (avatar == null) return;
    ui.update(() => _busy = true);
    try {
      await ref.read(onboardingProvider.notifier).saveAvatar(avatar);
      if (mounted) context.go('/onboarding/tags');
    } catch (e) {
      if (!mounted) return;
      VibraToast.show(context, context.t(onboardingErrorKey(e)));
      ui.update(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final avatar = _avatar;
    final name = widget.state.details.displayName ?? '';
    return OnboardingShell(
      step: 2,
      onBack: () => context.go('/onboarding/details'),
      footer: [
        VibraButton(
          key: const Key('ob-avatar-ok'),
          label: context.t('onboarding.avatar.ok'),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: avatar == null ? null : _save,
        ),
      ],
      children: [
        OnboardingTitle(context.t('onboarding.avatar.title'), context.t('onboarding.avatar.body'), icon: VIcons.dice),
        const SizedBox(height: 24),
        Center(
          child: avatar == null
              ? const SizedBox(height: 180, child: Center(child: VibraLoader()))
              : Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedBuilder(
                      animation: _shuffle,
                      builder: (context, child) {
                        final t = _shuffle.isAnimating ? math.sin(_shuffle.value * math.pi) : 0.0;
                        return Transform.rotate(
                          angle: -8 * math.pi / 180 * t,
                          child: Transform.scale(scale: 1 - .1 * t, child: child),
                        );
                      },
                      child: DecoratedBox(
                        decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [AppColors.onboardingAvatarShadow]),
                        child: VibraAvatar(avatar, size: 180, key: const Key('ob-avatar')),
                      ),
                    ),
                    // Customize sits on the avatar, like an edit badge.
                    PositionedDirectional(
                      end: 4,
                      bottom: 4,
                      child: Semantics(
                        button: true,
                        label: context.t('onboarding.avatar.customize'),
                        excludeSemantics: true,
                        child: Pressable(
                          scale: .9,
                          child: GestureDetector(
                            key: const Key('ob-customize'),
                            onTap: _customize,
                            child: Container(
                              width: 46,
                              height: 46,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                gradient: AppColors.gradient,
                                shape: BoxShape.circle,
                                border: Border.all(color: c.bg, width: 3),
                              ),
                              child: VIcon(VIcons.pen, size: 20, color: c.onPrimary),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: 16),
        // How people will see you: your name under your avatar.
        if (name.isNotEmpty)
          Text(
            name,
            key: const Key('ob-avatar-name'),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: VibraType.titleMedium.copyWith(color: c.ink),
          ),
        Text(
          context.t('onboarding.avatar.preview'),
          textAlign: TextAlign.center,
          style: VibraType.bodySmall.copyWith(color: c.muted),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(context.t('onboarding.avatar.pick'), style: VibraType.bodyStrong.copyWith(color: c.ink)),
            ),
            VibraButton(
              key: const Key('ob-shuffle'),
              label: context.t('onboarding.avatar.shuffle'),
              small: true,
              expand: false,
              variant: VibraButtonVariant.ghost,
              icon: const VIcon(VIcons.dice, size: 18),
              onPressed: _options.isEmpty ? null : _deal,
            ),
          ],
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Row(
            key: ValueKey(_options.map((o) => o.key).join()),
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (i, o) in _options.indexed)
                Semantics(
                  button: true,
                  label: context.t('onboarding.avatar.pick'),
                  excludeSemantics: true,
                  child: Pressable(
                    scale: .9,
                    child: GestureDetector(key: Key('ob-option-$i'), onTap: () => _pick(i), child: VibraAvatar(o, size: 56)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
