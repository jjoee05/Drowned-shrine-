#!/usr/bin/env python3
"""strands(b), called by tools/folk_lean.py lean(): turns the picture on every lock of hair, beard and brow so that the strands of cloth_hair (tools/hair_bake.py) run along it. No corner moves: only where each corner lies on the sheet. Owner: characters."""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
TILE=.5 # studs of hair on one sheet: a strand is then about a hundredth of a stud
def apart(m,mid): # what looks outward and what looks along the head are laid separately, so their corners must be too (one set of coordinates for both ran the strands across some locks, like rope)
    P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);e=P[T].mean(1)-mid;low=e[:,1]<0;r=e.copy();r[low,1]=0;r/=np.maximum(np.linalg.norm(r,axis=1,keepdims=True),1e-9)
    f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);f/=np.maximum(np.linalg.norm(f,axis=1,keepdims=True),1e-12);side=np.abs((f*r).sum(1))<.6
    key=T*2+side[:,None];u,i=np.unique(key.ravel(),return_inverse=True);old=u//2
    for a in list(m):
        if isinstance(m[a],np.ndarray) and a!='I': m[a]=m[a][old]
    m['I']=i.ravel().astype(np.uint32);m['_side']=(u%2).astype(bool)
FLAT,CLOSE,SHELL=.42,.07,.62 # how much of a lock's height is left; how far round the level is measured; how much of the light falls as on the whole head
def settle(b): # locks were as thick as fingers and each lit by itself: worms. They lie down on the head now, and the light runs over the whole head of hair; the strands on the sheet do the rest (31 Dec)
    from scipy.spatial import cKDTree
    G=[n for n in b.M if n.endswith('_Hair') and n.startswith(('hair','locks'))]
    if not G: return
    nk=b.B['Neck'][1];S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);S=S[S[:,1]>nk+.1];mid=(S.max(0)+S.min(0))/2
    P=np.concatenate([b.M[n]['POSITION'] for n in G]).astype(float);u,k=np.unique(P.round(3),axis=0,return_inverse=True);k=k.ravel();e=u-mid;low=np.minimum(e[:,1],0);o=mid+np.stack([0*low,low,0*low],1);d=u-o;r=np.linalg.norm(d,axis=1);d/=np.maximum(r[:,None],1e-6)
    t=cKDTree(u);J=t.query_ball_point(u,CLOSE*2);m=np.zeros(len(u));q=np.zeros((len(u),3))
    for i,j in enumerate(J):
        j=np.asarray(j);j=j[(d[j]*d[i]).sum(1)>.5] if len(j)>1 else j;w=np.exp(-((u[j]-u[i])**2).sum(1)/(2*CLOSE**2))+1e-9;m[i]=(w*r[j]).sum()/w.sum()
    r2=m+(r-m)*FLAT+.012;u2=o+d*r2[:,None]
    Z=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);Z=Z[Z[:,1]>b.B['EyeR'][1]+.10]-mid;zr=np.linalg.norm(Z,axis=1) # and never into the scalp
    if len(Z)>30:
        g,j=cKDTree(Z/zr[:,None]).query(d,k=4);y=(d[:,1]>.25)&(g[:,0]<.12);fl=zr[j].max(1)+.006;up=y&(r>zr[j].min(1)-.01)&(r2<fl);r2[up]=fl[up]+.4*(r[up]-zr[j].min(1)[up]).clip(0,.03);u2=o+d*r2[:,None]
    H=lambda z:np.array([z[np.asarray(j)].mean() for j in J]) # the level itself, smoothed once more, gives the light
    m2=H(m);t2=cKDTree(o+d*m2[:,None]);_,N8=t2.query(o+d*m2[:,None],k=min(24,len(u)))
    Q=(o+d*m2[:,None])[N8];Q=Q-Q.mean(1,keepdims=True);_,V=np.linalg.eigh(np.einsum('nki,nkj->nij',Q,Q));sh=V[:,:,0];sh*=np.where((sh*d).sum(1)<0,-1,1)[:,None];sh=.5*sh+.5*d;sh/=np.linalg.norm(sh,axis=1,keepdims=True)
    a=0
    for n in G:
        M=b.M[n];z=len(M['POSITION']);kk=k[a:a+z];a+=z;M['POSITION']=u2[kk].astype(np.float32);N=M['NORMAL'].astype(float);N/=1 if M['NORMAL'].dtype==np.float32 else np.iinfo(M['NORMAL'].dtype).max
        out=(N*d[kk]).sum(1);f=(SHELL*np.clip((out+.6)/.6,0,1))[:,None];N=N*(1-f)+sh[kk]*f;N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-6);M['NORMAL']=N.astype(np.float32) if M['NORMAL'].dtype==np.float32 else (N*np.iinfo(M['NORMAL'].dtype).max).round().astype(M['NORMAL'].dtype)
