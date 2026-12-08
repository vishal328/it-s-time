// R-04: a chat streak (days in a row you both wrote): a flame and the number, on S11 rows and the S13
// header. While today is not done yet ([atRisk]) a small clock follows, and the label says so.
import 'package:flutter/material.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/vibra_typography.dart';
import '../../../core/ui/vibra_icons.dart';

class StreakBadge extends StatelessWidget {
  const StreakBadge({super.key, required this.days, required this.atRisk});
  final int days;
  final bool atRisk;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.t(atRisk ? 'streak.atRisk' : 'streak.label', {'n': '$days'}),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const VIcon(VIcons.flame, size: 14, color: AppColors.streakFlame),
          const SizedBox(width: 2),
          Text(
            '$days',
            style: VibraType.micro.copyWith(color: AppColors.streakFlame, fontWeight: FontWeight.w800),
          ),
          if (atRisk) ...[
            const SizedBox(width: 2),
            const VIcon(VIcons.clock, size: 11, color: AppColors.streakFlame),
          ],
        ],
      ),
    );
  }
}
