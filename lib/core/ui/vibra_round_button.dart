// Round header button (.rb): 42 px white circle with a soft shadow, an icon, and the pink count
// badge (.dot) at its top right. On iPhone it is a Liquid Glass circle.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'liquid_glass.dart';
import 'vibra_icons.dart';
import 'pressable.dart';

class VibraRoundButton extends StatelessWidget {
  const VibraRoundButton({super.key, required this.icon, required this.label, required this.onTap, this.badge = 0, this.iconSize = 21});
  final VIconData icon;

  /// For screen readers.
  final String label;
  final VoidCallback onTap;
  final int badge;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Pressable(
          scale: .9,
          child: SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: LiquidGlass(
                    circle: true,
                    tint: .55,
                    shadows: [
                      BoxShadow(
                        color: c.shadow.withValues(alpha: c.shadow.a * 1.2),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ],
                    fallback: BoxDecoration(
                      color: c.card,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: c.shadow.withValues(alpha: c.shadow.a * 1.6),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: VIcon(icon, size: iconSize, color: c.ink),
                    ),
                  ),
                ),
                if (badge > 0)
                  Positioned(
                    top: -2,
                    right: -2,
                    child: Container(
                      constraints: const BoxConstraints(minWidth: 18),
                      height: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.pink,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: c.bg, width: 2),
                      ),
                      child: Text('$badge', style: VibraType.badge.copyWith(color: c.onPrimary)),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
