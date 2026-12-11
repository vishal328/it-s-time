// S05 · What's your vibe today? (optional, and it says so): the server's vibes as 2-column cards, one pick (tap again to
// clear). "Let's go 🚀" saves it and finishes onboarding.
import '../../../core/ui/vibe_icon.dart';
import '../../../core/ui/pop_on_select.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/generated/vibra_api.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/onboarding_controller.dart';
import 'onboarding_shell.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/sound/vibra_sound.dart';

class VibeStepScreen extends ConsumerStatefulWidget {
  const VibeStepScreen({super.key, required this.state});
  final OnboardingState state;

  @override
  ConsumerState<VibeStepScreen> createState() => _VibeStepScreenState();
}

class _VibeStepScreenState extends ConsumerState<VibeStepScreen> with UiStateMixin {
  late String? _vibe = widget.state.vibe?.key;
  bool _busy = false;

  Future<void> _finish() async {
    ui.update(() => _busy = true);
    try {
      await ref.read(onboardingProvider.notifier).saveVibe(_vibe);
      Feel.success();
      if (mounted) context.go('/onboarding/permissions');
    } catch (e) {
      if (!mounted) return;
      VibraToast.show(context, context.t(onboardingErrorKey(e)));
      ui.update(() => _busy = false);
    }
  }

  Widget _card(BuildContext context, OnboardingStateVibesItem v) {
    final c = context.colors;
    final on = _vibe == v.key;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        key: Key('ob-vibe-${v.key}'),
        onTap: () => ui.update(() => _vibe = on ? null : v.key),
        child: PopOnSelect(
          selected: on,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: on ? c.primary : Colors.transparent, width: 2),
              boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The icon sits in a soft disc of its accent colour, which fills in when picked.
                Builder(
                  builder: (context) {
                    final accent = vibeStyle(context, v.key)?.$2 ?? c.primary;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: on ? .22 : .1),
                        shape: BoxShape.circle,
                      ),
                      child: VibeGlyph(vibeKey: v.key, emoji: v.emoji, size: 26),
                    );
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  v.label,
                  style: VibraType.bodyStrong.copyWith(color: c.ink, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return OnboardingShell(
      step: 4,
      onBack: () => context.go('/onboarding/tags'),
      footer: [
        VibraButton(
          key: const Key('ob-finish'),
          label: context.t('onboarding.vibe.go'),
          icon: const VIcon(VIcons.rocket, size: 20),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: _finish,
        ),
      ],
      children: [
        OnboardingTitle(
          context.t('onboarding.vibe.title'),
          context.t('onboarding.vibe.optional', {'hours': '${widget.state.settings.vibeHours}'}),
        ),
        const SizedBox(height: 20),
        // 2 columns, 10 px gaps; each row as tall as its taller card (content-sized, as the prototype).
        for (var i = 0; i < widget.state.vibes.length; i += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: _card(context, widget.state.vibes[i])),
                  const SizedBox(width: 10),
                  Expanded(child: i + 1 < widget.state.vibes.length ? _card(context, widget.state.vibes[i + 1]) : const SizedBox()),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
