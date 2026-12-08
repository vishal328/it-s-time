// The vibes as duotone icons instead of emoji. The admin can add vibes; one this app does not know yet
// keeps its emoji, so nothing ever shows blank.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';
import 'icon_text.dart';
import 'vibra_icons.dart';

/// The icon and accent colour for a vibe key, or null for a vibe this version does not know.
(VIconData, Color)? vibeStyle(BuildContext context, String key) {
  final c = context.colors;
  return switch (key) {
    'wanna-chat' => (VIcons.chat, c.primary),
    'new-friends' => (VIcons.wave, c.gold),
    'romantic-mood' => (VIcons.hearts, c.pink),
    'low-mood' => (VIcons.rain, c.primary),
    'super-bored' => (VIcons.sleepy, c.gold),
    'overthinking' => (VIcons.thought, c.primary),
    'party-mood' => (VIcons.party, c.pink),
    'deep-talks' => (VIcons.moon, c.primary),
    _ => null,
  };
}

/// The vibe's icon in its accent colour (or its emoji), [size] tall.
class VibeGlyph extends StatelessWidget {
  const VibeGlyph({super.key, required this.vibeKey, required this.emoji, this.size = 24, this.color});
  final String vibeKey;
  final String emoji;
  final double size;

  /// Overrides the accent (white on the gradient button, for example).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final s = vibeStyle(context, vibeKey);
    if (s == null) return Text(emoji, style: VibraType.titleMedium.copyWith(fontSize: size * .9, height: 1.1));
    return VIcon(s.$1, size: size, color: color ?? s.$2);
  }
}

/// "icon + label" on one line, as in the vibe pills and the Discover rows.
class VibeLabel extends StatelessWidget {
  const VibeLabel({
    super.key,
    required this.vibeKey,
    required this.emoji,
    required this.label,
    this.style,
    this.iconColor,
    this.maxLines,
    this.overflow,
  });
  final String vibeKey;
  final String emoji;
  final String label;
  final TextStyle? style;
  final Color? iconColor;
  final int? maxLines;
  final TextOverflow? overflow;

  @override
  Widget build(BuildContext context) {
    final s = vibeStyle(context, vibeKey);
    if (s == null) return Text('$emoji $label', style: style, maxLines: maxLines, overflow: overflow);
    return IconText(s.$1, label, style: style, iconColor: iconColor ?? s.$2, maxLines: maxLines, overflow: overflow);
  }
}
