// .toggle: a 46 x 28 pill (grey off, primary on) with a white 22 px knob that slides across. On iPhone it
// takes the iOS switch's proportions (51 x 31, 27 px knob) so it feels native, in the brand colour.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'liquid_glass.dart';
import '../sound/vibra_sound.dart';

class VibraToggle extends StatelessWidget {
  const VibraToggle({super.key, required this.value, required this.onChanged, required this.label});
  final bool value;
  final ValueChanged<bool>? onChanged;

  /// For screen readers.
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ios = isApple(context);
    final (w, h, knob) = ios ? (51.0, 31.0, 27.0) : (46.0, 28.0, 22.0);
    return Semantics(
      toggled: value,
      label: label,
      button: true,
      child: GestureDetector(
        onTap: onChanged == null
            ? null
            : () {
                onChanged!(!value);
                // After the change, so switching sounds on is heard.
                Feel.tick();
              },
        child: AnimatedContainer(
          duration: Duration(milliseconds: ios ? 260 : 200),
          curve: ios ? Curves.easeOutBack : Curves.linear,
          width: w,
          height: h,
          padding: EdgeInsets.all((h - knob) / 2),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: BoxDecoration(color: value ? c.primary : context.tones.toggleOff, borderRadius: BorderRadius.circular(h / 2)),
          child: Container(
            width: knob,
            height: knob,
            decoration: const BoxDecoration(color: AppColors.toggleKnob, shape: BoxShape.circle, boxShadow: [AppColors.toggleKnobShadow]),
          ),
        ),
      ),
    );
  }
}
