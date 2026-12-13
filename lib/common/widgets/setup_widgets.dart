import 'package:flutter/material.dart';
import 'package:its_time/common/widgets/app_ui.dart';
import 'package:its_time/constant/app_utility/app_utils.dart';
import 'package:its_time/export/app_utils_exports.dart';

/// Top of the first-run steps: just Skip on the right.
class SetupTopBar extends StatelessWidget {
  const SetupTopBar({
    super.key,
    required this.step,
    required this.total,
    required this.onBack,
    required this.onSkip,
  });

  final int step;
  final int total;

  /// The phone's back gesture / button (there's no Back button on screen).
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    // Setup steps replace each other, so system back would close the app:
    // send it to the previous step instead.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack();
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top + 8,
          20,
          0,
        ),
        child: SizedBox(
          height: 44,
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextLink(label: context.l10n.skip, onTap: onSkip),
          ),
        ),
      ),
    );
  }
}

/// "STEP n OF 3" label.
class StepLabel extends StatelessWidget {
  const StepLabel({
    super.key,
    required this.step,
    required this.total,
    this.textAlign,
  });

  final int step;
  final int total;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    context.l10n.stepLabel(step, total),
    textAlign: textAlign,
    style: ts(13, FontWeight.w800, context.tokens.tintText, letterSpacing: 0.3),
  );
}

/// Blue card showing how the greeting will look on Home.
class HomePreviewCard extends StatelessWidget {
  const HomePreviewCard({super.key, required this.name, required this.leading});

  final String name;

  /// 40x40 leading widget (moon/sun box or the avatar).
  final Widget leading;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final l10n = context.l10n;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: t.hero,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          SizedBox.square(dimension: 40, child: leading),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.previewOnHome,
                  style: ts(12, FontWeight.w400, t.heroMuted),
                ),
                Text(
                  AppUtils.greetingLine(l10n, name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(17, FontWeight.w800, AppColors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Moon (or sun in the morning) in a translucent white box.
class TimeOfDayBadge extends StatelessWidget {
  const TimeOfDayBadge({super.key});

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: AppColors.white.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(13),
    ),
    child: AppIcon(
      AppUtils.isMorning() ? 'sun' : 'moon',
      size: 20,
      color: AppColors.white,
    ),
  );
}
