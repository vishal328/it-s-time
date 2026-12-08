// The Dart engine must draw exactly what the TS engine (server and admin) draws, which was checked
// pixel by pixel against the prototype's avatarSVG(). Fixture: vibra-server api/scripts/avatar-fixture.ts.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:vibra_app/features/avatar/vibra_avatar.dart';

String norm(String svg) =>
    svg.replaceAll(RegExp(r'clipPath id="[^"]+"'), 'clipPath id="CLIP"').replaceAll(RegExp(r'url\(#[^)]+\)'), 'url(#CLIP)');

void main() {
  final cases = (jsonDecode(File('test/fixtures/avatar_svgs.json').readAsStringSync()) as List).cast<Map<String, dynamic>>();

  test('every option and 40 random avatars draw the same SVG as the TS engine', () {
    expect(cases.length, greaterThan(80));
    for (final c in cases) {
      final config = AvatarConfig.fromJson((c['config'] as Map).cast<String, dynamic>());
      expect(norm(VibraAvatarKit.svg(config)), norm(c['svg'] as String), reason: jsonEncode(c['config']));
    }
  });

  test('randomFrom picks only allowed values, and "no extra" about a third of the time', () {
    final allowed = {
      'body': ['tall'],
      'color': ['#B9A3F5'],
      'eyes': ['wink', 'dots'],
      'mouth': ['o'],
      'top': ['none'],
      'extra': ['none', 'bow'],
      'bg': ['#2B2540'],
    };
    final r = Random(1);
    var noExtra = 0;
    for (var i = 0; i < 300; i++) {
      final a = AvatarConfig.randomFrom(allowed, r);
      for (final e in a.toJson().entries) {
        expect(allowed[e.key], contains(e.value));
      }
      if (a.extra == 'none') noExtra++;
    }
    // 35% forced none plus half of the rest picking it: about 67%.
    expect(noExtra / 300, inInclusiveRange(.55, .8));
  });

  test('VibraAvatar.json reads the API shape', () {
    final a = VibraAvatar.json(const {
      'body': 'wide',
      'color': '#F87171',
      'eyes': 'big',
      'mouth': 'fangs',
      'top': 'horns',
      'extra': 'glasses',
      'bg': '#DBEAFE',
    });
    expect(a.config.key, 'wide|#F87171|big|fangs|horns|glasses|#DBEAFE');
  });
}
