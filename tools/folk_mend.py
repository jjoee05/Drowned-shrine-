#!/usr/bin/env python3
"""python3 tools/folk_mend.py [who ...] : small faults of one face, seen from three studs in the game's own light (2 Jan). On FINISHED bodies, after folk_trade and folk_cloak, before folk_bones and folk_far; a body mended once says so and is left alone. Owner: characters."""
import lzma,os,re,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_kin import Body,ss
def cap(b): # the forehead came out through the cap: felt and straw were looked after, tweed was not (tools/folk_cloth.py crown)
    from folk_cloth import crown,under_hat
    if any(n.startswith('hat_Tweed') for n in b.M): crown(b);under_hat(b);return True
    return False
def ribbon(b,o=.022): # lay so close to the felt that it was torn by it
    for n,m in b.M.items():
        if n=='band_Felt': P=m['POSITION'].astype(float);c=(P.max(0)+P.min(0))/2;r=np.hypot(P[:,0]-c[0],P[:,2]-c[2]);f=1+o/np.maximum(r,.05);P[:,0]=c[0]+(P[:,0]-c[0])*f;P[:,2]=c[2]+(P[:,2]-c[2])*f;m['POSITION']=P.astype(np.float32)
    return True
def nose(b,back,up): # shorter, and off his lip
    e=b.B['EyeR']
    def f(p):
        q=p.copy();n=np.exp(-(p[:,0]/.075)**2-((p[:,1]-e[1]+.16)/.10)**2)*ss(e[2]-.05,e[2]-.16,p[:,2]);q[:,2]+=back*n;q[:,1]+=up*n*ss(e[1]-.02,e[1]-.14,p[:,1]);return q
    b.shape(f,'head');return True
def neckline(b): # the opening for the head was torn like paper: a knitted or sewn neckband round it, lying where the cloth ends
    import tailor;from folk_kin import tubes
    if any(n.startswith(('scarf','tie','suit')) for n in b.M): return False
    no=('hat','band','cuff','hood','apron','cloak','lining','strap','brace','tape','collar','tassel','sash','ribbon','trousers','skirt','hem','edge','cord','dungaree','button','breeches','wool','waist')
    N=[n for n in b.M if n.endswith(('_Linen','_Felt','_Knit','_Tweed')) and not n.startswith(no)]
    if not N: return False
    k=b.B['Neck'];c=np.array([k[0],k[2]+.02]);best=None
    for n in N:
        m=b.M[n];P=m['POSITION'].astype(float);r=np.hypot(P[:,0]-c[0],P[:,2]-c[1]);h=(r<.50)&(P[:,1]>k[1]-.36)&(P[:,1]<k[1]+.16)
        if h.sum()>25:
            s=np.percentile(r[h],8)-.15*(P[h][:,1].max()-k[1])
            if best is None or P[h][:,1].max()+np.percentile(P[:,1],99)>best[0]: best=(P[h][:,1].max()+np.percentile(P[:,1],99),n,P[h],r[h],m)
    if best is None: return False
    _,n,P,r,m=best;K=36;A=np.pi+np.arange(K)*2*np.pi/K;th=np.arctan2(P[:,0]-c[0],-(P[:,2]-c[1]));R=[]
    for a in A:
        h=np.abs(np.angle(np.exp(1j*(th-a))))<.30
        if h.sum()<2: R.append((np.nan,np.nan));continue
        q=np.percentile(r[h],22);o=h&(r<q+.06);y=np.percentile(P[o][:,1],90);o&=P[:,1]>y-.05;R.append((np.median(r[o]),y))
    R=np.array(R)
    if np.isnan(R[:,0]).mean()>.35: return False
    for z in(0,1): v=~np.isnan(R[:,z]);R[:,z]=np.interp(np.arange(K),np.r_[np.where(v)[0]-K,np.where(v)[0],np.where(v)[0]+K],np.tile(R[v,z],3))
    for _ in range(5): R=(np.roll(R,1,0)+2*R+np.roll(R,-1,0))/4
    R[:,0]=np.clip(R[:,0],.17,.42);g=1 if m['COLOR_0'].dtype==np.float32 else np.iinfo(m['COLOR_0'].dtype).max;col=np.median(m['COLOR_0'][:,:3]/g,0)*.86
    L=np.stack([c[0]+R[:,0]*np.sin(A),R[:,1]+.012,c[1]-R[:,0]*np.cos(A)],1);L=np.vstack([L,L[:1]]);Q,I,_,_=tubes([(L,np.full(K+1,.034),1.)],7);hi=ss(k[1]-.05,k[1]+.12,Q[:,1])*.4
    kd=n.split('_')[-1];b.add('collar_'+kd,n,Q,I,np.tile(np.clip(col,0,1),(len(Q),1)),{'Chest':1-hi,'Neck':hi});m2=b.M['collar_'+kd];ctr=L[np.argmin(((Q[:,None]-L[None])**2).sum(2),1)];nn=Q-ctr;nn/=np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9);nt=m['NORMAL'];g2=1 if nt.dtype==np.float32 else np.iinfo(nt.dtype).max;v=np.zeros((len(Q),nt.shape[1]));v[:,:3]=nn;m2['NORMAL']=(v*g2).astype(nt.dtype)
    T=I.reshape(-1,3);f=np.cross(Q[T[:,1]]-Q[T[:,0]],Q[T[:,2]]-Q[T[:,0]]);bad=(f*nn[T].mean(1)).sum(1)<0;T=T.copy();T[bad]=T[bad][:,::-1];m2['I']=T.ravel().astype(np.uint32)
    if 'TEXCOORD_0' in m2 and m2['TEXCOORD_0'].dtype==np.float32: m2['TEXCOORD_0']=np.stack([np.arctan2(Q[:,0]-c[0],Q[:,2]-c[1])*.3/.5,Q[:,1]/.5],1).astype(np.float32)
    return True
def air(b,o=.045): # the sleeve came through the cape in two dark slits where the arm bends
    for n,m in b.M.items():
        if not n.startswith('shawl'): continue
        P=m['POSITION'].astype(float);N=m['NORMAL'][:,:3].astype(float);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();A=np.zeros((len(u),3));np.add.at(A,k,N);A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),1e-9)
        m['POSITION']=(P+A[k]*(o*ss(.42,.66,np.abs(P[:,0])))[:,None]).astype(np.float32)
    return True
OWN=dict(tansy=lambda b:air(b),mags=lambda b:ribbon(b),hob=lambda b:nose(b,.055,.055))
if __name__=='__main__':
    for w in sys.argv[1:] or re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M):
        p=f'assets/people/{w}.glb.xz';b=Body(lzma.open(p).read());g=b.j.setdefault('asset',{}).get('generator','')
        if 'mended' in g or w.startswith('mate'): continue
        if cap(b)|neckline(b)|(w in OWN):
            if w in OWN: OWN[w](b)
            b.j['asset']['generator']=g+' mended'
            with lzma.open(p,'wb',preset=9) as q:q.write(b.bytes())
            print(w,end=' ',flush=True)
    print()
