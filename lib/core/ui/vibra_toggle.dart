// .toggle: a 46 x 28 pill (grey off, primary on) with a white 22 px knob that slides across.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class VibraToggle extends StatelessWidget {
  const VibraToggle({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// For screen readers.
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      toggled: value,
      label: label,
      button: true,
      child: GestureDetector(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 46,
          height: 28,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(color: value ? c.primary : AppColors.toggleOff, borderRadius: BorderRadius.circular(14)),
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(color: AppColors.toggleKnob, shape: BoxShape.circle, boxShadow: [AppColors.toggleKnobShadow]),
          ),
        ),
      ),
    );
  }
}
