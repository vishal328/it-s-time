import base64,random,json
import avatar as A, gifts as Gf, others as Ot
O='/mnt/project-files/assets/'
def img(svg,h,alt,cls=''):
    return f'<img class="{cls}" src="data:image/svg+xml;base64,{base64.b64encode(svg.encode()).decode()}" height="{h}" alt="{alt}">'
def f(p): return open(O+p).read()
# avatar option rows: each option shown on a base avatar
base=dict(body='blob',color='#B9A3F5',eyes='dots',mouth='smile',top='none',extra='none',bg='#EDE7FF')
rows=''
for L,label in [('body','Body'),('eyes','Eyes'),('mouth','Mouth'),('top','Head'),('extra','Extras')]:
    opts=A.OPTS[L]
    cells=''.join(f'<figure>{img(A.compose({**base,L:o}),64,o)}<figcaption>{o}</figcaption></figure>' for o in opts)
    rows+=f'<div class="optrow"><h3>{label} <span>{len(opts)}</span></h3><div class="cells">{cells}</div></div>'
sw=lambda cs:''.join(f'<i style="background:{c}" title="{c}"></i>' for c in cs)
rows+=f'<div class="optrow"><h3>Color <span>12</span></h3><div class="sw">{sw(A.BODY_COLORS)}</div></div><div class="optrow"><h3>Background <span>12</span></h3><div class="sw">{sw(A.BG_COLORS)}</div></div>'
random.seed(11)
crowd=''.join(img(A.compose({k:random.choice(v) for k,v in A.OPTS.items()}),56,'random avatar') for _ in range(18))
total=4*12*6*6*6*5*12
giftc=''.join(f'<figure class="gift">{img(Gf.svg(k),56,nm)}<b>{nm}</b><span>{img(Gf.svg("diamond"),12,"diamonds","dm")} {pr:,}</span></figure>' for k,nm,pr in Gf.GIFTS)
emp=''.join(f'<figure class="empty{" dark" if dk else ""}">{img(f(f"empty-states/empty-{k}.svg"),110,t)}<b>{t}</b><span>{l}</span></figure>' for k,t,l,av,pr,dk in Ot.EMPTY)
ach=''.join(f'<figure class="ach">{img(Ot.badge(k,True),56,nm)}{img(Ot.badge(k,False),56,nm+" locked")}<figcaption>{nm}</figcaption></figure>' for k,nm in Ot.ACH)
notif=img(f('notification-icon/ic_stat_vibra.svg'),24,'notification icon')
splash=img(f('splash/splash-logo.svg'),64,'splash logo')
loader_svg=lambda on:f'''<svg class="ld{' on' if on else ''}" viewBox="183 235 680 680" role="img" aria-label="Loading"><defs><linearGradient id="lg{int(on)}" gradientUnits="userSpaceOnUse" x1="260" y1="300" x2="800" y2="740"><stop offset="0" stop-color="#895CF6"/><stop offset=".55" stop-color="#B57BF7"/><stop offset="1" stop-color="#F472B6"/></linearGradient></defs><path d="M292 372 L452 676 L612 372" fill="none" stroke="{'#fff' if on else f'url(#lg{int(on)})'}" stroke-width="148" stroke-linecap="round" stroke-linejoin="round"/><circle class="rp" cx="752" cy="640" r="76" fill="none" stroke="{'#fff' if on else '#F472B6'}" stroke-width="10"/><circle class="dt" cx="752" cy="640" r="76" fill="{'#fff' if on else '#F472B6'}"/></svg>'''
html=f'''<title>Vibra Asset Kit</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@500;600;700;800&family=JetBrains+Mono:wght@500&display=swap">
<style>
/* Layout: one long sheet, a card per asset family, each showing every asset at the size it ships */
:root{{--bg:#F8F6FD;--card:#FFFFFF;--fg:#1A1530;--muted:#6E6987;--line:#E9E4F5;--accent:#6D3FE0;--chip:#F1EBFF;--tile:#F8F6FD;
--f:'Plus Jakarta Sans',system-ui,-apple-system,'Segoe UI',sans-serif;--mono:'JetBrains Mono',ui-monospace,Menlo,monospace}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#120F22;--card:#1C1833;--fg:#F3F0FF;--muted:#A9A3C4;--line:#2E2850;--accent:#B9A0FF;--chip:#2A2250;--tile:#241F40;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#120F22;--card:#1C1833;--fg:#F3F0FF;--muted:#A9A3C4;--line:#2E2850;--accent:#B9A0FF;--chip:#2A2250;--tile:#241F40;color-scheme:dark}}
body{{background:var(--bg);color:var(--fg);font-family:var(--f);line-height:1.55}}
.wrap{{max-width:1040px;margin:0 auto;padding-block:40px 64px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));display:flex;flex-direction:column;gap:24px}}
h1{{font-size:clamp(26px,4vw,36px);font-weight:800;letter-spacing:-.02em;margin:0;text-wrap:balance}}
h2{{font-size:20px;font-weight:800;letter-spacing:-.3px;margin:0}}
h3{{font-size:12px;font-weight:800;letter-spacing:.8px;text-transform:uppercase;color:var(--muted);margin:0 0 8px}} h3 span{{color:var(--accent)}}
p{{margin:0;max-width:68ch}} .muted{{color:var(--muted)}}
section{{background:var(--card);border:1px solid var(--line);border-radius:24px;padding:24px;display:flex;flex-direction:column;gap:16px;min-width:0}}
code{{font-family:var(--mono);font-size:12.5px;background:var(--chip);padding:1px 6px;border-radius:6px;overflow-wrap:anywhere}}
figure{{margin:0}} figcaption{{font-size:11px;font-weight:700;color:var(--muted);text-align:center}}
.optrow{{border-top:1px solid var(--line);padding-top:12px}}
.cells{{display:flex;flex-wrap:wrap;gap:12px}} .cells figure{{display:flex;flex-direction:column;align-items:center;gap:2px}}
.sw{{display:flex;flex-wrap:wrap;gap:8px}} .sw i{{width:28px;height:28px;border-radius:50%;box-shadow:inset 0 0 0 1px rgba(0,0,0,.08)}}
.crowd{{display:flex;flex-wrap:wrap;gap:8px}}
.grid{{display:grid;gap:12px}} .g4{{grid-template-columns:repeat(4,minmax(0,1fr))}} .g5{{grid-template-columns:repeat(5,minmax(0,1fr))}}
.gift{{background:var(--tile);border-radius:16px;padding:14px 6px;display:flex;flex-direction:column;align-items:center;gap:4px}}
.gift b{{font-size:14px}} .gift span{{font-size:12px;font-weight:800;color:var(--accent);display:flex;align-items:center;gap:3px}}
.empty{{background:var(--tile);border-radius:16px;padding:14px;display:flex;flex-direction:column;align-items:center;gap:2px;text-align:center}}
.empty.dark{{background:#120F22;color:#fff}} .empty b{{font-size:14px;margin-top:4px}} .empty span{{font-size:12px;color:var(--muted)}} .empty.dark span{{color:#A9A3C4}}
.ach{{background:var(--tile);border-radius:16px;padding:12px;display:flex;flex-wrap:wrap;justify-content:center;gap:6px}} .ach figcaption{{flex-basis:100%}}
.loaders{{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px}}
.lbox{{border-radius:16px;min-height:150px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:12px;background:var(--tile);font-size:12px;font-weight:700;color:var(--muted);position:relative;overflow:hidden;padding:12px;text-align:center}}
.lbox.grad{{background:linear-gradient(135deg,#895CF6 0%,#B57BF7 55%,#F472B6 100%);color:#fff}}
.ld{{width:64px;height:64px;overflow:visible}}
.ld .dt{{transform-box:fill-box;transform-origin:50% 100%;animation:bounce 1.1s ease-out infinite}}
.ld .rp{{transform-box:fill-box;transform-origin:center;opacity:0;animation:ripple 1.1s linear infinite}}
@keyframes bounce{{0%{{transform:translateY(0) scale(1.15,.85)}}10%{{transform:translateY(0) scale(1,1)}}45%{{transform:translateY(-230px) scale(.95,1.05);animation-timing-function:ease-in}}80%{{transform:translateY(0) scale(1,1)}}90%,100%{{transform:translateY(0) scale(1.15,.85)}}}}
@keyframes ripple{{0%{{transform:scale(1);opacity:.5}}35%,100%{{transform:scale(2.45);opacity:0}}}}
.dots{{display:flex;gap:5px}} .dots i{{width:9px;height:9px;border-radius:50%;animation:wave .9s ease-in-out infinite}}
.dots i:nth-child(1){{background:#895CF6}} .dots i:nth-child(2){{background:#B57BF7;animation-delay:.14s}} .dots i:nth-child(3){{background:#F472B6;animation-delay:.28s}}
@keyframes wave{{0%,55%,100%{{transform:translateY(0);opacity:.55}}25%{{transform:translateY(-60%);opacity:1}}}}
.bar{{position:absolute;top:0;left:0;right:0;height:3px;overflow:hidden}} .bar i{{display:block;width:40%;height:100%;background:linear-gradient(90deg,#895CF6,#B57BF7,#F472B6);animation:slide 1.2s ease-in-out infinite}}
@keyframes slide{{0%{{transform:translateX(-100%)}}100%{{transform:translateX(250%)}}}}
@media (prefers-reduced-motion:reduce){{.ld .dt,.ld .rp,.dots i,.bar i{{animation:none}}}}
.sys{{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}}
.phone{{border-radius:16px;padding:14px;background:var(--tile);display:flex;flex-direction:column;gap:8px;font-size:13px}}
.notif{{display:flex;gap:10px;align-items:center;background:#fff;color:#1A1530;border-radius:14px;padding:10px 12px;box-shadow:0 1px 3px rgba(26,21,48,.12)}}
.notif .sm{{width:24px;height:24px;border-radius:50%;background:#895CF6;display:grid;place-items:center}} .notif .sm img{{height:16px}}
.splash{{height:190px;border-radius:16px;background:linear-gradient(160deg,#895CF6 0%,#B57BF7 55%,#F472B6 100%);display:grid;place-items:center}}
table{{border-collapse:collapse;width:100%;font-size:13.5px}} td,th{{text-align:left;padding:8px 10px;border-top:1px solid var(--line);vertical-align:top}} th{{font-size:12px;color:var(--muted);text-transform:uppercase;letter-spacing:.6px}}
.tw{{overflow-x:auto}}
@media (max-width:760px){{.g4,.g5,.loaders,.sys{{grid-template-columns:repeat(2,minmax(0,1fr))}} section{{padding:18px}}}}
</style>
<div class="wrap">
<h1>Vibra asset kit</h1>
<p class="muted">Every asset the app and admin need beyond the logo, drawn as small SVGs in the prototype's colours. The logo used on loaders, the splash and the notification icon is concept 1, the “v.” spark, because no logo is picked yet. Changing it only touches those three places.</p>

<section><h2>Avatar Studio parts</h2>
<p class="muted">The same monster avatar as the prototype's Avatar Studio, split into layers. Each part is drawn once and placed by the body's head height, so any combination lines up. I checked the new engine against the prototype on 40 random avatars, and they render the same. Together the options make {total:,} different avatars.</p>
{rows}
<div class="optrow"><h3>Random picks</h3><div class="crowd">{crowd}</div></div>
<p class="muted">Ships as <code>vibra_avatar.dart</code> (Flutter, renders with flutter_svg and caches each avatar), <code>avatar.ts</code> (admin and API) and <code>avatar-manifest.json</code>. Store only the 7 option names per user, never an image.</p>
</section>

<section><h2>Gifts</h2>
<p class="muted">Phase 2 items. Each is one SVG under 2 KB, so gifts look the same on iPhone and Android, which emoji don't. Prices are the prototype's and live in <code>gifts.json</code>, so the admin can change them.</p>
<div class="grid g4">{giftc}</div>
<p class="muted">The diamond doubles as the wallet currency icon.</p>
</section>

<section><h2>Loaders</h2>
<p class="muted">The “v.” dot bounces and lands with a ripple. No Lottie or extra package. Everything stops when reduced motion is on.</p>
<div class="loaders">
<div class="lbox">{loader_svg(False)}<span>VibraLoader<br>screens and sheets</span></div>
<div class="lbox grad">{loader_svg(True)}<span>VibraLoader onBrand<br>splash and welcome</span></div>
<div class="lbox"><div class="dots"><i></i><i></i><i></i></div><span>VibraDots<br>buttons, “load more”, admin tables</span></div>
<div class="lbox"><div class="bar"><i></i></div><span>VibraTopBar (admin)<br>background refetch</span></div>
</div>
<p class="muted">Flutter: <code>vibra_loader.dart</code> with <code>VibraLoader</code>, <code>VibraDots</code> and <code>VibraLoadingScreen</code>. Admin: <code>VibraLoader.tsx</code> with the same three plus <code>VibraPageLoader</code> and <code>VibraTopBar</code>.</p>
</section>

<section><h2>Empty states</h2>
<p class="muted">One for every empty screen in the prototype, each with an avatar character and a prop. The copy is the prototype's, with lines added where it had none. These replace the big emoji, keep the same layout, and sit in <code>empty-states.json</code> for i18n keys.</p>
<div class="grid g5">{emp}</div>
</section>

<section><h2>Achievements</h2>
<p class="muted">The 8 achievements from S20, each with an earned and a locked badge.</p>
<div class="grid g4">{ach}</div>
</section>

<section><h2>System assets</h2>
<div class="sys">
<div class="phone"><h3>Notification icon</h3><div class="notif"><span class="sm">{notif}</span><div><b>Vibra</b><br>Mira sent you a message request</div></div><span class="muted">Android status bar icon, white on transparent, 24 to 96 px. iOS uses the app icon.</span></div>
<div class="phone"><h3>Splash</h3><div class="splash">{splash}</div><span class="muted">flutter_native_splash config included. Android 12+ only allows a flat colour, so it uses the gradient's middle tone.</span></div>
<div class="phone"><h3>App icon</h3><span class="muted">Already done in the logo kit: iOS, Android adaptive and monochrome, Play Store, favicons.</span></div>
</div></section>

<section><h2>What stays as emoji</h2>
<p class="muted">These are free, add no weight to the app and are only decoration, so I left them as they are in the prototype.</p>
<div class="tw"><table><tr><th>Where</th><th>Examples</th><th>Why</th></tr>
<tr><td>Vibes (mood status)</td><td>💬 👋 💕 🌧️ 🥱 🤯 🎉 🌙</td><td>People pick them like stickers, so emoji feel right and admin can add more.</td></tr>
<tr><td>Tag categories and tags</td><td>Soulprint 🧬 and others</td><td>Admin manages tags and their emoji as data.</td></tr>
<tr><td>Country flags</td><td>🇮🇳 🇧🇷 🇯🇵</td><td>Flag emoji are the standard.</td></tr>
<tr><td>UI icons</td><td>Gift, chat, bell, settings</td><td>The prototype already uses a consistent line icon set. Ship them as one icon font or a Dart icon map, not as images.</td></tr></table></div>
</section>
</div>'''
open('/mnt/project-files/assets/vibra-asset-kit.html','w').write(html)
print(len(html))
