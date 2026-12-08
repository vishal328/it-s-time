// S03 · Meet your avatar: a random avatar made once on this phone (kept until the step is saved, so
// Back or a relaunch never re-rolls it), Shuffle with the shuffle animation, Customize opens Avatar
// Studio in draft mode. "Looks good!" and "Skip for now" both save it.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_loader.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/data/avatar_providers.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/onboarding_controller.dart';
import 'onboarding_shell.dart';
import '../../../core/ui/ui_state.dart';

class AvatarStepScreen extends ConsumerStatefulWidget {
  const AvatarStepScreen({super.key, required this.state, this.random});
  final OnboardingState state;
  final math.Random? random;

  @override
  ConsumerState<AvatarStepScreen> createState() => _AvatarStepScreenState();
}

class _AvatarStepScreenState extends ConsumerState<AvatarStepScreen> with SingleTickerProviderStateMixin, UiStateMixin {
  AvatarConfig? _avatar;
  bool _busy = false;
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
  }

  @override
  void dispose() {
    _shuffle.dispose();
    super.dispose();
  }

  Future<void> _reroll() async {
    final parts = await ref.read(avatarPartsProvider.future);
    final next = AvatarConfig.randomFrom(parts.free, widget.random);
    await ref.read(onboardingProvider.notifier).setAvatarDraft(next);
    ui.update(() => _avatar = next);
    _shuffle.forward(from: 0);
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
    final avatar = _avatar;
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
        VibraButton(
          key: const Key('ob-avatar-skip'),
          label: context.t('onboarding.avatar.skip'),
          variant: VibraButtonVariant.white,
          onPressed: avatar == null || _busy ? null : _save,
        ),
      ],
      children: [
        OnboardingTitle(context.t('onboarding.avatar.title'), context.t('onboarding.avatar.body'), icon: VIcons.dice),
        const SizedBox(height: 30),
        Center(
          child: avatar == null
              ? const SizedBox(height: 200, child: Center(child: VibraLoader()))
              : AnimatedBuilder(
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
                    child: VibraAvatar(avatar, size: 200, key: const Key('ob-avatar')),
                  ),
                ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            VibraButton(
              key: const Key('ob-shuffle'),
              label: context.t('onboarding.avatar.shuffle'),
              small: true,
              variant: VibraButtonVariant.ghost,
              icon: const VIcon(VIcons.dice, size: 18),
              onPressed: avatar == null ? null : _reroll,
            ),
            const SizedBox(width: 10),
            VibraButton(
              key: const Key('ob-customize'),
              label: context.t('onboarding.avatar.customize'),
              small: true,
              variant: VibraButtonVariant.ghost,
              icon: const VIcon(VIcons.pen, size: 18),
              onPressed: avatar == null ? null : _customize,
            ),
          ],
        ),
      ],
    );
  }
}
