# Single source for the Vibra avatar kit. Mirrors avatarSVG() in vibra_v5.html exactly.
# Each part is a fragment drawn at anchor y=0; the composer wraps it in translate(0, anchorY).
# Tokens: {shade} = body colour darkened to 78%. Ink is fixed #2B2540.
import json
D='#2B2540'; dk='{shade}'
BODY_COLORS=['#B9A3F5','#F9A8D4','#FDBA74','#86EFAC','#93C5FD','#FDE68A','#C4B5FD','#F87171','#5EEAD4','#E879F9','#A0703F','#9CA3AF']
BG_COLORS=['#EDE7FF','#FFE4F1','#FFEBD6','#DCFCE7','#DBEAFE','#FEF9C3','#2B2540','#F3F4F6','#CCFBF1','#FBCFE8','#C7D2FE','#FECACA']
BODIES={'blob':[26,'M16 104 C16 52 30 26 50 26 C70 26 84 52 84 104Z'],'round':[32,'M18 104 C10 66 20 32 50 32 C80 32 90 66 82 104Z'],'tall':[22,'M27 104 L27 44 Q27 22 50 22 Q73 22 73 44 L73 104Z'],'wide':[38,'M6 104 C6 62 24 38 50 38 C76 38 94 62 94 104Z']}
t=ey=my=0
def n(x):  # tidy numbers
    return ('%g'%x)
T=lambda v:n(t+v)
# anchor: 't' = head top, 'ey' = t+24, 'my' = t+38
PARTS={
 'eyes':{
  'dots':('ey',f'<circle cx="38" cy="0" r="3.6" fill="{D}"/><circle cx="62" cy="0" r="3.6" fill="{D}"/>'),
  'sleepy':('ey',f'<path d="M32 0 Q38 5 44 0 M56 0 Q62 5 68 0" stroke="{D}" stroke-width="2.6" fill="none"/>'),
  'three':('ey',f'<circle cx="36" cy="0" r="4.4" fill="#fff"/><circle cx="50" cy="-2" r="4.4" fill="#fff"/><circle cx="64" cy="0" r="4.4" fill="#fff"/><circle cx="36" cy="0" r="2.4" fill="{D}"/><circle cx="50" cy="-2" r="2.4" fill="{D}"/><circle cx="64" cy="0" r="2.4" fill="{D}"/>'),
  'big':('ey',f'<circle cx="38" cy="0" r="7.5" fill="#fff"/><circle cx="62" cy="0" r="7.5" fill="#fff"/><circle cx="39.5" cy="1" r="3.8" fill="{D}"/><circle cx="63.5" cy="1" r="3.8" fill="{D}"/><circle cx="41" cy="-1" r="1.2" fill="#fff"/><circle cx="65" cy="-1" r="1.2" fill="#fff"/>'),
  'happy':('ey',f'<path d="M32 2 Q38 -5 44 2 M56 2 Q62 -5 68 2" stroke="{D}" stroke-width="2.6" fill="none"/>'),
  'wink':('ey',f'<circle cx="38" cy="0" r="3.6" fill="{D}"/><path d="M56 1 Q62 -5 68 1" stroke="{D}" stroke-width="2.6" fill="none"/>')},
 'mouth':{
  'smile':('my',f'<path d="M42 0 Q50 7 58 0" stroke="{D}" stroke-width="2.6" fill="none"/>'),
  'open':('my',f'<ellipse cx="50" cy="2" rx="6" ry="5" fill="{D}"/><ellipse cx="50" cy="5" rx="3.6" ry="2" fill="#F472B6"/>'),
  'fangs':('my',f'<path d="M40 0 Q50 11 60 0Z" fill="{D}"/><path d="M43 0.5 L45 4 L47 1Z M53 1 L55 4 L57 0.5Z" fill="#fff"/>'),
  'o':('my',f'<circle cx="50" cy="2" r="3.6" fill="{D}"/>'),
  'flat':('my',f'<path d="M44 1 H56" stroke="{D}" stroke-width="2.6"/>'),
  'tongue':('my',f'<path d="M42 0 Q50 7 58 0" stroke="{D}" stroke-width="2.6" fill="none"/><path d="M47 3.5 Q47 9 50.5 9 Q54 9 54 3.5" fill="#F472B6"/>')},
 'top':{
  'none':('t',''),
  'horns':('t',f'<path d="M31 10 L23 -12 L42 3Z M69 10 L77 -12 L58 3Z" fill="{dk}"/>'),
  'ears':('t',f'<circle cx="29" cy="8" r="9" fill="{dk}"/><circle cx="71" cy="8" r="9" fill="{dk}"/>'),
  'halo':('t','<ellipse cx="50" cy="-7" rx="15" ry="4" fill="none" stroke="#FCD34D" stroke-width="3.2"/>'),
  'antenna':('t',f'<path d="M50 1 Q47 -8 52 -13" stroke="{dk}" stroke-width="2.6" fill="none"/><circle cx="52" cy="-15" r="4.2" fill="#F472B6"/>'),
  'sprout':('t','<path d="M50 1 V-9" stroke="#22A355" stroke-width="2.6"/><ellipse cx="44" cy="-11" rx="6" ry="3.4" fill="#4ADE80" transform="rotate(-25 44 -11)"/><ellipse cx="56" cy="-11" rx="6" ry="3.4" fill="#4ADE80" transform="rotate(25 56 -11)"/>')},
 'extra':{
  'none':('t',''),
  'glasses':('ey',f'<circle cx="38" cy="0" r="8.5" fill="rgba(255,255,255,.25)" stroke="{D}" stroke-width="2.2"/><circle cx="62" cy="0" r="8.5" fill="rgba(255,255,255,.25)" stroke="{D}" stroke-width="2.2"/><path d="M46.5 0 H53.5" stroke="{D}" stroke-width="2.2"/>'),
  'blush':('my','<ellipse cx="31" cy="-2" rx="5" ry="3" fill="#FB7185" opacity=".55"/><ellipse cx="69" cy="-2" rx="5" ry="3" fill="#FB7185" opacity=".55"/>'),
  'freckles':('my',f'<g fill="{dk}"><circle cx="30" cy="-3" r="1.2"/><circle cx="34" cy="-1" r="1.2"/><circle cx="31" cy="1" r="1.2"/><circle cx="70" cy="-3" r="1.2"/><circle cx="66" cy="-1" r="1.2"/><circle cx="69" cy="1" r="1.2"/></g>'),
  'bow':('t','<path d="M60 4 L52 -3 L52 11Z M60 4 L68 -3 L68 11Z" fill="#F472B6"/><circle cx="60" cy="4" r="3" fill="#EC4899"/>')}}
