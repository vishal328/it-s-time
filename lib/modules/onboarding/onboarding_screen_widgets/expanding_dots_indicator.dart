import 'package:flutter/material.dart';
import 'package:its_time/export/app_utils_exports.dart';

/// Pagination dots where the active dot stretches into a pill.
/// Design: active 28x8, others 8x8, radius 4, gap 6, 200 ms.
class ExpandingDotsIndicator extends StatelessWidget {
  final int count;
  final int currentIndex;
  final double dotSize;
  final double expandedWidth;
  final double spacing;
  final Color? activeColor;
  final Color? inactiveColor;
  final Duration duration;

  const ExpandingDotsIndicator({
    super.key,
    required this.count,
    required this.currentIndex,
    this.dotSize = 8,
    this.expandedWidth = 28,
    this.spacing = 6,
    this.activeColor,
    this.inactiveColor,
    this.duration = const Duration(milliseconds: 200),
  });

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(count, (index) {
        final isActive = index == currentIndex;
        return AnimatedContainer(
          duration: duration,
          curve: Curves.easeInOut,
          margin: EdgeInsets.only(left: index == 0 ? 0 : spacing),
          height: dotSize,
          width: isActive ? expandedWidth : dotSize,
          decoration: BoxDecoration(
            color: isActive
                ? (activeColor ?? t.primary)
                : (inactiveColor ?? t.border),
            borderRadius: BorderRadius.circular(dotSize / 2),
          ),
        );
      }),
    );
  }
}