BOLT={'Felt':1.15,'Linen':1.32,'Tweed':1.62,'Knit':.93,'Leather':1.55} # studs of cloth on one sheet
def weave(b): # cuffs, sashes, fringes and two hats lay on one single point of their sheet and were smooth as plastic; on robes the felt was pulled long over the chest. Felt has no direction: all of it is laid from the side it looks to
    for n,m in b.M.items():
        k=n.split('_')[-1]
        if k not in BOLT: continue
        T=m['I'].reshape(-1,3).astype(int);U=m.get('TEXCOORD_0')
        if k!='Felt' and U is not None and (np.ptp(U.astype(float)[T],axis=1).max(1)<1e-5).mean()<.2: # it lies well, but for the places where it is pulled long and smooth (shoulders, under the arm): only those are laid anew
            P=m['POSITION'].astype(float);V=U.astype(float);f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);A=np.linalg.norm(f,axis=1);x,y=V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]];B=np.abs(x[:,0]*y[:,1]-x[:,1]*y[:,0]);l0=np.stack([np.linalg.norm(P[T[:,j]]-P[T[:,(j+1)%3]],axis=1)/np.maximum(np.linalg.norm(V[T[:,j]]-V[T[:,(j+1)%3]],axis=1),1e-6) for j in range(3)],1).max(1);md=np.median(l0);bad=(A>1e-7)&((B/np.maximum(A,1e-9)<.38/BOLT[k]**2)|(l0>2.6*md))
            if not bad.any(): continue
            a=np.where(bad,np.abs(f*[1,.9,1.15]).argmax(1),3);u,i=np.unique((T*4+a[:,None]).ravel(),return_inverse=True);old,ax=u//4,u%4
            for q in list(m):
                if isinstance(m[q],np.ndarray) and q!='I': m[q]=m[q][old]
            m['I']=i.ravel().astype(np.uint32);p=m['POSITION'].astype(float);w=np.stack([np.where(ax==0,p[:,2],p[:,0]),np.where(ax==1,p[:,2],-p[:,1])],1)/BOLT[k];m['TEXCOORD_0']=np.where((ax==3)[:,None],m['TEXCOORD_0'].astype(float),w).astype(np.float32);continue
        P=m['POSITION'].astype(float);f=np.abs(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]))*[1,.9,1.15];a=f.argmax(1);u,i=np.unique((T*3+a[:,None]).ravel(),return_inverse=True);old,ax=u//3,u%3
        for q in list(m):
            if isinstance(m[q],np.ndarray) and q!='I': m[q]=m[q][old]
        m['I']=i.ravel().astype(np.uint32);p=m['POSITION'].astype(float);m['TEXCOORD_0']=(np.stack([np.where(ax==0,p[:,2],p[:,0]),np.where(ax==1,p[:,2],-p[:,1])],1)/BOLT[k]).astype(np.float32)
