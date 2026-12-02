// G-03 Verified badge: a small primary circle with a white tick, next to a verified person's name on
// the profile, Discover and chat. Screen readers say "Verified".
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import 'vibra_icons.dart';

class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({super.key, this.size = 16});
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: context.t('verified.badge'),
      excludeSemantics: true,
      child: Container(
        key: const Key('verified-badge'),
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
        child: VIcon(VIcons.check, size: size * .62, color: c.onPrimary, strokeWidth: 3.2),
      ),
    );
  }
}