BEHIND={'horns','ears'}  # tops drawn behind the body; other tops are drawn last
HIGHLIGHT=('t','<ellipse cx="38" cy="10" rx="9" ry="5" fill="#fff" opacity=".22"/>')
OPTS={'body':list(BODIES),'color':BODY_COLORS,'eyes':list(PARTS['eyes']),'mouth':list(PARTS['mouth']),'top':list(PARTS['top']),'extra':list(PARTS['extra']),'bg':BG_COLORS}
def shade(h,f=.78):
    v=int(h[1:],16); c=lambda x:max(0,min(255,round(x*f)))
    return f'rgb({c(v>>16)},{c((v>>8)&255)},{c(v&255)})'
def anchor(a,tt): return {'t':tt,'ey':tt+24,'my':tt+38}[a]
def frag(layer,name,tt,sh):
    a,s=PARTS[layer][name] if layer!='hl' else HIGHLIGHT
    if not s: return ''
    return f'<g transform="translate(0 {anchor(a,tt)})">{s.replace("{shade}",sh)}</g>'
def compose(c,size=None,clip_id='c'):
    tt,path=BODIES[c['body']]; sh=shade(c['color'])
    behind=frag('top',c['top'],tt,sh) if c['top'] in BEHIND else ''
    front=frag('top',c['top'],tt,sh) if c['top'] not in BEHIND else ''
    wh=f' width="{size}" height="{size}"' if size else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 100 100"{wh}><defs><clipPath id="{clip_id}"><circle cx="50" cy="50" r="50"/></clipPath></defs>'
            f'<g clip-path="url(#{clip_id})"><rect width="100" height="100" fill="{c["bg"]}"/>{behind}<path d="{path}" fill="{c["color"]}"/>'
            f'{frag("hl",None,tt,sh)}{frag("eyes",c["eyes"],tt,sh)}{frag("mouth",c["mouth"],tt,sh)}{frag("extra",c["extra"],tt,sh)}{front}</g></svg>')
def manifest():
    return {'version':1,'viewBox':100,'ink':D,'shadeFactor':0.78,
      'layerOrder':['bg','top(behind: horns, ears)','body','highlight','eyes','mouth','extra','top(front: halo, antenna, sprout)'],
      'anchors':{'t':'body head top','ey':'t + 24','my':'t + 38'},
      'bodies':{k:{'headTop':v[0],'path':v[1]} for k,v in BODIES.items()},
      'bodyColors':BODY_COLORS,'bgColors':BG_COLORS,'topsBehindBody':sorted(BEHIND),
      'highlight':{'anchor':HIGHLIGHT[0],'svg':HIGHLIGHT[1]},
      'parts':{L:{k:{'anchor':a,'svg':s} for k,(a,s) in P.items()} for L,P in PARTS.items()},
      'randomRules':'pick each option uniformly; then 35% chance extra = none'}
