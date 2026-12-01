// The prototype's obShell(): round back button, "n/4" on the right, the 4-segment gradient progress
// bar, the scrolling page (20 px sides) and the footer (.ob-foot: 14 20 32, buttons 10 apart).
import 'package:flutter/material.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_sub_header.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/vibra_icons.dart';

class OnboardingShell extends StatelessWidget {
  const OnboardingShell({super.key, this.step, this.onBack, required this.children, required this.footer});

  /// 1 to 4; null hides the counter and the bar (permissions).
  final int? step;
  final VoidCallback? onBack;
  final List<Widget> children;
  final List<Widget> footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onBack != null)
              VibraSubHeader(
                title: '',
                onBack: onBack!,
                bottomPadding: 4,
                trailing: step == null
                    ? null
                    : Text(context.t('onboarding.step', {'n': '$step'}), style: VibraType.bodySmall.copyWith(color: c.muted, fontWeight: FontWeight.w700)),
              )
            else
              const SizedBox(height: 50),
            if (step != null) _Progress(step: step!),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [...children, const SizedBox(height: 20)]),
              ),
            ),
            Container(
              color: c.bg,
              padding: EdgeInsets.fromLTRB(20, 14, 20, 32 + MediaQuery.paddingOf(context).bottom * .5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, b) in footer.indexed) ...[if (i > 0) const SizedBox(height: 10), b],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// .progress: 4 bars, 6 px apart, 5 px tall, radius 3; done ones use the brand gradient.
class _Progress extends StatelessWidget {
  const _Progress({required this.step});
  final int step;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: context.t('onboarding.step', {'n': '$step'}),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
        child: Row(
          children: [
            for (var i = 1; i <= 4; i++) ...[
              if (i > 1) const SizedBox(width: 6),
              Expanded(
                child: Container(
                  key: Key('progress-$i-${i <= step ? 'on' : 'off'}'),
                  height: 5,
                  decoration: BoxDecoration(
                    color: i <= step ? null : c.stepTrack,
                    gradient: i <= step ? AppColors.gradient : null,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// .ob-title (27/800) and the muted line under it.
class OnboardingTitle extends StatelessWidget {
  const OnboardingTitle(this.title, this.subtitle, {super.key, this.icon});
  final String title, subtitle;

  /// After the title (where the prototype had an emoji).
  final VIconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        if (icon == null)
          Text(title, style: VibraType.onboardingTitle.copyWith(color: c.ink))
        else
          IconText(icon!, title, trailing: true, style: VibraType.onboardingTitle.copyWith(color: c.ink), iconColor: c.primary),
        const SizedBox(height: 6),
        Text(subtitle, style: VibraType.bodyLarge.copyWith(color: c.muted)),
      ],
    );
  }
}

/// The translation key for a refused onboarding save.
String onboardingErrorKey(Object e) => switch (e is ApiException ? e.code : '') {
  'UNDERAGE' => 'onboarding.error.underage',
  'AGE_LOCKED' => 'onboarding.error.ageLocked',
  'NAME_NOT_ALLOWED' => 'onboarding.error.name',
  'INVALID_NAME' => 'onboarding.error.nameLength',
  'INVALID_DATE_OF_BIRTH' => 'onboarding.error.dob',
  'NOT_ENOUGH_TAGS' => 'onboarding.error.minTags',
  'TOO_MANY_TAGS' => 'onboarding.error.maxTags',
  'TAG_UNAVAILABLE' || 'VIBE_UNAVAILABLE' || 'AVATAR_PART_HIDDEN' || 'AVATAR_INVALID' => 'onboarding.error.unavailable',
  'OFFLINE' || 'NETWORK' => 'auth.error.offline',
  _ => 'onboarding.error.generic',
};
