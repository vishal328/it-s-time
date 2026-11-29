import os,json
from build import *
O='/mnt/project-files/logo/'
os.makedirs(O+'svg',exist_ok=True)
def w(p,s): open(O+'svg/'+p,'w').write(s)
m='1'
w('vibra-icon.svg',icon(m,'brand'))                   # rounded, for docs/web
w('vibra-icon-square.svg',icon(m,'brand','square'))   # full bleed, for stores
w('vibra-icon-light.svg',icon(m,'light'))
w('vibra-icon-dark.svg',icon(m,'dark'))
w('vibra-icon-dark-square.svg',icon(m,'dark','square'))
w('vibra-mark-gradient.svg',icon(m,'light','none'))
w('vibra-mark-white.svg',icon(m,'brand','none'))
w('vibra-wordmark-ink.svg',wordmark(INK))
w('vibra-wordmark-white.svg',wordmark('#fff'))
w('vibra-wordmark-gradient.svg',wordmark(INK,K,True))
w('vibra-lockup-light.svg',lockup(m,'light'))
w('vibra-lockup-dark.svg',lockup(m,'dark'))
# Android adaptive: mark scaled into the 66/108 safe zone
def scaled(body,k=0.78): return f'<g transform="translate(512 512) scale({k}) translate(-512 -506)">{body}</g>'
hdr='<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">'
w('android-adaptive-foreground.svg',hdr+scaled(mark1('#fff','#fff',''))+'</svg>')
w('android-adaptive-background.svg',hdr+'<defs>'+grad('g')+'</defs><rect width="1024" height="1024" fill="url(#g)"/></svg>')
w('android-monochrome.svg',hdr+scaled(mark1('#000','#000',''))+'</svg>')
# PNG jobs: (svg, out, size, transparent)
J=[]
for s in [1024,180,167,152,120,87,80,60,58,40,29,20]:
    J.append(('vibra-icon-square.svg',f'png/ios/AppIcon-{s}.png',s,False))
J.append(('vibra-icon-dark-square.svg','png/ios/AppIcon-dark-1024.png',1024,False))
for n,s in [('mdpi',48),('hdpi',72),('xhdpi',96),('xxhdpi',144),('xxxhdpi',192)]:
    J.append(('vibra-icon.svg',f'png/android/mipmap-{n}/ic_launcher.png',s,True))
J.append(('vibra-icon-square.svg','png/android/playstore-512.png',512,False))
for f in ['android-adaptive-foreground','android-adaptive-background','android-monochrome']:
    J.append((f+'.svg',f'png/android/{f}-432.png',432,True))
for v in ['','-light','-dark']:
    for s in [1024,512,192]:
        J.append((f'vibra-icon{v}.svg',f'png/icon{v or "-brand"}/vibra-icon{v or "-brand"}-{s}.png',s,True))
for s in [16,32,48,180]:
    J.append(('vibra-icon.svg',f'png/web/favicon-{s}.png',s,True))
for f in ['vibra-lockup-light','vibra-lockup-dark','vibra-wordmark-ink','vibra-wordmark-white','vibra-wordmark-gradient','vibra-mark-gradient','vibra-mark-white']:
    J.append((f+'.svg',f'png/brand/{f}.png',0,True))
json.dump(J,open('jobs.json','w'))
