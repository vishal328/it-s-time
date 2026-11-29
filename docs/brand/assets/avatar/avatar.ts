// Vibra avatar engine for the admin (React) and API (Node). Generated from avatar-manifest.json; mirrors the prototype.
export type AvatarConfig = { body: string; color: string; eyes: string; mouth: string; top: string; extra: string; bg: string };
type Part = [anchor: 't' | 'ey' | 'my', svg: string];

export const BODY_COLORS = ["#B9A3F5", "#F9A8D4", "#FDBA74", "#86EFAC", "#93C5FD", "#FDE68A", "#C4B5FD", "#F87171", "#5EEAD4", "#E879F9", "#A0703F", "#9CA3AF"];
export const BG_COLORS = ["#EDE7FF", "#FFE4F1", "#FFEBD6", "#DCFCE7", "#DBEAFE", "#FEF9C3", "#2B2540", "#F3F4F6", "#CCFBF1", "#FBCFE8", "#C7D2FE", "#FECACA"];
export const BODIES: Record<string, [number, string]> = {"blob": [26, "M16 104 C16 52 30 26 50 26 C70 26 84 52 84 104Z"], "round": [32, "M18 104 C10 66 20 32 50 32 C80 32 90 66 82 104Z"], "tall": [22, "M27 104 L27 44 Q27 22 50 22 Q73 22 73 44 L73 104Z"], "wide": [38, "M6 104 C6 62 24 38 50 38 C76 38 94 62 94 104Z"]};
export const PARTS: Record<string, Record<string, Part>> = {"eyes": {"dots": ["ey", "<circle cx=\"38\" cy=\"0\" r=\"3.6\" fill=\"#2B2540\"/><circle cx=\"62\" cy=\"0\" r=\"3.6\" fill=\"#2B2540\"/>"], "sleepy": ["ey", "<path d=\"M32 0 Q38 5 44 0 M56 0 Q62 5 68 0\" stroke=\"#2B2540\" stroke-width=\"2.6\" fill=\"none\"/>"], "three": ["ey", "<circle cx=\"36\" cy=\"0\" r=\"4.4\" fill=\"#fff\"/><circle cx=\"50\" cy=\"-2\" r=\"4.4\" fill=\"#fff\"/><circle cx=\"64\" cy=\"0\" r=\"4.4\" fill=\"#fff\"/><circle cx=\"36\" cy=\"0\" r=\"2.4\" fill=\"#2B2540\"/><circle cx=\"50\" cy=\"-2\" r=\"2.4\" fill=\"#2B2540\"/><circle cx=\"64\" cy=\"0\" r=\"2.4\" fill=\"#2B2540\"/>"], "big": ["ey", "<circle cx=\"38\" cy=\"0\" r=\"7.5\" fill=\"#fff\"/><circle cx=\"62\" cy=\"0\" r=\"7.5\" fill=\"#fff\"/><circle cx=\"39.5\" cy=\"1\" r=\"3.8\" fill=\"#2B2540\"/><circle cx=\"63.5\" cy=\"1\" r=\"3.8\" fill=\"#2B2540\"/><circle cx=\"41\" cy=\"-1\" r=\"1.2\" fill=\"#fff\"/><circle cx=\"65\" cy=\"-1\" r=\"1.2\" fill=\"#fff\"/>"], "happy": ["ey", "<path d=\"M32 2 Q38 -5 44 2 M56 2 Q62 -5 68 2\" stroke=\"#2B2540\" stroke-width=\"2.6\" fill=\"none\"/>"], "wink": ["ey", "<circle cx=\"38\" cy=\"0\" r=\"3.6\" fill=\"#2B2540\"/><path d=\"M56 1 Q62 -5 68 1\" stroke=\"#2B2540\" stroke-width=\"2.6\" fill=\"none\"/>"]}, "mouth": {"smile": ["my", "<path d=\"M42 0 Q50 7 58 0\" stroke=\"#2B2540\" stroke-width=\"2.6\" fill=\"none\"/>"], "open": ["my", "<ellipse cx=\"50\" cy=\"2\" rx=\"6\" ry=\"5\" fill=\"#2B2540\"/><ellipse cx=\"50\" cy=\"5\" rx=\"3.6\" ry=\"2\" fill=\"#F472B6\"/>"], "fangs": ["my", "<path d=\"M40 0 Q50 11 60 0Z\" fill=\"#2B2540\"/><path d=\"M43 0.5 L45 4 L47 1Z M53 1 L55 4 L57 0.5Z\" fill=\"#fff\"/>"], "o": ["my", "<circle cx=\"50\" cy=\"2\" r=\"3.6\" fill=\"#2B2540\"/>"], "flat": ["my", "<path d=\"M44 1 H56\" stroke=\"#2B2540\" stroke-width=\"2.6\"/>"], "tongue": ["my", "<path d=\"M42 0 Q50 7 58 0\" stroke=\"#2B2540\" stroke-width=\"2.6\" fill=\"none\"/><path d=\"M47 3.5 Q47 9 50.5 9 Q54 9 54 3.5\" fill=\"#F472B6\"/>"]}, "top": {"none": ["t", ""], "horns": ["t", "<path d=\"M31 10 L23 -12 L42 3Z M69 10 L77 -12 L58 3Z\" fill=\"{shade}\"/>"], "ears": ["t", "<circle cx=\"29\" cy=\"8\" r=\"9\" fill=\"{shade}\"/><circle cx=\"71\" cy=\"8\" r=\"9\" fill=\"{shade}\"/>"], "halo": ["t", "<ellipse cx=\"50\" cy=\"-7\" rx=\"15\" ry=\"4\" fill=\"none\" stroke=\"#FCD34D\" stroke-width=\"3.2\"/>"], "antenna": ["t", "<path d=\"M50 1 Q47 -8 52 -13\" stroke=\"{shade}\" stroke-width=\"2.6\" fill=\"none\"/><circle cx=\"52\" cy=\"-15\" r=\"4.2\" fill=\"#F472B6\"/>"], "sprout": ["t", "<path d=\"M50 1 V-9\" stroke=\"#22A355\" stroke-width=\"2.6\"/><ellipse cx=\"44\" cy=\"-11\" rx=\"6\" ry=\"3.4\" fill=\"#4ADE80\" transform=\"rotate(-25 44 -11)\"/><ellipse cx=\"56\" cy=\"-11\" rx=\"6\" ry=\"3.4\" fill=\"#4ADE80\" transform=\"rotate(25 56 -11)\"/>"]}, "extra": {"none": ["t", ""], "glasses": ["ey", "<circle cx=\"38\" cy=\"0\" r=\"8.5\" fill=\"rgba(255,255,255,.25)\" stroke=\"#2B2540\" stroke-width=\"2.2\"/><circle cx=\"62\" cy=\"0\" r=\"8.5\" fill=\"rgba(255,255,255,.25)\" stroke=\"#2B2540\" stroke-width=\"2.2\"/><path d=\"M46.5 0 H53.5\" stroke=\"#2B2540\" stroke-width=\"2.2\"/>"], "blush": ["my", "<ellipse cx=\"31\" cy=\"-2\" rx=\"5\" ry=\"3\" fill=\"#FB7185\" opacity=\".55\"/><ellipse cx=\"69\" cy=\"-2\" rx=\"5\" ry=\"3\" fill=\"#FB7185\" opacity=\".55\"/>"], "freckles": ["my", "<g fill=\"{shade}\"><circle cx=\"30\" cy=\"-3\" r=\"1.2\"/><circle cx=\"34\" cy=\"-1\" r=\"1.2\"/><circle cx=\"31\" cy=\"1\" r=\"1.2\"/><circle cx=\"70\" cy=\"-3\" r=\"1.2\"/><circle cx=\"66\" cy=\"-1\" r=\"1.2\"/><circle cx=\"69\" cy=\"1\" r=\"1.2\"/></g>"], "bow": ["t", "<path d=\"M60 4 L52 -3 L52 11Z M60 4 L68 -3 L68 11Z\" fill=\"#F472B6\"/><circle cx=\"60\" cy=\"4\" r=\"3\" fill=\"#EC4899\"/>"]}};
const BEHIND = new Set(['horns', 'ears']);
const HIGHLIGHT: Part = ["t", "<ellipse cx=\"38\" cy=\"10\" rx=\"9\" ry=\"5\" fill=\"#fff\" opacity=\".22\"/>"] as Part;

