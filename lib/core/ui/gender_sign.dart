// Gender badge (.gender): 18 px rounded square with the female, male or transgender sign (icons, no
// emoji). Used on S07 and S06.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'vibra_icons.dart';

class GenderSign extends StatelessWidget {
  const GenderSign(this.g, {super.key});

  /// 'f', 'm' or 'n'.
  final String g;

  /// The badge for a profile gender (woman, man, non_binary); null for none or "prefer not to say".
  static String? codeOf(String? profileGender) => const {'woman': 'f', 'man': 'm', 'non_binary': 'n'}[profileGender];

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = AppColors.genderBadge[g]!;
    return Container(
      key: Key('gender-$g'),
      width: 18,
      height: 18,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: VIcon(const {'f': VIcons.female, 'm': VIcons.male, 'n': VIcons.transgender}[g]!, size: 13, color: fg),
    );
  }
}
