// Vibra avatar engine for Flutter. Generated from avatar-manifest.json; mirrors the prototype's avatarSVG().
// Renders with flutter_svg (SvgPicture.string). Builds each SVG string once and caches it, so lists stay cheap.
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AvatarConfig {
  final String body, color, eyes, mouth, top, extra, bg;
  const AvatarConfig({
    required this.body,
    required this.color,
    required this.eyes,
    required this.mouth,
    required this.top,
    required this.extra,
    required this.bg,
  });

  factory AvatarConfig.fromJson(Map<String, dynamic> j) => AvatarConfig(
    body: j['body'] ?? 'blob',
    color: j['color'] ?? VibraAvatarKit.bodyColors.first,
    eyes: j['eyes'] ?? 'dots',
    mouth: j['mouth'] ?? 'smile',
    top: j['top'] ?? 'none',
    extra: j['extra'] ?? 'none',
    bg: j['bg'] ?? VibraAvatarKit.bgColors.first,
  );
  Map<String, String> toJson() => {'body': body, 'color': color, 'eyes': eyes, 'mouth': mouth, 'top': top, 'extra': extra, 'bg': bg};
  AvatarConfig copyWith(String key, String value) => AvatarConfig.fromJson({...toJson(), key: value});

  /// Same rules as the prototype: every option uniform, then a 35% chance of no extra.
  factory AvatarConfig.random([Random? rng]) {
    final r = rng ?? Random();
    T pick<T>(List<T> l) => l[r.nextInt(l.length)];
    final o = VibraAvatarKit.options;
    return AvatarConfig(
      body: pick(o['body']!),
      color: pick(o['color']!),
      eyes: pick(o['eyes']!),
      mouth: pick(o['mouth']!),
      top: pick(o['top']!),
      extra: r.nextDouble() < .35 ? 'none' : pick(o['extra']!),
      bg: pick(o['bg']!),
    );
  }

  /// The prototype's randAvatar(seeded(seed)): the same avatar for the same seed as the HTML design
  /// (Welcome's floating avatars use seeds 40–45). Option lists in the prototype's AV_OPTS order.
  factory AvatarConfig.prototypeSeeded(int seed) {
    var s = seed * 9301 + 49297;
    double rng() => (s = (s * 9301 + 49297) % 233280) / 233280;
    const order = <String, List<String>>{
      'body': ['blob', 'round', 'tall', 'wide'],
      'color': VibraAvatarKit.bodyColors,
      'eyes': ['sleepy', 'dots', 'three', 'big', 'happy', 'wink'],
      'mouth': ['smile', 'open', 'fangs', 'o', 'flat', 'tongue'],
      'top': ['none', 'horns', 'halo', 'antenna', 'ears', 'sprout'],
      'extra': ['none', 'glasses', 'blush', 'freckles', 'bow'],
      'bg': VibraAvatarKit.bgColors,
    };
    final o = {for (final e in order.entries) e.key: e.value[(rng() * e.value.length).floor()]};
    if (rng() < .35) o['extra'] = 'none';
    return AvatarConfig.fromJson(o);
  }

  /// A random avatar from [options] (part → allowed values, e.g. the shown, free parts of the
  /// catalog), with the prototype's rule: uniform picks, then a 35% chance of no extra.
  factory AvatarConfig.randomFrom(Map<String, List<String>> options, [Random? rng]) {
    final r = rng ?? Random();
    String pick(String part) {
      final l = options[part];
      final all = l == null || l.isEmpty ? VibraAvatarKit.options[part]! : l;
      return all[r.nextInt(all.length)];
    }

    final extra = pick('extra');
    return AvatarConfig(
      body: pick('body'),
      color: pick('color'),
      eyes: pick('eyes'),
      mouth: pick('mouth'),
      top: pick('top'),
      extra: r.nextDouble() < .35 && (options['extra'] ?? const ['none']).contains('none') ? 'none' : extra,
      bg: pick('bg'),
    );
  }

  String get key => '$body|$color|$eyes|$mouth|$top|$extra|$bg';
}

