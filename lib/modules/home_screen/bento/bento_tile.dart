import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:its_time/export/app_utils_exports.dart';

/// Height of the small (one-column) tiles. A minimum, so big text makes
/// them taller instead of clipping.
const bentoSmallHeight = 150.0;

/// Gap between tiles, both ways.
const bentoGap = 10.0;

/// A Bento board tile: radius 24, padding 14, clipped. Surface with a 1 px
/// border by default, or a [gradient] (with an optional [shadow]). With
/// [onTap] the whole tile is an ink button with a light haptic.
class BentoTile extends StatelessWidget {
  const BentoTile({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
    this.gradient,
    this.shadow = const [],
    this.minHeight,
    this.semanticLabel,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Gradient? gradient;
  final List<BoxShadow> shadow;

  /// [bentoSmallHeight] for the small tiles; wide tiles hug their content.
  final double? minHeight;

  /// Read instead of the tile's texts (whole-tile buttons).
  final String? semanticLabel;

  static const radius = 24.0;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final r = BorderRadius.circular(radius);
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight ?? 0),
      child: Padding(padding: padding, child: child),
    );
    Widget tile = Container(
      decoration: BoxDecoration(
        color: gradient == null ? t.surface : null,
        gradient: gradient,
        borderRadius: r,
        border: gradient == null ? Border.all(color: t.border) : null,
        boxShadow: gradient == null ? t.cardShadow : shadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          gradient == null ? radius - 1 : radius,
        ),
        child: Material(
          type: MaterialType.transparency,
          child: onTap == null
              ? content
              : InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onTap!();
                  },
                  child: content,
                ),
        ),
      ),
    );
    if (semanticLabel != null) {
      tile = Semantics(
        button: onTap != null,
        label: semanticLabel,
        excludeSemantics: true,
        onTap: onTap,
        child: tile,
      );
    }
    return tile;
  }
}

/// Two tiles side by side, equal width and height, gap 10.
class BentoRow extends StatelessWidget {
  const BentoRow({super.key, required this.left, required this.right});

  final Widget left;
  final Widget right;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: left),
        const SizedBox(width: bentoGap),
        Expanded(child: right),
      ],
    ),
  );
}
