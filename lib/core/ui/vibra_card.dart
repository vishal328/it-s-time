// .card: white surface, 22 px radius (--r), soft lavender shadow.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'pressable.dart';

const kVibraRadius = 22.0;

class VibraCard extends StatelessWidget {
  const VibraCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  /// The card's fill; the theme's card colour when null (a locked badge uses the softer one).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? c.card,
        borderRadius: BorderRadius.circular(kVibraRadius),
        boxShadow: [BoxShadow(color: c.shadow, blurRadius: 14, offset: const Offset(0, 2))],
      ),
      child: child,
    );
    return onTap == null
        ? box
        : GestureDetector(
            onTap: onTap,
            child: Pressable(scale: .98, child: box),
          );
  }
}
