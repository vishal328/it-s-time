// After S05: ask for notifications (the system prompt follows), in the onboarding style. Either way,
// finish: the welcome toast and Home.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/session.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/push/push_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_icons.dart';
import '../../../core/ui/vibra_toast.dart';
import '../data/onboarding_controller.dart';
import 'onboarding_shell.dart';
import '../../../core/ui/ui_state.dart';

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
      footer: [
        VibraButton(
          key: const Key('ob-allow'),
          label: context.t('onboarding.permissions.allow'),
          variant: VibraButtonVariant.gradient,
          loading: _busy,
          onPressed: _allow,
        ),
        VibraButton(
          key: const Key('ob-not-now'),
          label: context.t('onboarding.permissions.later'),
          variant: VibraButtonVariant.white,
          onPressed: _busy ? null : _finish,
        ),
      ],
      children: [
        const SizedBox(height: 40),
        Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(color: c.lav2, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: VIcon(VIcons.bell, size: 56, color: c.primary),
          ),
        ),
        const SizedBox(height: 8),
        OnboardingTitle(context.t('onboarding.permissions.title'), context.t('onboarding.permissions.body'), icon: VIcons.bell),
        const SizedBox(height: 16),
        for (final key in ['messages', 'requests', 'likes'])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                VIcon(VIcons.check, size: 18, color: c.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(context.t('onboarding.permissions.$key'), style: VibraType.body.copyWith(color: c.ink)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
