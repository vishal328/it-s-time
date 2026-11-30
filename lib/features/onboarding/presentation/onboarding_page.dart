// /onboarding/:step: loads the server's onboarding state once, then shows that step's screen.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/vibra_button.dart';
import '../../../core/ui/vibra_loader.dart';
import '../data/onboarding_controller.dart';
import 'avatar_screen.dart';
import 'details_screen.dart';
import 'permissions_screen.dart';
import 'tags_screen.dart';
import 'vibe_screen.dart';

class OnboardingPage extends ConsumerWidget {
  const OnboardingPage({super.key, required this.step});
  final String step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (step == 'permissions') return const PermissionsScreen();
    final state = ref.watch(onboardingProvider);
    final value = state.value;
    if (value == null) {
      return Scaffold(
        backgroundColor: context.colors.bg,
        body: Center(
          child: state.hasError
              ? VibraButton(
                  label: context.t('common.retry'),
                  variant: VibraButtonVariant.ghost,
                  expand: false,
                  onPressed: () => ref.invalidate(onboardingProvider),
                )
              : const VibraLoader(),
        ),
      );
    }
    return switch (step) {
      'avatar' => AvatarStepScreen(state: value),
      'tags' => TagsStepScreen(state: value),
      'vibe' => VibeStepScreen(state: value),
      _ => DetailsScreen(state: value),
    };
  }
}
