from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.pens.transformPen import TransformPen
import json,sys
f=TTFont('font/PJS.ttf')
inst=instantiateVariableFont(f,{'wght':800})
gs=inst.getGlyphSet(); cmap=inst.getBestCmap(); upm=inst['head'].unitsPerEm
out={'upm':upm,'asc':inst['hhea'].ascent,'xh':inst['OS/2'].sxHeight,'cap':inst['OS/2'].sCapHeight,'g':{}}
for ch in 'vibra.':
    n=cmap[ord(ch)]; p=SVGPathPen(gs)
    gs[n].draw(TransformPen(p,(1,0,0,-1,0,0)))
    out['g'][ch]={'d':p.getCommands(),'adv':inst['hmtx'][n][0]}
json.dump(out,open('glyphs.json','w'))
print(upm,out['xh'],{k:v['adv'] for k,v in out['g'].items()})