export const AVATAR_OPTIONS = {
  body: Object.keys(BODIES), color: BODY_COLORS, eyes: Object.keys(PARTS.eyes), mouth: Object.keys(PARTS.mouth),
  top: Object.keys(PARTS.top), extra: Object.keys(PARTS.extra), bg: BG_COLORS,
} as const;

const shade = (hex: string, f = 0.78) => {
  const n = parseInt(hex.slice(1), 16), c = (x: number) => Math.max(0, Math.min(255, Math.round(x * f)));
  return `rgb(${c(n >> 16)},${c((n >> 8) & 255)},${c(n & 255)})`;
};
const frag = (p: Part | undefined, t: number, sh: string) =>
  !p || !p[1] ? '' : `<g transform="translate(0 ${p[0] === 'ey' ? t + 24 : p[0] === 'my' ? t + 38 : t})">${p[1].split('{shade}').join(sh)}</g>`;

let uid = 0;
/** Full avatar SVG string, 100x100 viewBox, clipped to a circle. Pass size for width/height attributes. */
export function avatarSvg(a: AvatarConfig, size?: number): string {
  const [t, path] = BODIES[a.body] ?? BODIES.blob, sh = shade(a.color), id = `vav${++uid}`;
  const top = frag(PARTS.top[a.top], t, sh), wh = size ? ` width="${size}" height="${size}"` : '';
  return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"${wh}><defs><clipPath id="${id}"><circle cx="50" cy="50" r="50"/></clipPath></defs>` +
    `<g clip-path="url(#${id})"><rect width="100" height="100" fill="${a.bg}"/>${BEHIND.has(a.top) ? top : ''}<path d="${path}" fill="${a.color}"/>` +
    `${frag(HIGHLIGHT, t, sh)}${frag(PARTS.eyes[a.eyes], t, sh)}${frag(PARTS.mouth[a.mouth], t, sh)}${frag(PARTS.extra[a.extra], t, sh)}${BEHIND.has(a.top) ? '' : top}</g></svg>`;
}

/** Same rules as the prototype: uniform picks, then 35% chance of no extra. */
export function randomAvatar(rng: () => number = Math.random): AvatarConfig {
  const pick = <T,>(l: readonly T[]) => l[Math.floor(rng() * l.length)];
  const o = AVATAR_OPTIONS;
  return { body: pick(o.body), color: pick(o.color), eyes: pick(o.eyes), mouth: pick(o.mouth), top: pick(o.top),
    extra: rng() < 0.35 ? 'none' : pick(o.extra), bg: pick(o.bg) };
}
