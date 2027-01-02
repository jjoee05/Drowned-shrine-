#!/usr/bin/env python3
"""python3 tools/folk_mend.py [who ...] : small faults of one face, seen from three studs in the game's own light (2 Jan). On FINISHED bodies, after folk_trade and folk_cloak, before folk_bones and folk_far; a body mended once says so and is left alone. Owner: characters."""
import lzma,os,re,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_kin import Body,ss
def cap(b): # the forehead came out through the cap: felt and straw were looked after, tweed was not (tools/folk_cloth.py crown)
    from folk_cloth import crown,under_hat
    if any(n.startswith('hat_Tweed') for n in b.M): crown(b);under_hat(b);return True
def ribbon(b,o=.022): # lay so close to the felt that it was torn by it
    for n,m in b.M.items():
        if n=='band_Felt': P=m['POSITION'].astype(float);c=(P.max(0)+P.min(0))/2;r=np.hypot(P[:,0]-c[0],P[:,2]-c[2]);f=1+o/np.maximum(r,.05);P[:,0]=c[0]+(P[:,0]-c[0])*f;P[:,2]=c[2]+(P[:,2]-c[2])*f;m['POSITION']=P.astype(np.float32)
    return True
def nose(b,back,up): # shorter, and off his lip
    e=b.B['EyeR']
    def f(p):
        q=p.copy();n=np.exp(-(p[:,0]/.075)**2-((p[:,1]-e[1]+.16)/.10)**2)*ss(e[2]-.05,e[2]-.16,p[:,2]);q[:,2]+=back*n;q[:,1]+=up*n*ss(e[1]-.02,e[1]-.14,p[:,1]);return q
    b.shape(f,'head');return True
OWN=dict(mags=lambda b:ribbon(b),hob=lambda b:nose(b,.055,.055))
if __name__=='__main__':
    for w in sys.argv[1:] or re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M):
        p=f'assets/people/{w}.glb.xz';b=Body(lzma.open(p).read());g=b.j.setdefault('asset',{}).get('generator','')
        if 'mended' in g or w.startswith('mate'): continue
        if cap(b) or (w in OWN):
            if w in OWN: OWN[w](b)
            b.j['asset']['generator']=g+' mended'
            with lzma.open(p,'wb',preset=9) as q:q.write(b.bytes())
            print(w,end=' ',flush=True)
    print()
