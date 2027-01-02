# python3 tools/sheet_tone.py : writes src/shared/SheetTone.luau, the average colour of every photo sheet in Shared/MaterialSet.skins. Run it when a sheet is new or changed (tools/tests/away_surfaces says so). Owner: front
import re,os
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
t=open('src/shared/MaterialSet.luau').read();out={}
for n,s in re.findall(r'\b(\w+) = \{ set = "(\w+)"',t[t.index('skins'):]):
    f=f'assets/textures/{s}_c.jpg'
    if not os.path.exists(f): continue
    px=list(Image.open(f).convert('RGB').resize((256,256)).getdata());a=f'assets/textures/{s}_a.jpg' # a leaf sheet: only where there is leaf
    mk=list(Image.open(a).convert('L').resize((256,256)).getdata()) if os.path.exists(a) else None
    acc=[0,0,0];c=0
    for k,p in enumerate(px):
        if mk and mk[k]<=100: continue
        c+=1
        for j in range(3): acc[j]+=(p[j]/255)**2.2 # the mean of the light, which is what an eye gets from far off
    out[n]=[round((x/max(c,1))**(1/2.2),3) for x in acc]
L=['--!strict','-- WHAT EACH PHOTO SHEET IS ON THE AVERAGE (0..1). Written by tools/sheet_tone.py from assets/textures, do not edit. Owner: front.','-- client/RealSurfaces lays it UNDER every picture: a thing whose picture is late, refused or one too many for a phone is then brown like its bark or green like its fern, and never white (Jamie, 2 Jan)','return {']
L+=[f'	{k} = {{ {v[0]}, {v[1]}, {v[2]} }},' for k,v in sorted(out.items())]+['} :: { [string]: { number } }']
open('src/shared/SheetTone.luau','w').write('\n'.join(L)+'\n');print(len(out),'sheets')
