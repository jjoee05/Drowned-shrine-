#!/usr/bin/env python3
"""python3 tools/folk_cloak.py [who ...] : cloaks fall from the shoulder. They were cut as a cone and stood off the back like a board, a stud behind him at the hem (2 Jan). Now the back hangs nearly straight, a hand clear of whatever is under it, and the spare cloth goes into deeper folds.
On FINISHED bodies, after folk_trade and before player_bodies (who borrow Rafe's cloak), folk_bones and folk_far. One that hangs already is left alone. Owner: characters."""
import lzma,os,re,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_kin import Body,ss
PARTS=('cloak','lining','hem')
def hang(b):
    n=next((n for n in b.M if n.startswith('cloak')),None)
    if not n: return False
    C=b.M[n]['POSITION'].astype(float);top=next(b.B[k][1] for k in('CloakBR','Chest') if k in b.B)+.12;lo=C[:,1].min()
    if lo>top-.8: return False
    U=np.concatenate([m['POSITION'].astype(float) for n,m in b.M.items() if not n.startswith((*PARTS,'clasp','edge','hair','lock','plait','staff','crystal'))])
    Y=np.linspace(lo,top,16);back=lambda P,y,w,h:(lambda q:np.percentile(q,97) if len(q) else np.nan)(P[(np.abs(P[:,1]-y)<h)&(np.abs(P[:,0])<w)&(P[:,2]>0),2])
    now=np.array([back(C,y,.35,.14) for y in Y]);now=np.where(np.isnan(now),np.nanmedian(now),now);sh=now[-1];under=np.nan_to_num(np.array([back(U,y,.5,.14) for y in Y]),nan=.3);t=(top-Y)/(top-lo)
    if now[0]<sh+.34: return False
    want=np.maximum(sh+(.10+.07*(top-lo))*t,under+.13);want=np.minimum(np.convolve(np.pad(want,2,'edge'),np.ones(5)/5,'valid'),now);fz=want/now
    side=np.array([np.abs(C[np.abs(C[:,1]-y)<.14][:,0]).max() for y in Y]);sx=np.minimum(1,np.maximum(1.04+.05*(top-lo)*t,side[-1])/side)
    def f(p):
        y=np.clip(p[:,1],lo,top);q=p.copy();kz=np.interp(y,Y,fz);kx=np.interp(y,Y,sx);q[:,2]=np.where(p[:,2]>0,p[:,2]*kz,p[:,2]);q[:,0]=p[:,0]*kx
        a=np.arctan2(p[:,0],p[:,2]);d=np.interp(y,Y,t);bk=ss(-.1,.35,p[:,2]);r=(.030*np.sin(a*9+.6*np.sin(a*4))+.022*np.sin(a*15+1.3))*ss(.05,.7,d)*bk # what it has too much of now, it folds
        q[:,0]+=np.sin(a)*r;q[:,2]+=np.cos(a)*r;return q
    b.shape(f,*PARTS);b.renormal(*PARTS);return True
if __name__=='__main__':
    for w in sys.argv[1:] or re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M):
        if w.startswith('mate'): continue
        p=f'assets/people/{w}.glb.xz';b=Body(lzma.open(p).read())
        if hang(b):
            with lzma.open(p,'wb',preset=9) as q:q.write(b.bytes())
            print(w,end=' ',flush=True)
    print()
