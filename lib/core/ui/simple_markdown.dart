// The CMS pages' simple formatting (S-04): "# " and "## " headings, "- " bullets, and paragraphs
// separated by blank lines. Anything else is plain text, so a typo in admin never breaks the page.
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/vibra_typography.dart';

class SimpleMarkdown extends StatelessWidget {
  const SimpleMarkdown(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final blocks = <Widget>[];
    final para = <String>[];
    void flush() {
      if (para.isEmpty) return;
      blocks.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Text(para.join(' '), style: VibraType.body.copyWith(color: c.chipText, height: 1.5)),
        ),
      );
      para.clear();
    }

    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) {
        flush();
      } else if (line.startsWith('## ')) {
        flush();
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Text(line.substring(3), style: VibraType.headline.copyWith(color: c.ink)),
          ),
        );
      } else if (line.startsWith('# ')) {
        flush();
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(line.substring(2), style: VibraType.titleSmall.copyWith(color: c.ink)),
          ),
        );
      } else if (line.startsWith('- ')) {
        flush();
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 9, right: 10),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                  ),
                ),
                Expanded(
                  child: Text(line.substring(2), style: VibraType.body.copyWith(color: c.chipText, height: 1.5)),
                ),
              ],
            ),
          ),
        );
      } else {
        para.add(line);
      }
    }
    flush();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: blocks);
  }
}
