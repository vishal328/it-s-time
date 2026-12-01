import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// flutter_svg does not draw nested `<svg>` elements, so an asset that uses them shows up half empty.
void main() {
  test('asset SVGs have a single <svg> root', () {
    final bad = <String>[];
    for (final f in Directory('assets').listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.svg')) continue;
      if ('<svg'.allMatches(f.readAsStringSync()).length != 1) bad.add(f.path);
    }
    expect(bad, isEmpty, reason: 'Nested <svg> found; flatten to <g transform>');
  });
}
