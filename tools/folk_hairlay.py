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
BOLT={'Felt':.60,'Linen':.55,'Tweed':1.08,'Knit':.93,'Leather':1.55} # studs of cloth on one sheet
FINER={'Linen':2.4,'Tweed':1.5} # what came with a picture already: thread size too. Linen read as popcorn knit from close by (2 Jan); the sheets themselves are less deep since then
def weave(b): # cuffs, sashes, fringes and two hats lay on one single point of their sheet and were smooth as plastic; on robes the felt was pulled long over the chest. Felt has no direction: all of it is laid from the side it looks to
    done=set()
    for n,m in b.M.items():
        k=n.split('_')[-1]
        if k not in BOLT: continue
        T=m['I'].reshape(-1,3).astype(int);U=m.get('TEXCOORD_0')
        if k in FINER and U is not None and n not in done: U=m['TEXCOORD_0']=(U.astype(float)*FINER[k]).astype(np.float32);done.add(n)
        if k!='Felt' and U is not None and (np.ptp(U.astype(float)[T],axis=1).max(1)<1e-5).mean()<.2: # it lies well, but for the places where it is pulled long and smooth (shoulders, under the arm): only those are laid anew
            P=m['POSITION'].astype(float);V=U.astype(float);f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);A=np.linalg.norm(f,axis=1);x,y=V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]];B=np.abs(x[:,0]*y[:,1]-x[:,1]*y[:,0]);l0=np.stack([np.linalg.norm(P[T[:,j]]-P[T[:,(j+1)%3]],axis=1)/np.maximum(np.linalg.norm(V[T[:,j]]-V[T[:,(j+1)%3]],axis=1),1e-6) for j in range(3)],1).max(1);md=np.median(l0);bad=(A>1e-7)&((B/np.maximum(A,1e-9)<.38/BOLT[k]**2)|(l0>2.6*md))
            if not bad.any(): continue
            a=np.where(bad,np.abs(f*[1,.9,1.15]).argmax(1),3);u,i=np.unique((T*4+a[:,None]).ravel(),return_inverse=True);old,ax=u//4,u%4
            for q in list(m):
                if isinstance(m[q],np.ndarray) and q!='I': m[q]=m[q][old]
            m['I']=i.ravel().astype(np.uint32);p=m['POSITION'].astype(float);w=np.stack([np.where(ax==0,p[:,2],p[:,0]),np.where(ax==1,p[:,2],-p[:,1])],1)/BOLT[k];m['TEXCOORD_0']=np.where((ax==3)[:,None],m['TEXCOORD_0'].astype(float),w).astype(np.float32);continue
        P=m['POSITION'].astype(float);a=sides(P,T);u,i=np.unique((T*3+a[:,None]).ravel(),return_inverse=True);old,ax=u//3,u%3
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
def over_scarf(b): # long hair falls over a scarf: what of the scarf came out through it in the nape goes away. 1 Jan
    from scipy.spatial import cKDTree
    H=[m['POSITION'] for n,m in b.M.items() if n.startswith('hair') and n.endswith('_Hair')]
    if not H: return
    nk=b.B['Neck'];H=np.concatenate(H).astype(float);H=H[H[:,2]>nk[2]-.05]
    for n,m in b.M.items():
        if not n.startswith('scarf'): continue
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);c=P[T].mean(1)
        if (H[:,1]<c[c[:,2]>nk[2]][:,1].min()-.15).sum()<60: continue # short hair ends above it
        q=lambda p:np.stack([np.arctan2(p[:,0],p[:,2]-nk[2])*.45,p[:,1]],1);r=lambda p:np.hypot(p[:,0],p[:,2]-nk[2]);d,i=cKDTree(q(H)).query(q(c),k=14);R=np.where(d<.07,r(H)[i],0).max(1);m['I']=T[~((c[:,2]>nk[2])&(R>r(c)-.12)&((d<.07).sum(1)>=5))].ravel().astype(np.uint32)
def weld(b): # corners that are the same in everything are one corner: less to load and to move
    for n,m in b.M.items():
        A=[k for k in m if isinstance(m[k],np.ndarray) and k!='I'];Z=[]
        for k in A: v=m[k].astype(float);Z.append(np.round(v,{'POSITION':4,'NORMAL':2,'TEXCOORD_0':4}.get(k,3)) if m[k].dtype==np.float32 else np.round(v/2) if k=='COLOR_0' and m[k].dtype==np.uint8 else v)
        _,i,j=np.unique(np.concatenate(Z,1),axis=0,return_index=True,return_inverse=True);j=j.ravel()
        if len(i)==len(j): continue
        o=np.argsort(i);r=np.empty(len(o),int);r[o]=np.arange(len(o))
        for k in A: m[k]=m[k][i[o]]
        m['I']=r[j[m['I'].astype(int)]].astype(np.uint32)
