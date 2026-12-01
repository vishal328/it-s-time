// Text with an icon where the prototype had an emoji (no emoji in the UI): the icon sits inline, sized
// to the text and tinted with its colour (or [iconColor]), before the text or after it ([trailing]).
import 'package:flutter/material.dart';

import 'vibra_icons.dart';

class IconText extends StatelessWidget {
  const IconText(
    this.icon,
    this.text, {
    super.key,
    this.style,
    this.iconColor,
    this.trailing = false,
    this.textAlign,
    this.maxLines,
    this.overflow,
  });
  final VIconData icon;
  final String text;
  final TextStyle? style;
  final Color? iconColor;
  final bool trailing;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// The inline span (for Text.rich lines built elsewhere).
  static InlineSpan span(VIconData icon, TextStyle style, {Color? color}) => WidgetSpan(
    alignment: PlaceholderAlignment.middle,
    child: VIcon(icon, size: (style.fontSize ?? 14) * 1.15, color: color ?? style.color),
  );

  @override
  Widget build(BuildContext context) {
    final s = DefaultTextStyle.of(context).style.merge(style);
    final i = span(icon, s, color: iconColor);
    return Text.rich(
      TextSpan(
        children: trailing ? [TextSpan(text: '$text '), i] : [i, TextSpan(text: ' $text')],
      ),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
