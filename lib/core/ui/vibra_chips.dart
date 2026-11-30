// Chips and tags from the prototype: .chip (filter chips, 36 px, 12 px radius; on = primary or, with
// soft, lavender), .tag (profile tags; common = shared with you), .tagchip (tag picker, 38 px) and
// .segment (3-way switch). Horizontal chip rows scroll: VibraChipRow.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

class VibraChip extends StatelessWidget {
  const VibraChip({super.key, required this.label, this.selected = false, this.soft = false, this.count, this.icon, this.onTap, this.compact = false});

  final String label;
  final bool selected;

  /// The lavender selected style (.chip.soft.on).
  final bool soft;
  final int? count;
  final Widget? icon;
  final VoidCallback? onTap;

  /// The 30 px chip of S06's active-filter row (13 px text).
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color bg, Color fg, Color border) = !selected
        ? (c.card, c.chipText, c.line)
        : soft
            ? (c.lav2, c.primary, c.softBorder)
            : (c.primary, c.onPrimary, c.primary);
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: compact ? 30 : 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[IconTheme(data: IconThemeData(color: fg, size: 16), child: icon!), const SizedBox(width: 6)],
              Text(label, style: (compact ? VibraType.bodySmall.copyWith(fontWeight: FontWeight.w700) : VibraType.label).copyWith(color: fg)),
              if (count != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: selected && !soft ? c.onPrimary.withValues(alpha: .25) : c.lav2,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text('$count', style: VibraType.micro.copyWith(color: selected && !soft ? fg : c.primary)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A horizontally scrolling row of chips with 8 px gaps (.chips).
class VibraChipRow extends StatelessWidget {
  const VibraChipRow({super.key, required this.children, this.padding = EdgeInsets.zero});
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(children: [for (var i = 0; i < children.length; i++) ...[if (i > 0) const SizedBox(width: 8), children[i]]]),
      );
}

class VibraTag extends StatelessWidget {
  const VibraTag({super.key, required this.label, this.common = false, this.small = false});
  final String label;

  /// Shared with the viewer: filled primary.
  final bool common;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final style = (small ? VibraType.micro : VibraType.bodySmall.copyWith(fontWeight: FontWeight.w700))
        .copyWith(color: common ? c.onPrimary : c.tagText);
    return Container(
      padding: small ? const EdgeInsets.symmetric(horizontal: 8, vertical: 3) : const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(color: common ? c.primary : c.lav, borderRadius: BorderRadius.circular(small ? 8 : 10)),
      child: Text(label, style: style),
    );
  }
}

class VibraTagChip extends StatelessWidget {
  const VibraTagChip({super.key, required this.label, this.selected = false, this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: selected ? c.lav2 : c.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: selected ? c.primary : c.line, width: 1.5),
          ),
          // A shrink-wrapped row: the chip hugs its label (alignment would stretch it to full width).
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Text(label, style: VibraType.label.copyWith(color: selected ? c.primary : c.tagChipText))],
          ),
        ),
      ),
    );
  }
}

class VibraSegment<T> extends StatelessWidget {
  const VibraSegment({super.key, required this.options, required this.selected, required this.onChanged});
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: c.segmentBg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (final (value, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: value == selected,
                child: GestureDetector(
                  onTap: () => onChanged(value),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: value == selected ? c.card : null,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: value == selected ? [BoxShadow(color: c.shadow.withValues(alpha: .1), blurRadius: 8, offset: const Offset(0, 2))] : null,
                    ),
                    child: Text(label, style: VibraType.label.copyWith(color: value == selected ? c.ink : c.muted)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
