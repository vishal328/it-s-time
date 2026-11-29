import json,os
G=json.load(open('glyphs.json'))
P='#895CF6';D='#6D3FE0';M='#B57BF7';K='#F472B6';INK='#1A1530'
def grad(id,x1=0,y1=0,x2=1024,y2=1024):
    return f'<linearGradient id="{id}" gradientUnits="userSpaceOnUse" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{P}"/><stop offset=".55" stop-color="{M}"/><stop offset="1" stop-color="{K}"/></linearGradient>'

# ---- marks: (fg) -> svg body in 1024 space. fg = paint for main shape, acc = accent paint, bgp = bg paint (for knockouts)
def mark1(fg,acc,bgp):
    return (f'<path d="M292 372 L452 676 L612 372" fill="none" stroke="{fg}" stroke-width="148" stroke-linecap="round" stroke-linejoin="round"/>'
            f'<circle cx="752" cy="640" r="76" fill="{acc}"/>')
def bubble(cx,cy,r,side):
    # circle + tail pointing down-outward
    s=-1 if side=='l' else 1
    tx=cx+s*r*0.98; ty=cy+r*1.16
    a=(cx+s*r*0.30,cy+r*0.95); b=(cx+s*r*0.88,cy+r*0.45)
    return f'<circle cx="{cx}" cy="{cy}" r="{r}"/><path d="M{a[0]:.0f} {a[1]:.0f} L{tx:.0f} {ty:.0f} L{b[0]:.0f} {b[1]:.0f} Z" stroke-linejoin="round"/>'
def mark2(fg,acc,bgp):
    return (f'<g fill="{fg}" opacity=".55">{bubble(420,440,205,"l")}</g>'
            f'<g fill="{fg}" stroke="{bgp}" stroke-width="36" paint-order="stroke">{bubble(612,594,180,"r")}</g>'
            f'<g fill="{fg}">{bubble(612,594,180,"r")}</g>')
def mark3(fg,acc,bgp):
    pts="168,524 300,524 372,418 512,700 652,318 724,524 856,524"
    return f'<polyline points="{pts}" fill="none" stroke="{fg}" stroke-width="92" stroke-linecap="round" stroke-linejoin="round"/>'
MARKS={'1':mark1,'2':mark2,'3':mark3}

def icon(m,variant='brand',shape='rounded',size=1024):
    """variant: brand (gradient bg, white mark) | light (white bg, gradient mark) | dark (ink bg, gradient mark)"""
    defs=grad('g') if variant=='brand' else grad('g',260,300,800,740)
    if variant=='brand': bg='url(#g)'; fg='#fff'; acc='#fff'; bgp='url(#g)'
    elif variant=='light': bg='#fff'; fg='url(#g)'; acc=K; bgp='#fff'
    else: bg=INK; fg='url(#g)'; acc=K; bgp=INK
    rect=f'<rect width="1024" height="1024" rx="{230 if shape=="rounded" else 0}" fill="{bg}"/>' if shape!='none' else ''
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="{size}" height="{size}"><defs>{defs}</defs>{rect}{MARKS[m](fg,acc,bgp)}</svg>'

def word(color, dot=K, ls=-33):
    x=0; parts=[]
    for ch in 'vibra.':
        g=G['g'][ch]
        if ch=='.':
            parts.append(f'<circle cx="{x+105}" cy="-92" r="92" fill="{dot}"/>'); x+=290; continue
        parts.append(f'<path transform="translate({x} 0)" d="{g["d"]}" fill="{color}"/>'); x+=g['adv']+ls
    return ''.join(parts), x-ls
def wordmark(color,dot=K,grad_fill=False):
    body,w=word('#fff' if grad_fill else color,'#fff' if grad_fill else dot)
    # glyph y: baseline 0, ascender ~ -760 ; viewBox from -790 to 30
    defs=f'<defs><linearGradient id="wg" gradientUnits="userSpaceOnUse" x1="0" y1="-760" x2="{w:.0f}" y2="0"><stop offset="0" stop-color="{P}"/><stop offset=".55" stop-color="{M}"/><stop offset="1" stop-color="{K}"/></linearGradient></defs>'
    if grad_fill:
        defs=defs.replace('</defs>',f'<mask id="wm" maskUnits="userSpaceOnUse" x="-10" y="-790" width="{w+20:.0f}" height="820">{body}</mask></defs>')
        body=f'<rect x="-10" y="-790" width="{w+20:.0f}" height="820" fill="url(#wg)" mask="url(#wm)"/>'
    return f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="-10 -790 {w+20:.0f} 820">{defs}{body}</svg>'
def lockup(m,theme='light'):
    col=INK if theme=='light' else '#fff'
    body,w=word(col)
    s=760/1024; ih=760  # icon height in font units ~ ascender
    ic=icon(m,'brand').replace('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">','').replace('</svg>','')
    k=0.75; gap=170; W=ih+gap+w*k+10
    bg='' if theme=='light' else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W:.0f} {ih:.0f}">'
            f'<g transform="scale({s})">{ic}</g>'
            f'<g transform="translate({ih+gap} {ih/2+k*G["xh"]/2:.0f}) scale({k})">{body}</g></svg>')
if __name__=='__main__':
    os.makedirs('out/concepts',exist_ok=True)
    for m in MARKS:
        for v in ['brand','light','dark']:
            open(f'out/concepts/c{m}-icon-{v}.svg','w').write(icon(m,v))
        for t in ['light','dark']:
            open(f'out/concepts/c{m}-lockup-{t}.svg','w').write(lockup(m,t))
    open('out/concepts/wordmark.svg','w').write(wordmark(INK))
    print('ok')