def worn(b): # cloth that has been lived in: pale where it rubs (elbows, folds, the edge of cuff, collar and hem), dark where it never sees the light
    ss=lambda a,z,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(z-a),0,1))
    for n,m in b.M.items():
        if n.split('_')[-1] not in ('Felt','Linen','Tweed','Leather') or n.startswith(('lining','tie','band')): continue
        P=m['POSITION'].astype(float);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();T=k[m['I'].reshape(-1,3).astype(int)];T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,0]!=T[:,2])]
        if len(T)<60: continue
        E=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1);E,c=np.unique(E,axis=0,return_counts=True);z=len(u);A=coo_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(z,z)).tocsr();g=np.maximum(np.asarray(A.sum(1)).ravel(),1)
        f=np.cross(u[T[:,1]]-u[T[:,0]],u[T[:,2]]-u[T[:,0]]);N=np.zeros((z,3));[np.add.at(N,T[:,j],f) for j in range(3)];N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9)
        avg=lambda x:(A@x)/(g if x.ndim==1 else g[:,None]);l=avg(u)-u;s=.6*avg(np.linalg.norm(u-avg(u),axis=1))+.006;d=(l*N).sum(1)
        w=u;[w:=.5*w+.5*avg(w) for _ in range(6)];d=((w-u)*N).sum(1);rim=np.zeros(z);rim[E[c==1].ravel()]=1;d[rim>0]=0;d=.5*d+.5*avg(d) # against the same cloth ironed: what stands out and what lies in
        r=rim;[r:=np.maximum(r,.55*(A@r>0)*np.minimum(avg(r)*3,1)) for _ in range(1)]
        k_=(1+.24*ss(.004,.022,-d)-.34*ss(.003,.022,d)+.20*np.clip(r,0,1))[k][:,None];C=m['COLOR_0'];q=1 if C.dtype==np.float32 else np.iinfo(C.dtype).max;v=np.clip(C[:,:3].astype(float)/q*k_,0,1);C=C.copy();C[:,:3]=(v*q).astype(C.dtype);m['COLOR_0']=C
GRAIN=.5 # studs of the fine grain (cloth_grain) on one sheet
def grain(b): # faces and hands: each corner lies on the sheet as seen from the side it looks to; what looks to another side has corners of its own
    for n,m in b.M.items():
        if not n.endswith('_Skin'): continue
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);f=np.abs(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]))*[1,.9,1.15];a=f.argmax(1);u,i=np.unique((T*3+a[:,None]).ravel(),return_inverse=True);old,ax=u//3,u%3
        for k in list(m):
            if isinstance(m[k],np.ndarray) and k!='I': m[k]=m[k][old]
        m['I']=i.ravel().astype(np.uint32);p=m['POSITION'].astype(float);m['TEXCOORD_0']=(np.stack([np.where(ax==0,p[:,2],p[:,0]),np.where(ax==1,p[:,2],-p[:,1])],1)/GRAIN).astype(np.float32)
def strands(b):
    nk=b.B['Neck'][1];S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);S=S[S[:,1]>nk+.1];mid=(S.max(0)+S.min(0))/2;R=np.random.default_rng(3)
    for n,m in b.M.items():
        if not n.endswith('_Hair'): continue
        apart(m,mid)
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(3),axis=0,return_inverse=True);k=k.ravel();E=np.concatenate([k[T[:,[0,1]]],k[T[:,[1,2]]]]);c,L=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(u),len(u))),directed=False);L=L[k];UV=np.zeros((len(P),2));order=np.argsort(L,kind='stable');cut=np.flatnonzero(np.diff(L[order]))+1
        tile=TILE*(.62 if n.startswith(('brow','tash')) else .8 if n.startswith('beard') else 1)
        for q in np.split(order,cut):
            p=P[q];o=p.mean(0);d=p-o
            if len(q)<4: continue
            w,A=np.linalg.eigh(d.T@d/len(q));a=A[:,2]
            if w[2]>3.2*w[1] and w[2]<.03: # one lock: along its own length, root above
                if a[1]>0: a=-a
                v=d@a;x=d@A[:,1]+.55*(d@A[:,0]);j=R.uniform(0,1,2)
            else: # a whole head of hair in one piece: from the crown downwards, round the head
                e=p-mid;t=np.arctan2(e[:,0],-e[:,2]);v=np.where(e[:,1]>.05,np.arctan2(np.hypot(e[:,0],e[:,2]),np.maximum(e[:,1],1e-3))*.45,np.pi/2*.45-e[:,1]+.02);h=np.hypot(e[:,0],e[:,2]);side=m['_side'][q];x=np.where(side,np.where(e[:,1]>0,np.linalg.norm(e,axis=1),h),t*.42);j=(0,0) # and outwards: the side of a lock stands straight up from the head
            UV[q]=np.stack([x/tile+j[0],v/tile+j[1]],1)
        m.pop('_side',None);t=m['TEXCOORD_0'];m['TEXCOORD_0']=UV.astype(np.float32) if t.dtype!=np.float32 else UV.astype(np.float32)
