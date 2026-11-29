import re,itertools
from build import *
n=itertools.count()
def inl(svg,cls=''):
    i=next(n)
    for idn in ['g','wg','wm']:
        svg=svg.replace(f'id="{idn}"',f'id="{idn}{i}"').replace(f'url(#{idn})',f'url(#{idn}{i})')
    svg=re.sub(r'^(<svg[^>]*?) width="\d+" height="\d+"',r'\1',svg,count=1)
    return svg.replace('<svg ',f'<svg class="{cls}" role="img" aria-label="Vibra logo" ',1)
C=[('1','“v.” spark','The lowercase v with the pink period from the existing “vibra.” wordmark on the welcome screen. One bold stroke and a dot, so it still reads at 20 px and ties straight back to the name.','Strongest at small sizes, ownable, and it continues the brand you already have.'),
   ('2','Two bubbles','Two chat bubbles leaning in, one behind the other. Says “chat with anyone” and covers friends and dating without leaning on a heart.','Clear meaning, but chat-bubble icons are common in the app stores and the detail blurs below 40 px.'),
   ('3','Vibe pulse','A signal line that dips into a V, for “feel the vibe”. Energetic and simple.','Reads well, but pulse lines are strongly associated with health and fitness apps.')]
cards=''
for m,name,desc,verdict in C:
    rec=m=='1'
    sm=''.join(f'<div class="sm"><div style="width:{s}px;height:{s}px">{inl(icon(m,"brand"),"fill")}</div><span>{s}px</span></div>' for s in [60,40,29,20])
    cards+=f'''<article class="concept{' rec' if rec else ''}">
<header><span class="num">Concept {m}</span>{'<span class="badge">Recommended</span>' if rec else ''}<h2>{name}</h2><p>{desc}</p></header>
<div class="icons"><figure>{inl(icon(m,"brand"),"ic")}<figcaption>Brand</figcaption></figure><figure>{inl(icon(m,"light"),"ic outl")}<figcaption>Light</figcaption></figure><figure>{inl(icon(m,"dark"),"ic")}<figcaption>Dark</figcaption></figure></div>
<div class="small">{sm}</div>
<div class="locks"><div class="lk light">{inl(lockup(m,"light"),"lsvg")}</div><div class="lk dark">{inl(lockup(m,"dark"),"lsvg")}</div></div>
<p class="verdict">{verdict}</p></article>'''
html=f'''<title>Vibra Logo Concepts</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;700;800&display=swap">
<style>
/* Layout: a single column of concept sheets, each one icon row, a size ladder and two lockups */
:root{{--bg:#F8F6FD;--card:#FFFFFF;--fg:#1A1530;--muted:#6E6987;--line:#E9E4F5;--accent:#6D3FE0;--chip:#F1EBFF;
--f:'Plus Jakarta Sans',system-ui,-apple-system,'Segoe UI',sans-serif}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#120F22;--card:#1C1833;--fg:#F3F0FF;--muted:#A9A3C4;--line:#2E2850;--accent:#B9A0FF;--chip:#2A2250;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#120F22;--card:#1C1833;--fg:#F3F0FF;--muted:#A9A3C4;--line:#2E2850;--accent:#B9A0FF;--chip:#2A2250;color-scheme:dark}}
body{{background:var(--bg);color:var(--fg);font-family:var(--f);line-height:1.55}}
.wrap{{max-width:980px;margin:0 auto;padding-block:40px 64px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));display:flex;flex-direction:column;gap:28px}}
.top{{display:flex;flex-direction:column;gap:10px}}
.top .wm{{height:44px;width:auto;align-self:flex-start}}
h1{{font-size:clamp(26px,4vw,36px);font-weight:800;letter-spacing:-.02em;margin:0;text-wrap:balance}}
.lede{{color:var(--muted);max-width:62ch;margin:0}}
.concept{{background:var(--card);border:1px solid var(--line);border-radius:24px;padding:24px;display:flex;flex-direction:column;gap:20px}}
.concept.rec{{border:2px solid var(--accent)}}
.concept header{{display:flex;flex-wrap:wrap;align-items:center;gap:8px}}
.concept h2{{flex-basis:100%;margin:0;font-size:22px;font-weight:800;letter-spacing:-.01em}}
.concept header p{{margin:0;color:var(--muted);max-width:64ch}}
.num{{font-size:12px;font-weight:700;letter-spacing:.08em;text-transform:uppercase;color:var(--muted)}}
.badge{{font-size:12px;font-weight:700;background:var(--chip);color:var(--accent);padding:3px 10px;border-radius:99px}}
.icons{{display:grid;grid-template-columns:repeat(3,minmax(0,150px));gap:16px}}
figure{{margin:0;display:flex;flex-direction:column;gap:6px}}
figcaption,.sm span{{font-size:12px;color:var(--muted)}}
.ic{{width:100%;height:auto;display:block}}
.outl rect{{stroke:#E9E4F5;stroke-width:6}}
.small{{display:flex;align-items:flex-end;gap:18px;flex-wrap:wrap}}
.sm{{display:flex;flex-direction:column;align-items:center;gap:4px}}
.fill{{width:100%;height:100%;display:block}}
.locks{{display:grid;grid-template-columns:1fr 1fr;gap:12px}}
.lk{{border-radius:16px;padding:22px;display:flex;align-items:center;justify-content:center}}
.lk.light{{background:#FFFFFF;border:1px solid var(--line)}} .lk.dark{{background:#1A1530}}
.lsvg{{height:52px;width:auto;max-width:100%}}
.verdict{{margin:0;font-weight:600}}
.notes{{background:var(--card);border:1px solid var(--line);border-radius:24px;padding:24px}}
.notes h2{{margin:0 0 8px;font-size:18px}}
.notes ul{{margin:0;padding-left:20px;color:var(--fg)}} .notes li{{margin:4px 0}}
code{{font-size:.9em;background:var(--chip);padding:1px 6px;border-radius:6px}}
@media (max-width:600px){{.locks{{grid-template-columns:1fr}} .concept{{padding:18px}}}}
</style>
<div class="wrap">
<div class="top">{inl(wordmark(INK,K,True),"wm")}
<h1>Three directions for the Vibra mark</h1>
<p class="lede">Each concept is shown as the app icon on the brand gradient, on white and on dark, then shrunk to real home-screen and settings sizes, then locked up with the wordmark. Pick one and I will refine it.</p></div>
{cards}
<section class="notes"><h2>Guesses I made</h2><ul>
<li>The wordmark is Plus Jakarta Sans ExtraBold outlined to paths, lowercase “vibra.” as on the welcome screen, with the square period swapped for a round pink dot to match the icon.</li>
<li>Icon background uses the prototype gradient at 135°, violet to lilac to pink.</li>
<li>On white and dark backgrounds the v takes the gradient and the dot turns pink.</li>
<li>The full export kit (SVG, iOS, Android adaptive, web, light and dark) is made for concept 1. If you pick another, I will regenerate it.</li>
</ul></section>
</div>'''
open('/mnt/project-files/logo/vibra-logo-concepts.html','w').write(html)
print(len(html))
