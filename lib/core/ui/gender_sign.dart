// Gender badge (.gender): 18 px rounded square with ♀ (f), ♂ (m) or ⚧ (n). Used on S07 and S06.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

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
      child: Text(
        const {'f': '♀', 'm': '♂', 'n': '⚧'}[g]!,
        style: VibraType.micro.copyWith(color: fg, fontWeight: FontWeight.w900),
      ),
    );
  }
}