def hang(b,n,P,N): # a piece with both arms down at the sides, as people stand; and the way back for its light directions
    m=b.M[n];W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);turn=[]
    for S in 'RL':
        s,e=b.B['UpperArm'+S],b.B['LowerArm'+S];v=(e-s)[:2];a=np.arctan2(v[0],-v[1]);w=np.sign(v[0])*.10-a;R=np.array([[np.cos(w),-np.sin(w),0],[np.sin(w),np.cos(w),0],[0,0,1]]);ix=[z for z,x in enumerate(b.names) if x.endswith(S) and x.startswith(('UpperArm','LowerArm','Hand','Finger','Thumb','Index','Middle','Ring','Pinky','Grip'))]
        k=(W*np.isin(m['JOINTS_0'],ix)).sum(1)[:,None];P=P*(1-k)+((P-s)@R.T+s)*k;N=N*(1-k)+(N@R.T)*k;N=N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);turn.append((k,w))
    def home(N,old): # turned back by as much as it was turned
        for (k,w) in turn:
            a=-w*k[old,0];c,s=np.cos(a),np.sin(a);N=np.stack([N[:,0]*c-N[:,1]*s,N[:,0]*s+N[:,1]*c,N[:,2]],1)
        return N
    return P,N,home
def facing(b): # in folds, under the arms above all, the cloth had light directions that looked the wrong way: a back shone as if the lamp stood behind it. Every corner looks where its cloth looks when the arms hang. 31 Dec
    for n,m in b.M.items():
        if n.split('_')[-1] not in ('Felt','Linen','Tweed','Knit','Leather','Straw','Skin'): continue
        P0=m['POSITION'].astype(float);g=1 if m['NORMAL'].dtype==np.float32 else np.iinfo(m['NORMAL'].dtype).max;N0=m['NORMAL'][:,:3].astype(float)/g;P,N,home=hang(b,n,P0,N0);T=m['I'].reshape(-1,3).astype(int);f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);a=np.linalg.norm(f,axis=1);f1=f/np.maximum(a[:,None],1e-12);u,w=np.unique(P0.round(4),axis=0,return_inverse=True);w=w.ravel()
        G=np.zeros((len(u),3));[np.add.at(G,w[T[:,j]],f) for j in range(3)];G/=np.maximum(np.linalg.norm(G,axis=1,keepdims=True),1e-12);bad=(N*G[w]).sum(1)<.8;N=np.where(bad[:,None],G[w],N) # what all the cloth round it does
        d=(N[T]*f1[:,None]).sum(2);c=(d<.20)&(a[:,None]>1e-9)
        if not (c.any() or bad.any()): continue
        t,j=np.where(c);o=len(P);new=T[t,j];old=np.concatenate([np.arange(o),new])
        for q in list(m):
            if isinstance(m[q],np.ndarray) and q!='I': m[q]=np.concatenate([m[q],m[q][new]])
        z=f1[t]*.75+.25*N[new];N=np.concatenate([N,z/np.maximum(np.linalg.norm(z,axis=1,keepdims=True),1e-9)]);T=T.copy();T[t,j]=o+np.arange(len(new));m['I']=T.ravel().astype(np.uint32);ch=np.concatenate([bad,np.ones(len(new),bool)]);B=home(N,old);B=np.where(ch[:,None],B,N0[old]);K=m['NORMAL'].copy();K[:,:3]=B if g==1 else np.round(B*g);m['NORMAL']=K
