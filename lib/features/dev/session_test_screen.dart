// Debug builds only: who is signed in and the onboarding step the API reported, with Sign out. Stands in
// for the onboarding screens (S02–S05) until their tickets, so the splash routing can be tried.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/session.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/vibra_typography.dart';
import '../../core/ui/vibra_button.dart';
import '../../core/ui/vibra_card.dart';
import '../../core/ui/ui_state.dart';

class SessionTestScreen extends ConsumerStatefulWidget {
  const SessionTestScreen({super.key, this.step});

  /// The onboarding step in the route, when opened as `/onboarding/<step>`.
  final String? step;

  @override
  ConsumerState<SessionTestScreen> createState() => _SessionTestScreenState();
}

class _SessionTestScreenState extends ConsumerState<SessionTestScreen> with UiStateMixin {
  bool _busy = false;

  Widget _row(String label, String value) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: VibraType.bodySmall.copyWith(color: c.muted)),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: VibraType.bodyStrong.copyWith(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final user = ref.watch(sessionProvider).user;
    final none = context.t('devSession.none');
    return Scaffold(
      backgroundColor: c.bg,
      appBar: AppBar(
        backgroundColor: c.bg,
        surfaceTintColor: c.bg,
        title: Text(context.t('devSession.title'), style: VibraType.titleSmall.copyWith(color: c.ink)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(context.t('devSession.body'), style: VibraType.bodySmall.copyWith(color: c.muted)),
          const SizedBox(height: 16),
          VibraCard(
            child: Column(
              children: [
                _row(context.t('devSession.user'), user?.id ?? none),
                _row(context.t('devSession.step'), widget.step ?? user?.onboardingStep ?? none),
                _row(context.t('devSession.name'), user?.displayName ?? none),
              ],
            ),
          ),
          const SizedBox(height: 20),
          VibraButton(
            key: const Key('dev-studio'),
            label: context.t('devSession.studio'),
            variant: VibraButtonVariant.ghost,
            onPressed: () => context.push('/me/avatar'),
          ),
          const SizedBox(height: 10),
          VibraButton(
            label: context.t('devSession.gallery'),
            variant: VibraButtonVariant.ghost,
            onPressed: () => context.push('/dev/gallery'),
          ),
          const SizedBox(height: 10),
          VibraButton(
            key: const Key('dev-sign-out'),
            label: context.t('devSession.signOut'),
            variant: VibraButtonVariant.white,
            loading: _busy,
            onPressed: () async {
              ui.update(() => _busy = true);
              await ref.read(sessionProvider.notifier).signOut();
            },
          ),
        ],
      ),
    );
  }
}
