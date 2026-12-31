"""Clothes that lay in one another. A shirt with short sleeves had long ones laid over it, a shirt hung out of its dungarees, the lining of a neckline came out in black flaps. Now the long sleeve comes out from under the hem
of the shirt: what of it lay in the shoulder is cut away, the hem lies on it and goes where it goes. Used by tools/folk_lean.py. Owner: characters."""
import numpy as np
def full(m,n):
    from folk_lean import u8
    W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);F=np.zeros((len(W),n));[np.add.at(F,(np.arange(len(W)),m['JOINTS_0'][:,z].astype(int)),W[:,z]) for z in range(4)];return F
def back(m,F,q):
    from folk_lean import u8
    o=np.argsort(-F[q],1)[:,:4];v=np.take_along_axis(F[q],o,1);v/=np.maximum(v.sum(1,keepdims=True),1e-9);h=u8(m['WEIGHTS_0'])
    if h>1: v=np.round(v*h);v[:,0]+=h-v.sum(1)
    m['WEIGHTS_0'][q]=v.astype(m['WEIGHTS_0'].dtype);m['JOINTS_0'][q]=o.astype(m['JOINTS_0'].dtype)
def edge(m): # corners on an open edge
    P=m['POSITION'].astype(float);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();T=k[m['I'].reshape(-1,3).astype(int)];e=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1);e=e[e[:,0]!=e[:,1]];q,n=np.unique(e,axis=0,return_counts=True);o=np.zeros(len(u),bool);o[q[n==1].ravel()]=True;return o[k]
def near(P,S,n=1): # nearest corners of S, in pieces
    r=np.zeros((len(P),n),int);d=np.zeros((len(P),n))
    for a in range(0,len(P),400):
        x=((P[a:a+400,None]-S[None])**2).sum(2);i=np.argpartition(x,n-1,1)[:,:n];r[a:a+400]=i;d[a:a+400]=np.take_along_axis(x,i,1)
    return r,np.sqrt(d)
def cover(b,low,top,reach,keep,ask=None,down=0): # what lies under (or in) the other cloth and faces the same way is cut away, but for a hand's breadth along the seam
    from folk_lean import u8
    P=low['POSITION'].astype(float);S=top['POSITION'].astype(float);N=top['NORMAL'][:,:3].astype(float)/u8(top['NORMAL']);M=low['NORMAL'][:,:3].astype(float)/u8(low['NORMAL'])
    q=(P>S.min(0)-reach).all(1)&(P<S.max(0)+reach).all(1)
    if ask is not None: q&=ask(P)
    q=np.where(q)[0]
    if not len(q): return 0
    i,d=near(P[q],S,8);face=(N[i]*M[q][:,None]).sum(2).mean(1);eg=edge(top);rim=S[eg];r=near(P[q],rim)[1][:,0] if len(rim) else np.full(len(q),9.);in_=~eg[i[np.arange(len(q)),d.argmin(1)]] # beyond the hem the nearest is the hem itself: that is not under it
    def below(p): # the upper cloth lies straight above this spot, not beside it
        i,d=near(p,S,6);w=1/(d+.004);w/=w.sum(1,keepdims=True);n=(N[i]*w[...,None]).sum(1);n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9);v=p-(S[i]*w[...,None]).sum(1);return np.linalg.norm(v-(v*n).sum(1)[:,None]*n,axis=1)<.045
    if down: in_&=below(P[q])&below(P[q]-[0,down,0])&below(P[q]-[0,down*.5,0])
    dead=np.zeros(len(P),bool);dead[q[(d.min(1)<reach)&(face>.25)&(r>keep)&in_]]=True;T=low['I'].reshape(-1,3);low['I']=T[~dead[T].all(1)].ravel().astype(np.uint32);return int(dead.sum())
def hem(b,top,low,lift,band): # the open edge of the upper cloth round the arm lies on the lower cloth, evenly, and moves with it
    from folk_lean import u8,ss
    S=top['POSITION'].astype(float);P=low['POSITION'].astype(float);M=low['NORMAL'][:,:3].astype(float)/u8(low['NORMAL']);sh=b.B['UpperArmR'];A=[i for i,x in enumerate(b.names) if x.startswith(('UpperArm','LowerArm'))];arm=full(top,len(b.names))[:,A].sum(1);e=edge(top)&(np.abs(S[:,0])>sh[0]*.72)&(S[:,1]>b.B['LowerArmR'][1])&(arm>.6)
    if not e.any(): return
    r=near(S,S[e])[1][:,0];q=np.where((r<band)&(arm>.3))[0];i,d=near(S[q],P,16);w=np.exp(-d**2/(2*.04**2))+1e-9;w/=w.sum(1,keepdims=True);n=(M[i]*w[...,None]).sum(1);n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9);s=((S[q]-(P[i]*w[...,None]).sum(1))*n).sum(1);g=1-ss(band*.35,band,r[q])
    mv=np.clip(lift-s,-.02,.08)*g*(d.min(1)<.12);j,d2=near(S[q],S[q],min(24,len(q)));v=np.exp(-d2**2/(2*.035**2));mv=(mv[j]*v).sum(1)/v.sum(1);S[q]+=n*mv[:,None];top['POSITION'][:]=S.astype(top['POSITION'].dtype)
    F=full(top,len(b.names));G=full(low,len(b.names));F[q]=F[q]*(1-g[:,None])+(G[i]*w[...,None]).sum(1)*g[:,None];back(top,F,q)