HOLLOW={'Skin':.30,'Hair':.42,'Eyes':0,'Metal':.3} # how much darker the deepest hollow is; cloth .62
def hollows(b): # most lamps in the game throw no shadow and shine through a body: a fold deep under the arm glowed gold. How shut in every spot is (forty ways out, half a stud far) is painted in once and for all: with the arms out, as the body is built, and with the arms hanging, as he stands. 31 Dec
    names=[n for n in b.M if not n.startswith(('staff','crystal'))];C=.045;P0={n:b.M[n]['POSITION'].astype(float) for n in names};N0={n:b.M[n]['NORMAL'][:,:3].astype(float)/(1 if b.M[n]['NORMAL'].dtype==np.float32 else np.iinfo(b.M[n]['NORMAL'].dtype).max) for n in names}
    g=np.arange(40)+.5;ph=np.arccos(1-2*g/40);th=np.pi*(1+5**.5)*g;D=np.stack([np.cos(th)*np.sin(ph),np.cos(ph),np.sin(th)*np.sin(ph)],1)
    def shut(P,N):
        lo=np.min([p.min(0) for p in P.values()],0)-.2;sz=(np.ceil((np.max([p.max(0) for p in P.values()],0)+.2-lo)/C)).astype(int)
        def fill(ns):
            O=np.zeros(sz,bool)
            for n in ns:
                p=P[n];T=b.M[n]['I'].reshape(-1,3).astype(int);a,c,d=p[T[:,0]],p[T[:,1]],p[T[:,2]];L=np.maximum(np.linalg.norm(c-a,axis=1),np.linalg.norm(d-a,axis=1))
                for k in (1,3,6):
                    s=(L<=C*1.2) if k==1 else (L>C*1.2)&(L<=C*4) if k==3 else L>C*4
                    if not s.any(): continue
                    for x in range(k+1):
                        for y in range(k+1-x): q=a[s]+(c[s]-a[s])*x/k+(d[s]-a[s])*y/k;v=((q-lo)/C).astype(int);O[v[:,0],v[:,1],v[:,2]]=True
            return O
        al=fill(names);nohat=fill([n for n in names if not n.startswith(('hat','band'))]);R={}
        for n in names:
            kd=n.split('_')[-1]
            if not HOLLOW.get(kd,.72): continue
            O=nohat if kd in('Skin','Hair') else al;S=P[n]+N[n]*C*1.6;occ=np.zeros(len(S));tot=np.zeros(len(S))
            for d in D:
                c=np.clip(N[n]@d,0,1);tot+=c;free=c>.05;hit=np.zeros(len(S))
                for st in (.06,.10,.15,.21,.28,.36,.46,.58):
                    v=np.clip(((S+d*st-lo)/C).astype(int),0,sz-1);h=O[v[:,0],v[:,1],v[:,2]]&free&(hit==0);hit[h]=1-.55*st/.58
                occ+=c*hit
            R[n]=np.clip((occ/np.maximum(tot,1e-6)-.16)/.58,0,1)
        return R
    A=shut(P0,N0);P1,N1={},{}
    for n in names: P1[n],N1[n],_=hang(b,n,P0[n],N0[n])
    Z=shut(P1,N1)
    for n in A:
        m=b.M[n];kd=n.split('_')[-1];dark=HOLLOW.get(kd,.72);o=.45*A[n]+.55*Z[n] if n.startswith(('head','hair','eyes','brow','beard','locks')) else np.maximum(.5*(A[n]+Z[n]),.92*Z[n])
        if kd not in('Skin','Hair','Eyes','Metal') and not n.startswith(('cloak','lining','shawl','scarf')): # the web of the armpit, whatever the arm does
            W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);ar=(W*np.isin(m['JOINTS_0'],[z for z,x in enumerate(b.names) if x.startswith(('UpperArm','LowerArm','Hand','Finger','Thumb','Index','Middle','Ring','Pinky','Grip'))])).sum(1);y=np.clip((b.B['UpperArmR'][1]-.06-P0[n][:,1])/.16,0,1);o=np.maximum(o,np.clip(5.5*ar*(1-ar),0,1)*y*1.22)
        u,k=np.unique(P0[n].round(4),axis=0,return_inverse=True);k=k.ravel();w=np.zeros(len(u));np.add.at(w,k,o);w/=np.bincount(k);T=k[m['I'].reshape(-1,3).astype(int)];E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);E=np.concatenate([E,E[:,::-1]]);c=np.maximum(np.bincount(E[:,0],minlength=len(u)),1)
        for _ in range(3): w=.5*w+.5*np.bincount(E[:,0],weights=w[E[:,1]],minlength=len(u))/c
        o=w[k][:,None];K=m['COLOR_0'];q=1 if K.dtype==np.float32 else np.iinfo(K.dtype).max;f=1-dark*o*(np.array([.72,1.05,1.1]) if kd=='Skin' else 1);K=K.copy();K[:,:3]=(np.clip(K[:,:3].astype(float)/q*f,0,1)*q).astype(K.dtype);m['COLOR_0']=K