abstract final class VibraAvatarKit {
  static const ink = '#2B2540';
  static const bodyColors = [
    '#B9A3F5',
    '#F9A8D4',
    '#FDBA74',
    '#86EFAC',
    '#93C5FD',
    '#FDE68A',
    '#C4B5FD',
    '#F87171',
    '#5EEAD4',
    '#E879F9',
    '#A0703F',
    '#9CA3AF',
  ];
  static const bgColors = [
    '#EDE7FF',
    '#FFE4F1',
    '#FFEBD6',
    '#DCFCE7',
    '#DBEAFE',
    '#FEF9C3',
    '#2B2540',
    '#F3F4F6',
    '#CCFBF1',
    '#FBCFE8',
    '#C7D2FE',
    '#FECACA',
  ];
  static const bodies = <String, (int, String)>{
    'blob': (26, 'M16 104 C16 52 30 26 50 26 C70 26 84 52 84 104Z'),
    'round': (32, 'M18 104 C10 66 20 32 50 32 C80 32 90 66 82 104Z'),
    'tall': (22, 'M27 104 L27 44 Q27 22 50 22 Q73 22 73 44 L73 104Z'),
    'wide': (38, 'M6 104 C6 62 24 38 50 38 C76 38 94 62 94 104Z'),
  };
  static const parts = <String, Map<String, (String, String)>>{
    'eyes': {
      'dots': ('ey', '<circle cx="38" cy="0" r="3.6" fill="#2B2540"/><circle cx="62" cy="0" r="3.6" fill="#2B2540"/>'),
      'sleepy': ('ey', '<path d="M32 0 Q38 5 44 0 M56 0 Q62 5 68 0" stroke="#2B2540" stroke-width="2.6" fill="none"/>'),
      'three': (
        'ey',
        '<circle cx="36" cy="0" r="4.4" fill="#fff"/><circle cx="50" cy="-2" r="4.4" fill="#fff"/><circle cx="64" cy="0" r="4.4" fill="#fff"/><circle cx="36" cy="0" r="2.4" fill="#2B2540"/><circle cx="50" cy="-2" r="2.4" fill="#2B2540"/><circle cx="64" cy="0" r="2.4" fill="#2B2540"/>',
      ),
      'big': (
        'ey',
        '<circle cx="38" cy="0" r="7.5" fill="#fff"/><circle cx="62" cy="0" r="7.5" fill="#fff"/><circle cx="39.5" cy="1" r="3.8" fill="#2B2540"/><circle cx="63.5" cy="1" r="3.8" fill="#2B2540"/><circle cx="41" cy="-1" r="1.2" fill="#fff"/><circle cx="65" cy="-1" r="1.2" fill="#fff"/>',
      ),
      'happy': ('ey', '<path d="M32 2 Q38 -5 44 2 M56 2 Q62 -5 68 2" stroke="#2B2540" stroke-width="2.6" fill="none"/>'),
      'wink': (
        'ey',
        '<circle cx="38" cy="0" r="3.6" fill="#2B2540"/><path d="M56 1 Q62 -5 68 1" stroke="#2B2540" stroke-width="2.6" fill="none"/>',
      ),
    },
    'mouth': {
      'smile': ('my', '<path d="M42 0 Q50 7 58 0" stroke="#2B2540" stroke-width="2.6" fill="none"/>'),
      'open': ('my', '<ellipse cx="50" cy="2" rx="6" ry="5" fill="#2B2540"/><ellipse cx="50" cy="5" rx="3.6" ry="2" fill="#F472B6"/>'),
      'fangs': ('my', '<path d="M40 0 Q50 11 60 0Z" fill="#2B2540"/><path d="M43 0.5 L45 4 L47 1Z M53 1 L55 4 L57 0.5Z" fill="#fff"/>'),
      'o': ('my', '<circle cx="50" cy="2" r="3.6" fill="#2B2540"/>'),
      'flat': ('my', '<path d="M44 1 H56" stroke="#2B2540" stroke-width="2.6"/>'),
      'tongue': (
        'my',
        '<path d="M42 0 Q50 7 58 0" stroke="#2B2540" stroke-width="2.6" fill="none"/><path d="M47 3.5 Q47 9 50.5 9 Q54 9 54 3.5" fill="#F472B6"/>',
      ),
    },
    'top': {
      'none': ('t', ''),
      'horns': ('t', '<path d="M31 10 L23 -12 L42 3Z M69 10 L77 -12 L58 3Z" fill="{shade}"/>'),
      'ears': ('t', '<circle cx="29" cy="8" r="9" fill="{shade}"/><circle cx="71" cy="8" r="9" fill="{shade}"/>'),
      'halo': ('t', '<ellipse cx="50" cy="-7" rx="15" ry="4" fill="none" stroke="#FCD34D" stroke-width="3.2"/>'),
      'antenna': (
        't',
        '<path d="M50 1 Q47 -8 52 -13" stroke="{shade}" stroke-width="2.6" fill="none"/><circle cx="52" cy="-15" r="4.2" fill="#F472B6"/>',
      ),
      'sprout': (
        't',
        '<path d="M50 1 V-9" stroke="#22A355" stroke-width="2.6"/><ellipse cx="44" cy="-11" rx="6" ry="3.4" fill="#4ADE80" transform="rotate(-25 44 -11)"/><ellipse cx="56" cy="-11" rx="6" ry="3.4" fill="#4ADE80" transform="rotate(25 56 -11)"/>',
      ),
    },
    'extra': {
      'none': ('t', ''),
      'glasses': (
        'ey',
        '<circle cx="38" cy="0" r="8.5" fill="rgba(255,255,255,.25)" stroke="#2B2540" stroke-width="2.2"/><circle cx="62" cy="0" r="8.5" fill="rgba(255,255,255,.25)" stroke="#2B2540" stroke-width="2.2"/><path d="M46.5 0 H53.5" stroke="#2B2540" stroke-width="2.2"/>',
      ),
      'blush': (
        'my',
        '<ellipse cx="31" cy="-2" rx="5" ry="3" fill="#FB7185" opacity=".55"/><ellipse cx="69" cy="-2" rx="5" ry="3" fill="#FB7185" opacity=".55"/>',
      ),
      'freckles': (
        'my',
        '<g fill="{shade}"><circle cx="30" cy="-3" r="1.2"/><circle cx="34" cy="-1" r="1.2"/><circle cx="31" cy="1" r="1.2"/><circle cx="70" cy="-3" r="1.2"/><circle cx="66" cy="-1" r="1.2"/><circle cx="69" cy="1" r="1.2"/></g>',
      ),
      'bow': ('t', '<path d="M60 4 L52 -3 L52 11Z M60 4 L68 -3 L68 11Z" fill="#F472B6"/><circle cx="60" cy="4" r="3" fill="#EC4899"/>'),
    },
  };
  static const _behind = {'horns', 'ears'};
  static const _highlight = '<ellipse cx="38" cy="10" rx="9" ry="5" fill="#fff" opacity=".22"/>';
  static final options = <String, List<String>>{
    'body': bodies.keys.toList(),
    'color': bodyColors,
    'eyes': parts['eyes']!.keys.toList(),
    'mouth': parts['mouth']!.keys.toList(),
    'top': parts['top']!.keys.toList(),
    'extra': parts['extra']!.keys.toList(),
    'bg': bgColors,
  };

