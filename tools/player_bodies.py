#!/usr/bin/env python3
"""python3 tools/player_bodies.py : the four players as others see them -> assets/people/mate1..4.glb.xz. Made from FINISHED bodies we already have (light and smile are baked in): other cloth, other hair, and each a cloak in the colour of his coat (Theme.ink) with a clasp that is left white,
so that client/RankClasp can turn it to the metal of his Guild rank. Nothing downloaded, no pictures, the same every time. Until they are uploaded the game draws the old kit. Owner: front (bodies and kin tool: characters)."""
import lzma,os,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_kin import Body
have=lambda w:Body(lzma.open(f'assets/people/{w}.glb.xz').read())
def white(b):
    for n,m in b.M.items():
        if n.startswith('clasp'):
            c=m['COLOR_0'];g=1 if c.dtype==np.float32 else np.iinfo(c.dtype).max;v=c[:,:3]/g;l=v@[.2126,.7152,.0722];r=np.clip(.72*(l/max(l.mean(),1e-6))**.8,.25,1);c[:,:3]=(r[:,None]*g)
def grow(b,k): # the clasp is read from across a hall
    for n,m in b.M.items():
        if n.startswith('clasp'):
            p=m['POSITION'].astype(float);c=(p.max(0)+p.min(0))/2;c[2]=p[:,2].max();m['POSITION']=((p-c)*k+c).astype(np.float32)
def save(b,who):
    g=b.bytes()
    with lzma.open(f'assets/people/{who}.glb.xz','wb',preset=9) as q:q.write(g)
    print(who,sum(len(m['I'])//3 for m in b.M.values()),'triangles',os.path.getsize(f'assets/people/{who}.glb.xz')//1024,'KB')
LIST=[('mate1','rafe',(),'#1f4a9a',dict(waist='#4a4238',trousers='#37353a',hair='#4a2f1c',locks='#4a2f1c',brow='#3a2617')),
      ('mate2','fitch',(),'#a3202c',dict(waist='#3c4438',trousers='#4b3f33',hair='#1f1916',locks='#1f1916',brow='#1b1512')),
      ('mate3','ben',('apron',),'#1f7046',dict(tunic='#7d6a4c',breeches='#4a3b2c')),
      ('mate4','posy',('scarf',),'#b0620f',dict(tunic='#5d6a68',breeches='#3a3f45'))]
if __name__=='__main__':
    lend=have('rafe')
    for who,base,off,ink,dye in LIST:
        b=have(base);b.drop(*off)
        if not any(n.startswith('cloak') for n in b.M):
            w=lambda q:q.B['UpperArmL'][0]-q.B['UpperArmR'][0];k=abs(w(b)/w(lend));h=b.B['Chest'][1]/lend.B['Chest'][1]
            for s in('cloak','lining','clasp'):b.borrow(lend,s,'Chest',scale=(k,h,1.06))
        for s,c in dye.items():b.paint(s,c,keep=.38 if s=='tunic' else 1.) # a tunic keeps the shade of the apron or scarf that hung over it: most of that is let go
        b.paint('cloak',ink);b.paint('lining','#2b2622');white(b);grow(b,1.5);save(b,who)