def bib(b): # the skin of the neck stopped above some necklines, and the game draws a cloth from one side only: one looked through him at the sky. The skin goes on down, under the cloth
    from folk_lean import u8
    nk=b.B['Neck']
    for name,m in b.M.items():
        if not name.endswith('_Skin') or name.startswith('fine'): continue
        P=m['POSITION'].astype(float);N=m['NORMAL'][:,:3].astype(float)/u8(m['NORMAL']);T=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);t3=np.concatenate([T[:,2],T[:,0],T[:,1]]);h=np.sort(k[E],1);_,ix,n=np.unique(h,axis=0,return_inverse=True,return_counts=True);one=(n[ix.ravel()]==1)&(h[:,0]!=h[:,1])
        mid=(P[E[:,0]]+P[E[:,1]])/2;q=one&(np.abs(mid[:,0])<.5)&(mid[:,1]<nk[1]+.03)&(mid[:,1]>nk[1]-.55)&(P[t3][:,1]>mid[:,1]);e=E[q]
        if len(e)<4: continue
        v=np.unique(e);at=np.full(len(P),-1);at[v]=np.arange(len(v));ku,ki=np.unique(k[v],return_inverse=True);ki=ki.ravel();nn=np.zeros((len(ku),3));np.add.at(nn,ki,N[v]);nn=(nn/np.maximum(np.linalg.norm(nn,axis=1,keepdims=True),1e-9))[ki]
        d=np.array([0,-1.,0])-nn*(-nn[:,1:2]);d/=np.maximum(np.linalg.norm(d,axis=1,keepdims=True),1e-9);new=[P[v]+d*.07-nn*.004,P[v]+d*.17-nn*.022];o=len(P);c=len(v)
        for a in list(m):
            if isinstance(m[a],np.ndarray) and a!='I': m[a]=np.concatenate([m[a],m[a][v],m[a][v]])
        m['POSITION'][o:]=np.concatenate(new).astype(m['POSITION'].dtype);a,z=e[:,0],e[:,1];A,Z=at[a]+o,at[z]+o
        m['I']=np.concatenate([T.ravel(),np.stack([z,a,A,z,A,Z],1).ravel(),np.stack([Z,A,A+c,Z,A+c,Z+c],1).ravel()]).astype(np.uint32)
def cloth(b):
    from folk_lean import u8
    if 'tunic_Linen' in b.M: bib(b)
    sl,body=b.M.get('sleeve_Linen'),b.M.get('shirt_Linen')
    if sl is None or body is None: return
    hem(b,body,sl,.012,.12);cover(b,sl,body,.12,.11)
    g=u8(body['COLOR_0']);c=body['COLOR_0'][:,:3].astype(float)/g;l=c@[.2126,.7152,.0722];md=np.median(l);k=np.clip((md*.97-l)/(md*.35),0,1)[:,None];c=c+k*(np.median(c,0)*(.90+.10*l[:,None]/md)-c);body['COLOR_0'][:,:3]=(c if g==1 else np.round(np.clip(c,0,1)*g)).astype(body['COLOR_0'].dtype) # what lay under the sleeve was painted as black as a cellar
def crown(b): # the forehead of whoever wears a hat came out through the felt
    H=[m['POSITION'].astype(float) for n,m in b.M.items() if n.startswith(('hat_Felt','hat_Straw'))]
    if not H: return
    H=np.concatenate(H);e=b.B['EyeR'];S=np.concatenate([m['POSITION'].astype(float) for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]);S=S[S[:,1]>e[1]+.10];c=(S.max(0)+S.min(0))/2;ang=lambda p:np.arctan2(p[:,0]-c[0],p[:,2]-c[2]);rad=lambda p:np.hypot(p[:,0]-c[0],p[:,2]-c[2]);ha,hr=ang(H),rad(H)
    for n,m in b.M.items():
        if not (n.startswith('head') and n.endswith('_Skin')): continue
        P=m['POSITION'].astype(float);q=np.where(P[:,1]>e[1]+.10)[0]
        if not len(q): continue
        a,r=ang(P[q]),rad(P[q]);mv=np.zeros(len(q))
        for i in range(len(q)): # the felt at this height, on this side
            d=np.abs(np.angle(np.exp(1j*(ha-a[i]))));w=(d<.22)&(np.abs(H[:,1]-P[q[i],1])<.05)
            if w.any(): mv[i]=max(0,r[i]-(hr[w].min()-.03))
        k=np.minimum(mv,.12)/np.maximum(r,1e-6);P[q,0]-=(P[q,0]-c[0])*k;P[q,2]-=(P[q,2]-c[2])*k;m['POSITION'][:]=P.astype(m['POSITION'].dtype)
