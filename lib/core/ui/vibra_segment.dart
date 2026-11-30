// .segment from the prototype: a lavender track with equal buttons; the selected one is white with a
// soft shadow. Used by S17 (Followers / Following) and later list screens.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

class VibraSegment extends StatelessWidget {
  const VibraSegment({super.key, required this.labels, required this.selected, required this.onSelect});
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.segmentBg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                child: GestureDetector(
                  key: Key('segment-$i'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == selected ? c.card : null,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: i == selected ? const [AppColors.segmentOnShadow] : null,
                    ),
                    child: Text(label, style: VibraType.label.copyWith(color: i == selected ? c.ink : c.muted)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
