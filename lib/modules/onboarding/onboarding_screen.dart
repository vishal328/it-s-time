import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';
import 'package:its_time/modules/onboarding/onboarding_controller.dart';
import 'package:its_time/modules/onboarding/onboarding_model.dart';
import 'package:its_time/modules/onboarding/onboarding_screen_widgets/expanding_dots_indicator.dart';

/// Designs "Onboarding1/2/3": one PageView, swipe or use the buttons.
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key, this.initialPage = 0});

  final int initialPage;

  /// Fixed height of the text block so nothing jumps between pages.
  static const _textBlockHeight = 176.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = onboardingControllerProvider(initialPage);
    final currentIndex = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final t = context.tokens;
    final l10n = context.l10n;
    final padding = MediaQuery.paddingOf(context);
    final total = onboardingList.length;

    return StatusBarStyle(
      child: Scaffold(
        backgroundColor: t.onbBg,
        body: Column(
          children: [
            // Top bar: "n of 3" and Skip.
            Padding(
              padding: EdgeInsets.fromLTRB(20, padding.top + 8, 20, 0),
              child: SizedBox(
                height: 44,
                child: Row(
                  children: [
                    Text(
                      l10n.stepOf(currentIndex + 1, total),
                      style: ts(14, FontWeight.w700, t.muted),
                    ),
                    const Spacer(),
                    if (!controller.isLastPage)
                      _SkipPill(
                        label: l10n.skip,
                        onTap: () => controller.onSkip(context),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  PageView.builder(
                    controller: controller.pageController,
                    onPageChanged: controller.onPageChanged,
                    itemCount: total,
                    itemBuilder: (context, index) =>
                        _OnboardingPage(item: onboardingList[index]),
                  ),
                  // Dots stay put while pages swipe underneath.
                  Positioned(
                    left: 28,
                    bottom: _textBlockHeight - 8,
                    child: ExpandingDotsIndicator(
                      count: total,
                      currentIndex: currentIndex,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(28, 28, 28, 40 + padding.bottom),
              child: Row(
                children: [
                  if (!controller.isFirstPage) ...[
                    _OutlinedBack(onTap: controller.onBack),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: controller.isLastPage
                        ? AppButton.primary(
                            label: l10n.letsStart,
                            onTap: () => controller.onNext(context),
                          )
                        : AppButton.primary(
                            label: l10n.continueLabel,
                            trailingChevron: true,
                            onTap: () => controller.onNext(context),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({required this.item});

  final OnboardingModel item;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 320,
                height: 320,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 320,
                      height: 320,
                      decoration: BoxDecoration(
                        color: t.glow,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Image.asset(
                      item.image,
                      width: 310,
                      height: 320,
                      fit: BoxFit.contain,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          height: OnboardingScreen._textBlockHeight,
          width: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8 + 12), // dots + gap
                Text(
                  item.title(l10n),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ts(30, FontWeight.w800, t.text, height: 1.15),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: Text(
                    item.description(l10n),
                    overflow: TextOverflow.fade,
                    style: ts(16, FontWeight.w400, t.muted, height: 1.55),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SkipPill extends StatelessWidget {
  const _SkipPill({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.tint,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          child: Text(label, style: ts(15, FontWeight.w700, t.tintText)),
        ),
      ),
    );
  }
}

class _OutlinedBack extends StatelessWidget {
  const _OutlinedBack({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: t.border, width: 1.5),
    );
    return Semantics(
      button: true,
      label: context.l10n.back,
      child: Material(
        color: Colors.transparent,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: SizedBox.square(
            dimension: 56,
            child: Center(child: AppIcon('back', size: 22, color: t.text)),
          ),
        ),
      ),
    );
  }
}
