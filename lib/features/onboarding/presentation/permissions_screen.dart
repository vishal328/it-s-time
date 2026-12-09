// After S05: ask for notifications (the system prompt follows), in the onboarding style. A preview of
// the pushes Vibra sends (a message, a follow, a like) shows what turning them on gets you. Either way,
// finish: the welcome toast and Home.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/session.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/push/push_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_toast.dart';
import '../../avatar/vibra_avatar.dart';
import '../data/onboarding_controller.dart';
import 'onboarding_shell.dart';

class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> with UiStateMixin {
  bool _busy = false;

  Future<void> _allow() async {
    ui.update(() => _busy = true);
    final backend = ref.read(pushBackendProvider);
    if (backend.available) {
      await backend.requestPermission();
      await ref.read(pushServiceProvider).register();
    }
    _finish();
  }

  void _finish() {
    if (!mounted) return;
    final state = ref.read(onboardingProvider).value;
    final name = state?.details.displayName ?? ref.read(sessionProvider).user?.displayName ?? '';
    // The admin's welcome text (System → Onboarding) in the phone's language, else English, else ours.
    final texts = state?.settings.welcomeText ?? const <String, String>{};
    final lang = Localizations.localeOf(context).languageCode;
    final text = texts[lang] ?? texts['en'];
    final message = text != null && name.isNotEmpty
        ? text.replaceAll('{name}', name)
        : context.t(name.isEmpty ? 'onboarding.welcomeNoName' : 'onboarding.welcome', {'name': name});
    VibraToast.show(context, message, icon: VIcons.party);
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return OnboardingShell(
      centered: true,
      footer: [
        VibraButton(
          key: const Key('ob-allow'),
          label: context.t('onboarding.permissions.allow'),
          icon: const VIcon(VIcons.bell, size: 20),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: _allow,
        ),
        VibraButton(
          key: const Key('ob-not-now'),
          label: context.t('onboarding.permissions.later'),
          variant: VibraButtonVariant.ghost,
          onPressed: _busy ? null : _finish,
        ),
      ],
      children: [
        const _PushPreview(),
        const SizedBox(height: 20),
        Text(
          context.t('onboarding.permissions.title'),
          textAlign: TextAlign.center,
          style: VibraType.onboardingTitle.copyWith(color: c.ink),
        ),
        const SizedBox(height: 8),
        Text(
          context.t('onboarding.permissions.body'),
          textAlign: TextAlign.center,
          style: VibraType.bodyLarge.copyWith(color: c.muted),
        ),
      ],
    );
  }
}

/// Three sample pushes stacked under a gradient bell, on a soft glow. Each card slides in after the
/// one before it; under "reduce motion" they simply show.
class _PushPreview extends StatelessWidget {
  const _PushPreview();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final samples = [
      (AvatarConfig.prototypeSeeded(41), 'name1', 'message', VIcons.chat),
      (AvatarConfig.prototypeSeeded(42), 'name2', 'follow', VIcons.user),
      (AvatarConfig.prototypeSeeded(44), 'name3', 'like', VIcons.heartF),
    ];
    return ExcludeSemantics(
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          // The glow behind the bell and the cards.
          Positioned(
            top: 0,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [c.lav2, c.lav2.withValues(alpha: 0)], stops: const [0, 1]),
              ),
            ),
          ),
          Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.gradient,
                  boxShadow: [
                    BoxShadow(color: c.primary.withValues(alpha: .35), blurRadius: 24, offset: const Offset(0, 10)),
                  ],
                ),
                alignment: Alignment.center,
                child: VIcon(VIcons.bell, size: 30, color: c.onPrimary),
              ),
              const SizedBox(height: 20),
              for (final (i, (avatar, name, kind, icon)) in samples.indexed)
                _SlideIn(
                  index: i,
                  child: Padding(
                    // Each card a little narrower and lighter than the one above: a stack of pushes.
                    padding: EdgeInsets.fromLTRB(i * 10.0, 0, i * 10.0, 10),
                    child: Opacity(
                      opacity: 1 - i * .18,
                      child: _SamplePush(
                        avatar: avatar,
                        icon: icon,
                        title: context.t('onboarding.permissions.sample.$name'),
                        body: context.t('onboarding.permissions.sample.$kind'),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A push as the phone shows it: the sender's face with the kind's badge, name, text and "Just now".
class _SamplePush extends StatelessWidget {
  const _SamplePush({required this.avatar, required this.icon, required this.title, required this.body});
  final AvatarConfig avatar;
  final VIconData icon;
  final String title, body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.line),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 18, offset: const Offset(0, 6))],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                ClipOval(child: VibraAvatar(avatar, size: 44)),
                Positioned(
                  right: -3,
                  bottom: -3,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.gradient,
                      border: Border.all(color: c.card, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: VIcon(icon, size: 10, color: c.onPrimary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: VibraType.bodyStrong.copyWith(color: c.ink),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(context.t('time.justNow'), style: VibraType.caption.copyWith(color: c.muted)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  body,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VibraType.bodySmall.copyWith(color: c.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Slides a sample push down into place, 120 ms after the one before it.
class _SlideIn extends StatelessWidget {
  const _SlideIn({required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = 200 + index * 120;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 480 + delay),
      curve: Interval(delay / (480 + delay), 1, curve: Curves.easeOutBack),
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, -16 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}
