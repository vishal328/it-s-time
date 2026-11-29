import json,os
import avatar as A
O='/mnt/project-files/assets/avatar/'
os.makedirs(O+'parts',exist_ok=True)
json.dump(A.manifest(),open(O+'avatar-manifest.json','w'),indent=1)
# standalone layered part files, shown on the reference blob body (t=26) so designers can open them
ref=26; sh=A.shade('#B9A3F5')
def wrap(inner): return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100" width="200" height="200">{inner}</svg>'
for k,(tt,p) in A.BODIES.items():
    os.makedirs(O+'parts/body',exist_ok=True)
    open(O+f'parts/body/{k}.svg','w').write(wrap(f'<path d="{p}" fill="#B9A3F5"/>'))
for L,P in A.PARTS.items():
    os.makedirs(O+f'parts/{L}',exist_ok=True)
    for k in P:
        if k=='none': continue
        open(O+f'parts/{L}/{k}.svg','w').write(wrap(A.frag(L,k,ref,sh)))
# ---- Dart
def dq(s): return "'"+s.replace("\\","\\\\").replace("'","\\'").replace('$','\\$')+"'"
parts='\n'.join(f"    {dq(L)}: {{\n"+'\n'.join(f"      {dq(k)}: ({dq(a)}, {dq(s)})," for k,(a,s) in P.items())+"\n    }," for L,P in A.PARTS.items())
bodies='\n'.join(f"    {dq(k)}: ({v[0]}, {dq(v[1])})," for k,v in A.BODIES.items())
dart=f'''// Vibra avatar engine for Flutter. Generated from avatar-manifest.json; mirrors the prototype's avatarSVG().
// Renders with flutter_svg (SvgPicture.string). Builds each SVG string once and caches it, so lists stay cheap.
import 'dart:collection';
import 'dart:math';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AvatarConfig {{
  final String body, color, eyes, mouth, top, extra, bg;
  const AvatarConfig({{required this.body, required this.color, required this.eyes, required this.mouth, required this.top, required this.extra, required this.bg}});

  factory AvatarConfig.fromJson(Map<String, dynamic> j) => AvatarConfig(
      body: j['body'] ?? 'blob', color: j['color'] ?? VibraAvatarKit.bodyColors.first, eyes: j['eyes'] ?? 'dots',
      mouth: j['mouth'] ?? 'smile', top: j['top'] ?? 'none', extra: j['extra'] ?? 'none', bg: j['bg'] ?? VibraAvatarKit.bgColors.first);
  Map<String, String> toJson() => {{'body': body, 'color': color, 'eyes': eyes, 'mouth': mouth, 'top': top, 'extra': extra, 'bg': bg}};
  AvatarConfig copyWith(String key, String value) => AvatarConfig.fromJson({{...toJson(), key: value}});

  /// Same rules as the prototype: every option uniform, then a 35% chance of no extra.
  factory AvatarConfig.random([Random? rng]) {{
    final r = rng ?? Random();
    T pick<T>(List<T> l) => l[r.nextInt(l.length)];
    final o = VibraAvatarKit.options;
    return AvatarConfig(body: pick(o['body']!), color: pick(o['color']!), eyes: pick(o['eyes']!), mouth: pick(o['mouth']!),
        top: pick(o['top']!), extra: r.nextDouble() < .35 ? 'none' : pick(o['extra']!), bg: pick(o['bg']!));
  }}

  String get key => '$body|$color|$eyes|$mouth|$top|$extra|$bg';
}}

abstract final class VibraAvatarKit {{
  static const ink = '{A.D}';
  static const bodyColors = {json.dumps(A.BODY_COLORS).replace('"',"'")};
  static const bgColors = {json.dumps(A.BG_COLORS).replace('"',"'")};
  static const bodies = <String, (int, String)>{{
{bodies}
  }};
  static const parts = <String, Map<String, (String, String)>>{{
{parts}
  }};
  static const _behind = {{'horns', 'ears'}};
  static const _highlight = {dq(A.HIGHLIGHT[1])};
  static final options = <String, List<String>>{{
    'body': bodies.keys.toList(), 'color': bodyColors, 'eyes': parts['eyes']!.keys.toList(), 'mouth': parts['mouth']!.keys.toList(),
    'top': parts['top']!.keys.toList(), 'extra': parts['extra']!.keys.toList(), 'bg': bgColors,
  }};

  static String _shade(String hex, [double f = .78]) {{
    final n = int.parse(hex.substring(1), radix: 16);
    int c(int x) => (x * f).round().clamp(0, 255);
    return 'rgb(${{c(n >> 16)}},${{c((n >> 8) & 255)}},${{c(n & 255)}})';
  }}

  static String _frag((String, String)? p, int t, String shade) {{
    if (p == null || p.$2.isEmpty) return '';
    final y = switch (p.$1) {{ 'ey' => t + 24, 'my' => t + 38, _ => t }};
    return '<g transform="translate(0 $y)">${{p.$2.replaceAll('{{shade}}', shade)}}</g>';
  }}

  static final _cache = LinkedHashMap<String, String>();

  /// Full avatar as an SVG string (100x100, clipped to a circle).
  static String svg(AvatarConfig a) {{
    final hit = _cache.remove(a.key);
    if (hit != null) return _cache[a.key] = hit;
    final (t, path) = bodies[a.body] ?? bodies['blob']!;
    final sh = _shade(a.color);
    final top = _frag(parts['top']![a.top], t, sh);
    final out = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"><defs><clipPath id="c"><circle cx="50" cy="50" r="50"/></clipPath></defs>'
        '<g clip-path="url(#c)"><rect width="100" height="100" fill="${{a.bg}}"/>${{_behind.contains(a.top) ? top : ''}}'
        '<path d="$path" fill="${{a.color}}"/>${{_frag(('t', _highlight), t, sh)}}${{_frag(parts['eyes']![a.eyes], t, sh)}}'
        '${{_frag(parts['mouth']![a.mouth], t, sh)}}${{_frag(parts['extra']![a.extra], t, sh)}}${{_behind.contains(a.top) ? '' : top}}</g></svg>';
    _cache[a.key] = out;
    if (_cache.length > 200) _cache.remove(_cache.keys.first);
    return out;
  }}
}}

/// Circular avatar with optional online dot (green #22C55E, white ring), as in the prototype.
class VibraAvatar extends StatelessWidget {{
  const VibraAvatar(this.config, {{super.key, this.size = 56, this.online = false}});
  final AvatarConfig config;
  final double size;
  final bool online;

  @override
  Widget build(BuildContext context) {{
    final pic = SvgPicture.string(VibraAvatarKit.svg(config), width: size, height: size);
    if (!online) return RepaintBoundary(child: pic);
    final d = (size * .26).clamp(10.0, 18.0);
    return RepaintBoundary(
      child: SizedBox(width: size, height: size, child: Stack(children: [
        pic,
        Positioned(right: 0, bottom: 0, child: Container(width: d, height: d,
            decoration: BoxDecoration(color: const Color(0xFF22C55E), shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFFFFFFF), width: d * .18)))),
      ])),
    );
  }}
}}
'''
open(O+'vibra_avatar.dart','w').write(dart)
# ---- TypeScript (admin + API, e.g. server-side PNG for notifications/OG)
def js(s): return json.dumps(s)
ts=f'''// Vibra avatar engine for the admin (React) and API (Node). Generated from avatar-manifest.json; mirrors the prototype.
export type AvatarConfig = {{ body: string; color: string; eyes: string; mouth: string; top: string; extra: string; bg: string }};
type Part = [anchor: 't' | 'ey' | 'my', svg: string];

export const BODY_COLORS = {js(A.BODY_COLORS)};
export const BG_COLORS = {js(A.BG_COLORS)};
export const BODIES: Record<string, [number, string]> = {js({k:v for k,v in A.BODIES.items()})};
export const PARTS: Record<string, Record<string, Part>> = {js({L:{k:[a,s] for k,(a,s) in P.items()} for L,P in A.PARTS.items()})};
const BEHIND = new Set(['horns', 'ears']);
const HIGHLIGHT: Part = {js(list(A.HIGHLIGHT))} as Part;

export const AVATAR_OPTIONS = {{
  body: Object.keys(BODIES), color: BODY_COLORS, eyes: Object.keys(PARTS.eyes), mouth: Object.keys(PARTS.mouth),
  top: Object.keys(PARTS.top), extra: Object.keys(PARTS.extra), bg: BG_COLORS,
}} as const;

const shade = (hex: string, f = 0.78) => {{
  const n = parseInt(hex.slice(1), 16), c = (x: number) => Math.max(0, Math.min(255, Math.round(x * f)));
  return `rgb(${{c(n >> 16)}},${{c((n >> 8) & 255)}},${{c(n & 255)}})`;
}};
const frag = (p: Part | undefined, t: number, sh: string) =>
  !p || !p[1] ? '' : `<g transform="translate(0 ${{p[0] === 'ey' ? t + 24 : p[0] === 'my' ? t + 38 : t}})">${{p[1].split('{{shade}}').join(sh)}}</g>`;

let uid = 0;
/** Full avatar SVG string, 100x100 viewBox, clipped to a circle. Pass size for width/height attributes. */
export function avatarSvg(a: AvatarConfig, size?: number): string {{
  const [t, path] = BODIES[a.body] ?? BODIES.blob, sh = shade(a.color), id = `vav${{++uid}}`;
  const top = frag(PARTS.top[a.top], t, sh), wh = size ? ` width="${{size}}" height="${{size}}"` : '';
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"${{wh}}><defs><clipPath id="${{id}}"><circle cx="50" cy="50" r="50"/></clipPath></defs>` +
    `<g clip-path="url(#${{id}})"><rect width="100" height="100" fill="${{a.bg}}"/>${{BEHIND.has(a.top) ? top : ''}}<path d="${{path}}" fill="${{a.color}}"/>` +
    `${{frag(HIGHLIGHT, t, sh)}}${{frag(PARTS.eyes[a.eyes], t, sh)}}${{frag(PARTS.mouth[a.mouth], t, sh)}}${{frag(PARTS.extra[a.extra], t, sh)}}${{BEHIND.has(a.top) ? '' : top}}</g></svg>`;
}}

/** Same rules as the prototype: uniform picks, then 35% chance of no extra. */
export function randomAvatar(rng: () => number = Math.random): AvatarConfig {{
  const pick = <T,>(l: readonly T[]) => l[Math.floor(rng() * l.length)];
  const o = AVATAR_OPTIONS;
  return {{ body: pick(o.body), color: pick(o.color), eyes: pick(o.eyes), mouth: pick(o.mouth), top: pick(o.top),
    extra: rng() < 0.35 ? 'none' : pick(o.extra), bg: pick(o.bg) }};
}}
'''
open(O+'avatar.ts','w').write(ts)
# sample grid preview: every option shown once on the blob
import random
random.seed(7)
