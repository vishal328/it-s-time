// CLAUDE.md: widgets use the theme only (no hex colours, no raw TextStyle) and no Material progress
// spinners or other icon packages. The brand-kit copies and the theme files are the exceptions.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _allowed = {
  'lib/core/theme/app_colors.dart',
  'lib/core/theme/vibra_typography.dart',
  // Copied from docs/brand: they carry their own brand colours.
  'lib/core/ui/vibra_icons.dart',
  'lib/core/ui/vibra_loader.dart',
  'lib/features/avatar/vibra_avatar.dart',
};

void main() {
  test('no colour or text-style literals, spinners or Material icons in widget code', () {
    final files = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart') && !f.path.endsWith('.g.dart') && !f.path.contains('/generated/'))
        .where((f) => !_allowed.contains(f.path));
    final problems = <String>[];
    for (final f in files) {
      final src = f.readAsStringSync();
      for (final (pattern, why) in [
        (RegExp(r'Color\(0x'), 'hex colour'),
        (RegExp(r'(?<![A-Za-z])Colors\.(?!transparent)'), 'Material colour'),
        (RegExp(r'\bTextStyle\('), 'TextStyle literal'),
        (RegExp(r'CircularProgressIndicator|LinearProgressIndicator'), 'Material spinner'),
        (RegExp(r'\bIcons\.'), 'Material icon'),
      ]) {
        if (pattern.hasMatch(src)) problems.add('${f.path}: $why');
      }
    }
    expect(problems, isEmpty);
  });
}