  static String _shade(String hex, [double f = .78]) {
    final n = int.parse(hex.substring(1), radix: 16);
    int c(int x) => (x * f).round().clamp(0, 255);
    return 'rgb(${c(n >> 16)},${c((n >> 8) & 255)},${c(n & 255)})';
  }

  static String _frag((String, String)? p, int t, String shade) {
    if (p == null || p.$2.isEmpty) return '';
    final y = switch (p.$1) {
      'ey' => t + 24,
      'my' => t + 38,
      _ => t,
    };
    return '<g transform="translate(0 $y)">${p.$2.replaceAll('{shade}', shade)}</g>';
  }

  static final _cache = <String, String>{};

  /// Full avatar as an SVG string (100x100, clipped to a circle).
  static String svg(AvatarConfig a) {
    final hit = _cache.remove(a.key);
    if (hit != null) return _cache[a.key] = hit;
    final (t, path) = bodies[a.body] ?? bodies['blob']!;
    final sh = _shade(a.color);
    final top = _frag(parts['top']![a.top], t, sh);
    final out =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><defs><clipPath id="c"><circle cx="50" cy="50" r="50"/></clipPath></defs>'
        '<g clip-path="url(#c)"><rect width="100" height="100" fill="${a.bg}"/>${_behind.contains(a.top) ? top : ''}'
        '<path d="$path" fill="${a.color}"/>${_frag(('t', _highlight), t, sh)}${_frag(parts['eyes']![a.eyes], t, sh)}'
        '${_frag(parts['mouth']![a.mouth], t, sh)}${_frag(parts['extra']![a.extra], t, sh)}${_behind.contains(a.top) ? '' : top}</g></svg>';
    _cache[a.key] = out;
    if (_cache.length > 200) _cache.remove(_cache.keys.first);
    return out;
  }
}

/// Circular avatar with optional online dot (green #22C55E, white ring), as in the prototype.
class VibraAvatar extends StatelessWidget {
  const VibraAvatar(this.config, {super.key, this.size = 56, this.online = false});

  /// From the API's avatar JSON (the 7 option names).
  VibraAvatar.json(Map<String, dynamic> json, {super.key, this.size = 56, this.online = false}) : config = AvatarConfig.fromJson(json);
  final AvatarConfig config;
  final double size;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final pic = SvgPicture.string(VibraAvatarKit.svg(config), width: size, height: size);
    if (!online) return RepaintBoundary(child: pic);
    final d = (size * .26).clamp(10.0, 18.0);
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          children: [
            pic,
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: d,
                height: d,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E),
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFFFFFF), width: d * .18),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
