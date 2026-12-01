// No emoji in the app's UI: icons (VIcons) take their place. Content people type (chat, posts) and
// content from the server (vibes, tag categories, flags, the reaction set) is not in lib/ and is left
// alone. A line may opt out with "emoji-ok:" in a comment on the line above (content, not UI).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Emoji code points: pictographs, symbols and dingbats, flags (typographic marks such as → ✓ ✕
/// are fine).
bool _isEmoji(int r) =>
    (r >= 0x1F000 && r <= 0x1FAFF) || // pictographs, emoticons, transport, flags, symbols
    (r >= 0x2600 && r <= 0x26FF) || // miscellaneous symbols (♀ ♂ ⚧ ☕ ⚡ …)
    const {
      0x2702,
      0x2705,
      0x2708,
      0x2709,
      0x270C,
      0x270D,
      0x270F,
      0x2712,
      0x2714,
      0x2716,
      0x271D,
      0x2721,
      0x2728,
      0x2733,
      0x2734,
      0x2744,
      0x2747,
      0x274C,
      0x274E,
      0x2753,
      0x2754,
      0x2755,
      0x2757,
      0x2763,
      0x2764,
      0x2795,
      0x2796,
      0x2797,
      0x27A1,
      0x27B0,
      0x27BF,
      0x2B50,
      0x2B55,
      0x2B1B,
      0x2B1C,
      0x231A,
      0x231B,
      0x23F0,
      0x23F3,
      0x2934,
      0x2935,
      0x3030,
      0x303D,
      0x3297,
      0x3299,
    }.contains(r);

void main() {
  test('no emoji in lib/ (code and strings)', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') && !f.path.endsWith('.arb')) continue;
      if (f.path.contains('/generated/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue; // comments may quote the prototype
        if (i > 0 && lines[i - 1].contains('emoji-ok:')) continue;
        if (line.runes.any(_isEmoji)) offenders.add('${f.path}:${i + 1}: ${line.trim()}');
      }
    }
    expect(offenders, isEmpty, reason: 'Use a VIcon instead of an emoji.');
  });
}
