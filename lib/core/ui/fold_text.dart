// Text that starts folded, Instagram style: the last visible line ends with "… See more" inline, and
// opened it ends with "See less". Tapping the text toggles it, with a smooth height change. Short text
// that fits shows as plain text, with no link. Used for profile bios.
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/app_colors.dart';
import '../theme/vibra_motion.dart';
import 'ui_state.dart';

class FoldText extends StatefulWidget {
  const FoldText(this.text, {super.key, required this.style, this.lines = 2});
  final String text;
  final TextStyle style;

  /// Lines shown while folded.
  final int lines;

  @override
  State<FoldText> createState() => _FoldTextState();
}

class _FoldTextState extends State<FoldText> with UiStateMixin {
  bool _open = false;

  /// The longest start of [text] that, followed by "… [more]", still fits in [widget.lines] lines.
  String _cut(String text, String more, double width, TextScaler scaler, TextDirection dir) {
    bool fits(int n) {
      final p = TextPainter(
        text: TextSpan(
          style: widget.style,
          children: [
            TextSpan(text: '${text.substring(0, n).trimRight()}… '),
            TextSpan(text: more, style: _link),
          ],
        ),
        maxLines: widget.lines,
        textDirection: dir,
        textScaler: scaler,
      )..layout(maxWidth: width);
      final ok = !p.didExceedMaxLines;
      p.dispose();
      return ok;
    }

    var lo = 0, hi = text.length;
    while (lo < hi) {
      final mid = (lo + hi + 1) ~/ 2;
      if (fits(mid)) {
        lo = mid;
      } else {
        hi = mid - 1;
      }
    }
    // End on a whole word when there is one in the last stretch, so it never stops mid-word.
    final space = text.lastIndexOf(' ', lo);
    // No "slowly.…": trailing punctuation goes before the ellipsis.
    return text.substring(0, space > lo - 14 && space > 0 ? space : lo).trimRight().replaceFirst(RegExp(r'[.,;:!?]+$'), '');
  }

  TextStyle get _link => widget.style.copyWith(color: context.colors.muted, fontWeight: FontWeight.w800);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaler = MediaQuery.textScalerOf(context);
      final dir = Directionality.of(context);
      final measure = TextPainter(
        text: TextSpan(text: widget.text, style: widget.style),
        maxLines: widget.lines,
        textDirection: dir,
        textScaler: scaler,
      )..layout(maxWidth: box.maxWidth);
      final longer = measure.didExceedMaxLines;
      measure.dispose();
      if (!longer) return Text(widget.text, style: widget.style);

      final more = context.t('profile.seeMore');
      final less = context.t('profile.seeLess');
      final shown = _open
          ? Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${widget.text} '),
                  TextSpan(text: less, style: _link),
                ],
              ),
              key: const ValueKey('open'),
              style: widget.style,
            )
          : Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: '${_cut(widget.text, more, box.maxWidth, scaler, dir)}… '),
                  TextSpan(text: more, style: _link),
                ],
              ),
              key: const ValueKey('folded'),
              maxLines: widget.lines,
              style: widget.style,
            );
      return Semantics(
        button: true,
        child: GestureDetector(
          key: const Key('fold-toggle'),
          behavior: HitTestBehavior.opaque,
          onTap: () => ui.update(() => _open = !_open),
          child: AnimatedSize(duration: VibraMotion.medium, curve: VibraMotion.enter, alignment: Alignment.topCenter, child: shown),
        ),
      );
    },
  );
}
