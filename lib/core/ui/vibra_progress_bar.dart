// A thin progress bar with the brand gradient on a lavender track (the prototype has no Material
// progress indicators).
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class VibraProgressBar extends StatelessWidget {
  const VibraProgressBar({super.key, required this.value, this.height = 6});

  /// 0..1
  final double value;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      value: '${(value.clamp(0, 1) * 100).round()}%',
      child: Container(
        height: height,
        decoration: BoxDecoration(color: c.lav2, borderRadius: BorderRadius.circular(height)),
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0, 1),
          child: Container(
            decoration: BoxDecoration(gradient: AppColors.gradient, borderRadius: BorderRadius.circular(height)),
          ),
        ),
      ),
    );
  }
}
