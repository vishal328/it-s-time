// The prototype's obShell(): round back button, "n/4" on the right, the 4-segment gradient progress
// bar, the scrolling page (20 px sides) and the footer (.ob-foot: 14 20 32, buttons 10 apart).
// Motion: the progress fills from the last step to this one, and the page's parts (title, fields,
// chips) rise in one after another; under "reduce motion" everything simply shows. A long page gets a
// hairline under the bar once it scrolls, and fades out above the footer while there is more below.
import 'package:flutter/material.dart';

import '../../../core/api/api_client.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/pressable.dart';
import '../../../core/ui/icon_text.dart';
import '../../../core/ui/ui_state.dart';
import '../../../core/ui/vibra_icons.dart';

class OnboardingShell extends StatefulWidget {
  const OnboardingShell({super.key, this.step, this.onBack, this.centered = false, required this.children, required this.footer});

  /// 1 to 4; null hides the counter and the bar (permissions).
  final int? step;
  final VoidCallback? onBack;
  final List<Widget> children;
  final List<Widget> footer;

  /// Centres a short page in the space above the footer (it still scrolls when taller).
  final bool centered;

  @override
  State<OnboardingShell> createState() => _OnboardingShellState();
}

class _OnboardingShellState extends State<OnboardingShell> with UiStateMixin {
  /// Scrolled away from the top (the hairline under the bar) / more below (the fade above the footer).
  bool _scrolled = false, _more = false;

  bool _onScroll(ScrollMetrics m) {
    final scrolled = m.pixels > 1, more = m.extentAfter > 1;
    if (scrolled != _scrolled || more != _more) {
      ui.update(() {
        _scrolled = scrolled;
        _more = more;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final step = widget.step, onBack = widget.onBack, centered = widget.centered;
    return Scaffold(
      backgroundColor: c.bg,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // One row: back, the progress bar across the middle, and the step in a pill.
            if (onBack != null || step != null) _TopBar(step: step, onBack: onBack) else const SizedBox(height: 50),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 1,
              color: _scrolled ? c.line : c.line.withValues(alpha: 0),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: NotificationListener<ScrollMetricsNotification>(
                      onNotification: (n) => _onScroll(n.metrics),
                      child: NotificationListener<ScrollNotification>(
                        onNotification: (n) => _onScroll(n.metrics),
                        child: LayoutBuilder(
                          builder: (context, box) => SingleChildScrollView(
                            key: const Key('ob-scroll'),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minHeight: centered ? box.maxHeight : 0),
                              child: Column(
                                mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final (i, child) in widget.children.indexed) OnboardingReveal(index: i, child: child),
                                  const SizedBox(height: 20),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // More below: the page fades into the footer instead of being cut off.
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: 28,
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 200),
                        opacity: _more ? 1 : 0,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [c.bg.withValues(alpha: 0), c.bg],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              color: c.bg,
              padding: EdgeInsets.fromLTRB(20, 10, 20, 32 + MediaQuery.paddingOf(context).bottom * .5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, b) in widget.footer.indexed) ...[if (i > 0) const SizedBox(height: 10), b],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The top of every step: the round back button, one progress bar filling the space between (it grows
/// from the last step's length to this one's), and "3/4" in a soft pill.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.step, required this.onBack});
  final int? step;
  final VoidCallback? onBack;

  static const _steps = 4;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final step = this.step;
    final animate = !MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: SizedBox(
        height: 44,
        child: Row(
          children: [
            if (onBack != null)
              Semantics(
                button: true,
                label: context.t('common.back'),
                excludeSemantics: true,
                child: Pressable(
                  scale: .9,
                  child: GestureDetector(
                    key: const Key('ob-back'),
                    onTap: onBack,
                    child: Container(
                      width: 42,
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.card,
                        shape: BoxShape.circle,
                        boxShadow: [BoxShadow(color: c.shadow.withValues(alpha: .08), blurRadius: 10, offset: const Offset(0, 2))],
                      ),
                      child: VIcon(VIcons.back, color: c.ink, size: 22),
                    ),
                  ),
                ),
              )
            else
              const SizedBox(width: 42),
            if (step != null) ...[
              const SizedBox(width: 16),
              Expanded(
                child: Semantics(
                  label: context.t('onboarding.step', {'n': '$step'}),
                  excludeSemantics: true,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: animate ? (step - 1) / _steps : step / _steps, end: step / _steps),
                    duration: const Duration(milliseconds: 700),
                    curve: Curves.easeOutCubic,
                    builder: (_, v, _) => Container(
                      height: 8,
                      decoration: BoxDecoration(color: c.stepTrack, borderRadius: BorderRadius.circular(4)),
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        key: const Key('ob-progress'),
                        widthFactor: v.clamp(0.0, 1.0),
                        heightFactor: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.gradient,
                            borderRadius: BorderRadius.circular(4),
                            boxShadow: [BoxShadow(color: c.primary.withValues(alpha: .35), blurRadius: 8, offset: const Offset(0, 2))],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(999)),
                child: Text(
                  context.t('onboarding.step', {'n': '$step'}),
                  style: VibraType.bodySmall.copyWith(color: c.primaryText, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One part of an onboarding page, rising and fading in 70 ms after the one before it.
class OnboardingReveal extends StatelessWidget {
  const OnboardingReveal({super.key, required this.index, required this.child});
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = (index * 70).clamp(0, 560);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 520 + delay),
      curve: Interval(delay / (520 + delay), 1, curve: Curves.easeOutCubic),
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 18 * (1 - t)), child: child),
      ),
      child: child,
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
          IconText(
            icon!,
            title,
            trailing: true,
            style: VibraType.onboardingTitle.copyWith(color: c.ink),
            iconColor: c.primary,
          ),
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