GRAIN=.5 # studs of the fine grain (cloth_grain) on one sheet
def sides(P,T): # from which side each triangle is laid on its sheet. Chosen one by one the borders ran in zigzag, and every border doubles its corners: now neighbours agree, and only what would be pulled long goes its own way. 1 Jan
    f=np.abs(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]));own=f*[1,.9,1.15];n=f/np.maximum(np.linalg.norm(f,axis=1,keepdims=True),1e-12);_,k=np.unique(P.round(4),axis=0,return_inverse=True);K=k.ravel()[T];z=K.max()+1;s=own.copy()
    spread=lambda q:np.stack([sum(np.bincount(K[:,j],weights=q[:,c],minlength=z) for j in range(3)) for c in range(3)],1)
    for _ in range(5): v=spread(s);v/=np.maximum(v.sum(1,keepdims=True),1e-12);s=v[K].mean(1)*own.sum(1,keepdims=True)
    a=s.argmax(1);fix=lambda a:np.where(n[np.arange(len(a)),a]<.42,own.argmax(1),a);a=fix(a)
    for _ in range(6): v=spread(np.eye(3)[a]);a=fix((v[K].sum(1)-2*np.eye(3)[a]+.01*n).argmax(1))
    return a
def grain(b): # faces and hands: each corner lies on the sheet as seen from the side it looks to; what looks to another side has corners of its own
    for n,m in b.M.items():
        if not n.endswith('_Skin'): continue
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);a=sides(P,T);u,i=np.unique((T*3+a[:,None]).ravel(),return_inverse=True);old,ax=u//3,u%3
        for k in list(m):
            if isinstance(m[k],np.ndarray) and k!='I': m[k]=m[k][old]
        m['I']=i.ravel().astype(np.uint32);p=m['POSITION'].astype(float);m['TEXCOORD_0']=(np.stack([np.where(ax==0,p[:,2],p[:,0]),np.where(ax==1,p[:,2],-p[:,1])],1)/GRAIN).astype(np.float32)
def strands(b):
    nk=b.B['Neck'][1];S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);S=S[S[:,1]>nk+.1];mid=(S.max(0)+S.min(0))/2;R=np.random.default_rng(3)
    for n,m in b.M.items():
        if not n.endswith('_Hair'): continue
        apart(m,mid)
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(3),axis=0,return_inverse=True);k=k.ravel();E=np.concatenate([k[T[:,[0,1]]],k[T[:,[1,2]]]]);c,L=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(u),len(u))),directed=False);L=L[k];UV=np.zeros((len(P),2));order=np.argsort(L,kind='stable');cut=np.flatnonzero(np.diff(L[order]))+1
        tile=TILE*(.62 if n.startswith(('brow','tash')) else .62 if n.startswith('beardlong') else .8 if n.startswith('beard') else 1)
        for q in np.split(order,cut):
            p=P[q];o=p.mean(0);d=p-o
            if len(q)<4: continue
            w,A=np.linalg.eigh(d.T@d/len(q));a=A[:,2]
            if n.startswith('beardlong'): # a long lock that bends: the grain follows its bends (laid straight it ran across them, like bark)
                y=d[:,1];g=min(5,max(1,len(np.unique(y.round(2)))//3));s_=max(y.std(),1e-3);cx,cz=(np.polyval(np.polyfit(y/s_,d[:,c_],g),y/s_) for c_ in(0,2));j=R.uniform(0,1,2);UV[q]=np.stack([((d[:,0]-cx)+.55*(d[:,2]-cz))/tile+j[0],-y/tile+j[1]],1);continue
            if w[2]>3.2*w[1] and w[2]<.03: # one lock: along its own length, root above
                if a[1]>0: a=-a
                v=d@a;x=d@A[:,1]+.55*(d@A[:,0]);j=R.uniform(0,1,2)
            else: # a whole head of hair in one piece: from the crown downwards, round the head
                e=p-mid;t=np.arctan2(e[:,0],-e[:,2]);v=np.where(e[:,1]>.05,np.arctan2(np.hypot(e[:,0],e[:,2]),np.maximum(e[:,1],1e-3))*.45,np.pi/2*.45-e[:,1]+.02);h=np.hypot(e[:,0],e[:,2]);side=m['_side'][q];x=np.where(side,np.where(e[:,1]>0,np.linalg.norm(e,axis=1),h),t*.42);j=(0,0) # and outwards: the side of a lock stands straight up from the head
            UV[q]=np.stack([x/tile+j[0],v/tile+j[1]],1)
        m.pop('_side',None);t=m['TEXCOORD_0'];m['TEXCOORD_0']=UV.astype(np.float32) if t.dtype!=np.float32 else UV.astype(np.float32)
