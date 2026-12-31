"""Clothes that lay in one another. A shirt with short sleeves had long ones laid over it, a shirt hung out of its dungarees, the lining of a neckline came out in black flaps. Now the long sleeve comes out from under the hem
of the shirt: what of it lay in the shoulder is cut away, the hem lies on it and goes where it goes. Used by tools/folk_lean.py. Owner: characters."""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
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
def cover(b,low,top,reach,keep,ask=None,down=0,side=0): # what lies under (or in) the other cloth and faces the same way is cut away, but for a hand's breadth along the seam
    from folk_lean import u8
    P=low['POSITION'].astype(float);S=top['POSITION'].astype(float);N=top['NORMAL'][:,:3].astype(float)/u8(top['NORMAL']);M=low['NORMAL'][:,:3].astype(float)/u8(low['NORMAL'])
    q=(P>S.min(0)-reach).all(1)&(P<S.max(0)+reach).all(1)
    if ask is not None: q&=ask(P)
    q=np.where(q)[0]
    if not len(q): return 0
    i,d=near(P[q],S,8);face=(N[i]*M[q][:,None]).sum(2).mean(1);eg=edge(top);rim=S[eg];r=near(P[q],rim)[1][:,0] if len(rim) else np.full(len(q),9.);in_=~eg[i[np.arange(len(q)),d.argmin(1)]] # beyond the hem the nearest is the hem itself: that is not under it
    def below(p): # the upper cloth lies straight above this spot, not beside it
        i,d=near(p,S,6);w=1/(d+.004);w/=w.sum(1,keepdims=True);n=(N[i]*w[...,None]).sum(1);n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9);v=p-(S[i]*w[...,None]).sum(1);return np.linalg.norm(v-(v*n).sum(1)[:,None]*n,axis=1)<.045
    if side: in_&=below(P[q]-[side,0,0])&below(P[q]+[side,0,0])&below(P[q]-[side*.5,0,0])&below(P[q]+[side*.5,0,0]) # what swings out at the side must have cloth behind it
    if down: in_&=below(P[q])&below(P[q]-[0,down,0])&below(P[q]-[0,down*.5,0])
    dead=np.zeros(len(P),bool);dead[q[(d.min(1)<reach)&(face>.25)&(r>keep)&in_]]=True;T=low['I'].reshape(-1,3);low['I']=T[~dead[T].all(1)].ravel().astype(np.uint32);return int(dead.sum())
def hem(b,top,low,lift,band): # the open edge of the upper cloth round the arm lies on the lower cloth, evenly, and moves with it
    from folk_lean import u8,ss
    S=top['POSITION'].astype(float);P=low['POSITION'].astype(float);M=low['NORMAL'][:,:3].astype(float)/u8(low['NORMAL']);sh=b.B['UpperArmR'];A=[i for i,x in enumerate(b.names) if x.startswith(('UpperArm','LowerArm'))];arm=full(top,len(b.names))[:,A].sum(1);e=edge(top)&(np.abs(S[:,0])>sh[0]*.72)&(S[:,1]>b.B['LowerArmR'][1])&(arm>.6)
    if not e.any(): return
    r=near(S,S[e])[1][:,0];q=np.where((r<band)&(arm>.3))[0];i,d=near(S[q],P,16);w=np.exp(-d**2/(2*.04**2))+1e-9;w/=w.sum(1,keepdims=True);n=(M[i]*w[...,None]).sum(1);n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9);s=((S[q]-(P[i]*w[...,None]).sum(1))*n).sum(1);g=1-ss(band*.35,band,r[q])
    mv=np.clip(lift-s,-.02,.08)*g*(d.min(1)<.12);j,d2=near(S[q],S[q],min(24,len(q)));v=np.exp(-d2**2/(2*.035**2));mv=(mv[j]*v).sum(1)/v.sum(1);S[q]+=n*mv[:,None];top['POSITION'][:]=S.astype(top['POSITION'].dtype)
    F=full(top,len(b.names));G=full(low,len(b.names));F[q]=F[q]*(1-g[:,None])+(G[i]*w[...,None]).sum(1)*g[:,None];back(top,F,q)
def stub(b,body): # how low the short sleeve of a blouse comes
    P=body['POSITION'].astype(float);q=edge(body)&(np.abs(P[:,0])>b.B['UpperArmR'][0]*.7)&(P[:,1]>b.B['LowerArmR'][1]+.1);return float(np.median(P[q,1])) if q.any() else b.B['UpperArmR'][1]-.3
def tape(b,body,sl,y): # where sleeve and blouse meet a tape is sewn on, gathered a little: the seam under it nobody sees
    from folk_lean import u8
    g=u8(body['COLOR_0']);col=np.median(body['COLOR_0'][:,:3].astype(float)/g,0);A=np.concatenate([body['POSITION'],sl['POSITION']]).astype(float);G=full(body,len(b.names));BP=body['POSITION'].astype(float);V=[];I=[];C=[];W=[]
    for s in (1,-1):
        c=b.B['UpperArm'+('R' if s>0 else 'L')];e=b.B['LowerArm'+('R' if s>0 else 'L')];f=(c[1]-y)/(c[1]-e[1]);c=c+(e-c)*f;q=A[(np.abs(A[:,1]-y)<.05)&(np.hypot(A[:,0]-c[0],A[:,2]-c[2])<.34)&(A[:,0]*s>abs(c[0])-.26)];c=np.array([(q[:,0].max()+q[:,0].min())/2,y,(q[:,2].max()+q[:,2].min())/2])
        n=40;t=np.linspace(0,2*np.pi,n,endpoint=False);a=np.arctan2(q[:,2]-c[2],q[:,0]-c[0]);r=np.hypot(q[:,0]-c[0],q[:,2]-c[2]);R=np.array([np.percentile(r[np.abs(np.angle(np.exp(1j*(a-x))))<.22],78) if (np.abs(np.angle(np.exp(1j*(a-x))))<.22).sum()>2 else np.median(r) for x in t])
        for _ in range(4): R=(np.roll(R,1)+2*R+np.roll(R,-1))/4
        prof=[(-.050,-.030),(-.042,.012),(-.020,.020),(.0,.013),(.020,.020),(.042,.012),(.050,-.030)];o=sum(len(v) for v in V);k=len(prof) # a flat tape, drawn in along its middle
        for j,(h,d) in enumerate(prof): rr=R+d+.003*np.sin(t*13+j);V.append(np.stack([c[0]+rr*np.cos(t),np.full(n,y+h)+.004*np.sin(t*2),c[2]+rr*np.sin(t)],1));C.append(np.repeat((col*(.80 if j in(0,6) else .74 if j==3 else .92))[None],n,0)*(1+.06*np.sin(t*13))[:,None])
        for j in range(k-1):
            for z in range(n): p,u=o+j*n+z,o+j*n+(z+1)%n;I+=[[p,p+n,u],[u,p+n,u+n]]
    V=np.concatenate(V);I=np.array(I);cr=np.cross(V[I[:,1]]-V[I[:,0]],V[I[:,2]]-V[I[:,0]]);mid=V[I].mean(1);cx=np.where(mid[:,0]>0,b.B['UpperArmR'][0],-b.B['UpperArmR'][0]);out=mid-np.stack([cx,mid[:,1],0*cx],1)
    if (cr*out).sum()<0: I=I[:,::-1]
    i,d=near(V,BP,8);w=1/(d**2+1e-3);w/=w.sum(1,keepdims=True);F=(G[i]*w[...,None]).sum(1);F=F/F.sum(1,keepdims=True);b.add('tape_Linen','bodice_Linen',V,I,np.concatenate(C),{n:F[:,z] for z,n in enumerate(b.names) if F[:,z].max()>.01})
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
def soot(m,lo=.80,by=None): # where an arm hung when the body was made the cloth was painted black: it walked about with him as a dirty hole
    from folk_lean import u8
    g=u8(m['COLOR_0']);c=m['COLOR_0'][:,:3].astype(float)/g;l=c@[.2126,.7152,.0722];md=np.median(l);hue=np.median(c,0);k=np.clip((md*lo-l)/(md*lo*.45),0,1)[:,None];c=c+k*(hue*(lo*.92+.16*l[:,None]/max(md,1e-6))-c);m['COLOR_0'][:,:3]=(c if g==1 else np.round(np.clip(c,0,1)*g)).astype(m['COLOR_0'].dtype)
def scraps(b): # bits of sleeve that stayed on the hip where the arm had hung: they walked about with it as dirty patches
    n_=0
    for n,m in b.M.items():
        if not n.startswith(('sleeve_','cuff')): continue
        A=[i for i,x in enumerate(b.names) if x.startswith(('UpperArm','LowerArm','Hand','Finger'))];a=full(m,len(b.names))[:,A].sum(1);P=m['POSITION'];bad=(a<.35)&(P[:,1]<b.B['UpperArmR'][1]-.35);T=m['I'].reshape(-1,3);k=~bad[T].any(1);n_+=int((~k).sum());m['I']=T[k].ravel().astype(np.uint32)
    return n_
def cloth(b):
    from folk_lean import u8
    scraps(b);ironed(b)
    if 'tunic_Linen' in b.M: bib(b)
    if 'dungaree_Linen' in b.M: soot(b.M['dungaree_Linen'])
    for n in [q for q in b.M if q.startswith('scarf')]: soot(b.M[n],.86) # a hand had lain on it: a black stain on every scarf
    for n in ('suit_Tweed','tunic_Linen','jumper_Knit','waist_Tweed','costume_Tweed','breeches_Tweed','trousers_Tweed','trousers_Wool'):
        if n in b.M: soot(b.M[n],.82 if n.startswith("jumper") and any(q.startswith("apron") for q in b.M) else .62)
    sl,body=b.M.get('sleeve_Linen'),b.M.get('shirt_Linen') or b.M.get('bodice_Linen');blouse='shirt_Linen' not in b.M
    if sl is None or body is None: return
    hem(b,body,sl,.012,.12)
    if blouse:
        y=stub(b,body);T=sl['I'].reshape(-1,3);sl['I']=T[~(sl['POSITION'][:,1]>y+.012)[T].any(1)].ravel().astype(np.uint32);tape(b,body,sl,y)
        for n,m in b.M.items(): # the skin of the neck came through the blouse in pink spots
            if n.endswith('_Skin') and not n.startswith('fine'): cover(b,m,body,.10,.05,lambda P:P[:,1]<b.B['Neck'][1]-.06)
    else: cover(b,sl,body,.12,.11)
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
def wrists(b): # the arm filled its shirt cuff to the brim and came through it when the hand bent
    from folk_lean import ss
    for S in 'RL':
        f=b.M.get('fine'+S.lower()+'_Skin')
        if f is None or 'cuff'+S.lower()+'_Linen' not in b.M: continue
        h=b.B['Hand'+S];ax=h-b.B['LowerArm'+S];ax/=np.linalg.norm(ax);P=f['POSITION'].astype(float);t=(P-h)@ax;T=f['I'].reshape(-1,3);f['I']=T[~(t<-.09)[T].all(1)].ravel().astype(np.uint32)
        near_=np.abs(t)<.05;c=(P[near_].max(0)+P[near_].min(0))/2 if near_.any() else h;v=P-c;v-=(v@ax)[:,None]*ax;P-=v*(.24*(1-ss(-.02,.075,t)))[:,None];f['POSITION'][:]=P.astype(f['POSITION'].dtype)
def pate(b): # under their hats all but a few were monks, women too, and whoever waves lifts his hat to you: hair grows over the crown, in the colour of the rest (31 Dec)
    from folk_lean import u8,ss
    from scipy.spatial import cKDTree
    if not any(n.startswith('hat_') for n in b.M) or 'staff_Leather' in b.M: return # Ambrose is bald, and it suits him
    H=[(n,m) for n,m in b.M.items() if n.startswith('hair') and n.endswith('_Hair')]
    if not H: return
    G=max(H,key=lambda q:len(q[1]['I']))[1];HP=np.concatenate([m['POSITION'] for _,m in H]).astype(float);HC=np.concatenate([m['COLOR_0'][:,:3].astype(float)/u8(m['COLOR_0']) for _,m in H]);e=b.B['EyeR'];r=np.random.default_rng(len(HP))
    for n,s in [q for q in b.M.items() if q[0].startswith('head') and q[0].endswith('_Skin')]:
        P=s['POSITION'].astype(float);up=P[P[:,1]>e[1]]
        if len(up)<30: continue
        top=up[:,1].max();c=(up.max(0)+up.min(0))/2;phi=np.arctan2(P[:,0]-c[0],-(P[:,2]-c[2]));a=np.abs(phi)
        line=e[1]+(top-e[1])*(.70-.10*ss(.2,.9,a)-.30*ss(.9,1.6,a))+.012*np.sin(phi*23)+.008*np.sin(phi*41+1)
        d,i=cKDTree(HP).query(P,k=12);on=(P[:,1]>line)
        T=s['I'].reshape(-1,3).astype(int);T=T[on[T].all(1)]
        if not len(T): continue
        q=np.unique(T);z=np.zeros(len(P),int);z[q]=np.arange(len(q));N=s['NORMAL'][:,:3].astype(float)/u8(s['NORMAL']);u,k=np.unique(P[q].round(4),axis=0,return_inverse=True);k=k.ravel();M=np.zeros((len(u),3));np.add.at(M,k,N[q]);M/=np.maximum(np.linalg.norm(M,axis=1,keepdims=True),1e-9)
        lift=(.004+.013*ss(0,.06,P[q,1]-line[q]))[:,None];w=np.exp(-d[q]**2/(2*.06**2))+1e-9;w/=w.sum(1,keepdims=True);far=np.median(HC[HP[:,1]>np.percentile(HP[:,1],60)],0);col=(HC[i[q]]*w[...,None]).sum(1);g=ss(.04,.16,d[q,0])[:,None];col=(col*(1-g)+far*g)*(.90+.16*np.sin(phi[q]*37)*np.sin(phi[q]*15+2))[:,None]
        new={'POSITION':P[q]+M[k]*lift,'NORMAL':M[k]}
        for key in [x for x in G if isinstance(G[x],np.ndarray) and x!='I']:
            o=G[key];v=np.zeros((len(q),o.shape[1]))
            if key in new: v[:,:3]=new[key]*(1 if o.dtype==np.float32 else np.iinfo(o.dtype).max)
            elif key=='COLOR_0': v[:]=u8(o);v[:,:3]=np.clip(col,0,1)*u8(o)
            elif key=='JOINTS_0': v=s[key][q]
            elif key=='WEIGHTS_0': v=s[key][q].astype(float)/u8(s[key])*u8(o)
            G[key]=np.concatenate([o,np.asarray(v).round().astype(o.dtype) if o.dtype!=np.float32 else np.asarray(v,np.float32)])
        G['I']=np.concatenate([G['I'],(z[T]+len(o)).ravel().astype(np.uint32)])
def buttons(b): # coats and blouses were shut by nothing. Horn on a coat, bone on a blouse, sewn where the cloth meets in front, going with the cloth under them
    from folk_lean import u8
    G=[(n,m) for n,m in b.M.items() if n.startswith(('suit_','bodice_'))]
    if not G or any(n.startswith(('shawl','robe_')) for n in b.M): return
    n0,m=G[0];suit=n0.startswith('suit_');P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);V=P[T]
    def front(V,x,y): # the cloth that is hit first, coming from in front
        a,c,d=V[:,0],V[:,1],V[:,2];q=(c[:,0]-a[:,0])*(d[:,1]-a[:,1])-(d[:,0]-a[:,0])*(c[:,1]-a[:,1]);q=np.where(np.abs(q)<1e-10,1e-10,q);u=((x-a[:,0])*(d[:,1]-a[:,1])-(d[:,0]-a[:,0])*(y-a[:,1]))/q;v=((c[:,0]-a[:,0])*(y-a[:,1])-(x-a[:,0])*(c[:,1]-a[:,1]))/q;h=np.where((u>=0)&(v>=0)&(u+v<=1))[0]
        if not len(h): return None
        z=a[h,2]+u[h]*(c[h,2]-a[h,2])+v[h]*(d[h,2]-a[h,2]);i=h[z.argmin()];return z.min(),i
    sh,hp=b.B['UpperArmR'][1],b.B['ThighR'][1];O=[x['POSITION'].astype(float)[x['I'].reshape(-1,3).astype(int)] for n,x in b.M.items() if n.startswith(('tie_','shirt_','scarf','apron','sash','waist_','beard'))]
    free=lambda x,y,z:all((lambda f:f is None or f[0]>z-.004)(front(o,x,y)) for o in O)
    if suit:
        x=-.10;ys=[y for y in np.arange(sh-.25,hp,-.02) if (f:=front(V,x,y)) and free(x,y,f[0]) and free(x+.09,y,f[0]+.03)]
        if len(ys)<8 or ys[0]<hp+.25: return # open, or under a scarf
        ys=[y for y in (ys[0]-.24,ys[0]-.50) if y>hp+.02];R,col=.030,(.16,.11,.075)
    else: x=-.004;ys=[sh+.02-.16*k for k in range(7)];ys=[y for y in ys if y>hp+.28];R,col=.017,(.80,.74,.62)
    Q=[];I=[];W=[];C=[];src=[]
    for y in ys:
        f=front(V,x,y)
        if f is None or not free(x,y,f[0]): continue
        z,i=f;a=V[i];n=np.cross(a[1]-a[0],a[2]-a[0]);nb=np.where(np.linalg.norm(P-[x,y,z],axis=1)<.05)[0]
        n=(m['NORMAL'][nb,:3].astype(float)/u8(m['NORMAL'])).sum(0) if len(nb) else n;n/=max(np.linalg.norm(n),1e-9)
        if n[2]>0: n=-n
        r=np.cross(n,[0,1,0]);r/=np.linalg.norm(r);s=np.cross(r,n);c=np.array([x,y,z])+n*.003;o=len(Q);K=10
        for rad,h in ((1.,-.006),(1.,.008),(.72,.012),(.58,.007)):
            for k in range(K): an=2*np.pi*k/K;Q.append(c+(r*np.cos(an)+s*np.sin(an))*R*rad+n*h);C.append(np.array(col)*(1.15 if rad<1 and h>.01 else .75 if rad<.6 else 1))
        Q.append(c+n*.007);C.append(np.array(col)*.7)
        for g in range(3):
            for k in range(K): p,q,u,v=o+g*K+k,o+g*K+(k+1)%K,o+(g+1)*K+k,o+(g+1)*K+(k+1)%K;I+=[[p,q,v],[p,v,u]]
        for k in range(K): I.append([o+3*K+k,o+3*K+(k+1)%K,o+4*K])
        src+=[T[i][np.linalg.norm(a-[x,y,z],axis=1).argmin()]]*(4*K+1)
    if not Q: return
    Q=np.array(Q);I=np.array(I);a=np.cross(Q[I[0,1]]-Q[I[0,0]],Q[I[0,2]]-Q[I[0,0]]);mid=Q[:4*10+1].mean(0)
    if a@(Q[I[0]].mean(0)-mid)<0: I=I[:,::-1]
    F=full(m,len(b.names))[src];b.add('button_Leather',n0,Q,I,np.array(C),{b.names[j]:F[:,j] for j in np.where(F.any(0))[0]})
def under_hat(b): # and no lock of hair through the brim
    H=[m['POSITION'].astype(float) for n,m in b.M.items() if n.startswith(('hat_Felt','hat_Straw'))];L=b.M.get('locks_Hair')
    if not H or L is None: return
    H=np.concatenate(H);P=L['POSITION'].astype(float)
    for a in range(0,len(P),400):
        p=P[a:a+400];d=((p[:,None,[0,2]]-H[None][:,:,[0,2]])**2).sum(2);w=d<.05**2;lo=np.where(w,H[None,:,1],9.).min(1);k=lo<9;p[k,1]=np.minimum(p[k,1],lo[k]-.012);P[a:a+400]=p
    L['POSITION'][:]=P.astype(L['POSITION'].dtype)
def rays(V,X,Y): # how far in front (the smallest z) the cloth V stands at each (x,y); nan = none
    Z=np.full(len(X),np.nan)
    for a in range(0,len(X),64):
        x,y=X[a:a+64,None],Y[a:a+64,None];p,c,d=V[None,:,0],V[None,:,1],V[None,:,2];q=(c[...,0]-p[...,0])*(d[...,1]-p[...,1])-(d[...,0]-p[...,0])*(c[...,1]-p[...,1]);q=np.where(np.abs(q)<1e-10,1e-10,q)
        u=((x-p[...,0])*(d[...,1]-p[...,1])-(d[...,0]-p[...,0])*(y-p[...,1]))/q;v=((c[...,0]-p[...,0])*(y-p[...,1])-(x-p[...,0])*(c[...,1]-p[...,1]))/q;h=(u>=-1e-6)&(v>=-1e-6)&(u+v<=1+1e-6);z=np.where(h,p[...,2]+u*(c[...,2]-p[...,2])+v*(d[...,2]-p[...,2]),9.).min(1);Z[a:a+64]=np.where(z>8,np.nan,z)
    return Z
def ride(b): # the aprons were scraps: ragged at the sides, slit along the folds, torn at the waist, with a hole. A new one is cut for each: one piece of linen, gathered at the band, laid over the folds of the skirt with a hem all round, and it goes where the skirt under it goes. 31 Dec
    from folk_lean import u8,ss
    from scipy.ndimage import gaussian_filter,minimum_filter
    ap,sk=(next((n for n in b.M if n.startswith(x)),None) for x in('apron','skirt'))
    if ap is None or sk is None: return
    A,K=b.M[ap],b.M[sk];ju=next((m for n,m in b.M.items() if n.startswith('jumper')),None)
    if ju is not None: tuck(b,K,ju,b.B['Hips'][1]+.60,.75,1.2,.03,.12) # the skirt came through the hem of the jumper; cut away there it was left with battlements
    g=u8(A['COLOR_0']);col=np.percentile(A['COLOR_0'][:,:3].astype(float)/g,78,axis=0);P=A['POSITION'].astype(float);top=P[:,1].max();low=P[:,1].min();S=K['POSITION'].astype(float);V=S[K['I'].reshape(-1,3).astype(int)]
    if ju is not None: q=ju['POSITION'].astype(float);q=q[ju['I'].reshape(-1,3).astype(int)];V=np.concatenate([V,q[(q[:,:,1].max(1)<top+.1)&(np.abs(q[:,:,0]).max(1)<.62)]])
    V=V[V[:,:,2].min(1)<.1];nx,ny=31,34;s=np.linspace(-1,1,nx);t_=np.linspace(0,1,ny);s_,T=np.meshgrid(s,t_);hw=.45+.17*ss(0,.55,T)+.02*T;X=s_*hw;Y=top-(top-low)*T+.02*np.sin(s_*8.5+1.1)*ss(.8,1,T)+.10*np.abs(s_)**7*ss(.75,1,T)+.012*np.sin(s_*5+1)*ss(.7,1,T)
    Z=rays(V,X.ravel(),Y.ravel()).reshape(X.shape)
    for r in range(ny): # no cloth there: as beside it
        ok=~np.isnan(Z[r]);Z[r]=np.interp(s,s[ok],Z[r][ok]) if ok.sum()>3 else np.nan
    for r in range(ny):
        if np.isnan(Z[r]).any(): Z[r]=Z[r-1] if r else np.nanmin(Z,0)
    E=gaussian_filter(minimum_filter(Z,(3,3),mode='nearest'),(1.6,1.0),mode='nearest');E=np.minimum(E,Z-.004);E=gaussian_filter(E,(.9,.6),mode='nearest')-.034
    E-=.016*(np.sin(s_*13+.6)*.6+np.sin(s_*22+2)*.4)*(1-ss(.02,.55,T))*ss(0,.05,T) # gathers under the band
    fo=.020*np.sin(s_*8.5+1.1+.5*np.sin(T*3))+.012*np.sin(s_*15+T*1.2+.4);E-=(np.abs(fo)**.85*np.sign(fo)+.012)*ss(.03,.45,T)*(1-.35*ss(.7,1,np.abs(s_))) # and folds that run down from them
    E+=.020*(ss(.90,1,np.abs(s_))) # the edges lie on the skirt
    G=np.stack([X,Y,E],2);hem=G[-1].copy();hem[:,2]+=.020;hem[:,1]+=.006;roll=G[-2].copy();roll[:,2]-=.0
    G[-2]=G[-1]+[0,.030,-.004];Q=np.concatenate([G.reshape(-1,3),hem]);n_=ny*nx;I=[]
    for r in range(ny):
        for c in range(nx-1): a,d,e,f=r*nx+c,r*nx+c+1,(r+1)*nx+c,(r+1)*nx+c+1;I+=[[a,d,e],[d,f,e]]
    for e_ in(0,nx-1): # and its sides have a thickness
        o=len(Q);z=G[:,e_].copy();z[:,2]+=.024;z[:,0]-=.004*np.sign(z[:,0]);Q=np.concatenate([Q,z])
        for r in range(ny-1): a,d,e,f=r*nx+e_,o+r,(r+1)*nx+e_,o+r+1;I+=[[a,d,e],[d,f,e]] if e_ else [[a,e,d],[d,e,f]]
    I=np.array(I);k=I[2*(nx-1)*10+30];nrm=np.cross(Q[k[1]]-Q[k[0]],Q[k[2]]-Q[k[0]])
    if nrm[2]>0: I=I[:,::-1]
    F0=full(K,len(b.names));i,d=near(Q,S,28);w=np.exp(-(d**2-d[:,:1].min(1,keepdims=True)**2)/(2*.09**2))+1e-9;w/=w.sum(1,keepdims=True);F=(F0[i]*w[...,None]).sum(1);F/=F.sum(1,keepdims=True)
    C=np.repeat(col[None],len(Q),0)*(1+.04*np.sin(Q[:,0]*19+Q[:,1]*7))[:,None];b.add(ap,ap,Q,I,C,{x:F[:,z] for z,x in enumerate(b.names) if F[:,z].max()>.01})
    soot(K,.78);cover(b,K,b.M[ap],.16,.15,None,.10,.13) # they move as one, so what is hidden may go
def ironed(b): # the robes came out of the computer creased like paper: hard three-cornered dents over chest and sleeves. The dents go, the folds stay. 31 Dec
    from folk_lean import u8
    for n,m in b.M.items():
        if not n.startswith('robe_'): continue
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();T=k[T];E=np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]);S=np.sort(E,1);q,i,c=np.unique(S,axis=0,return_inverse=True,return_counts=True);rim=np.zeros(len(u),bool);rim[q[c==1].ravel()]=True
        E=np.concatenate([q,q[:,::-1]]);d=np.maximum(np.bincount(E[:,0],minlength=len(u)),1)[:,None];hip=b.B['Hips'][1];w=np.clip((u[:,1]-hip+.35)/.5,.22,1)[:,None]*np.where(rim,0,1)[:,None];X=u.copy()
        A=coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(u),)*2).tocsr()
        for z in range(26): # there and back again (Taubin): it does not shrink
            for l in(.55,-.57): X=X+w*l*(A@X/d-X)
        mv=X-u;ln=np.linalg.norm(mv,axis=1,keepdims=True);X=u+mv*np.minimum(1,.11/np.maximum(ln,1e-9))
        def light():
            f=np.cross(X[T[:,1]]-X[T[:,0]],X[T[:,2]]-X[T[:,0]]);N=np.zeros((len(u),3));[np.add.at(N,T[:,j],f) for j in range(3)];return N/np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12)
        c,l=connected_components(A,directed=False);sz=np.bincount(l);yoke=[z for z in np.argsort(-sz)[1:4] if np.ptp(u[l==z][:,0])>1.2 and u[l==z][:,1].min()>hip+.4]
        if yoke: # the cape over the shoulders lies on what is under it, everywhere
            y=l==yoke[0];V=light();O0=np.zeros((len(u),3));np.add.at(O0,k,m['NORMAL'][:,:3].astype(float));V=V*np.where((V*O0).sum(1)<0,-1,1)[:,None];Y=np.flatnonzero(y);U=np.flatnonzero(~y)
            i,d=near(X[U],X[Y],6);w_=1/(d+.01);w_/=w_.sum(1,keepdims=True);h=(((X[U][:,None]-X[Y][i])*V[Y][i]).sum(2)*w_).sum(1);dn=(V[Y][i]*w_[...,None]).sum(1);dn/=np.maximum(np.linalg.norm(dn,axis=1,keepdims=True),1e-9);side=np.linalg.norm(X[U]-(X[Y][i]*w_[...,None]).sum(1)-dn*h[:,None],axis=1)
            q_=np.where((d[:,0]<.17)&(side<.07)&(h>-.03),np.clip(h+.03,0,.10),0);X[U]-=dn*q_[:,None] # what is under it gives way
            fl=np.array([1,.0,1]);hem_=X[Y][near(X[U]*fl,X[Y]*fl,40)[0]][:,:,1].min(1);und=np.zeros(len(u),bool);und[U]=(d[:,0]<.24)&(side<.12)&(X[U][:,1]>hem_+.24);f_=np.cross(X[T[:,1]]-X[T[:,0]],X[T[:,2]]-X[T[:,0]]);f_*=np.sign((f_*O0[T].sum(1)).sum(1))[:,None];c_=X[T].mean(1);ax=np.where(np.abs(c_[:,0])>.42,np.sign(c_[:,0])*.5,c_[:,0]*.6);o_=c_-np.stack([ax,np.minimum(c_[:,1],X[y][:,1].max()-.55),0*ax-.05],1);cut_=und[T].all(1)|(y[T].all(1)&((f_*o_).sum(1)<0));T=T[~cut_];m['I']=m['I'].reshape(-1,3)[~cut_].ravel() # and what nobody can see is not there: the lining of the cape came through it in dark flecks
        m['POSITION'][:]=X[k].astype(m['POSITION'].dtype)
        f=np.cross(X[T[:,1]]-X[T[:,0]],X[T[:,2]]-X[T[:,0]]);N=np.zeros((len(u),3));[np.add.at(N,T[:,j],f) for j in range(3)];N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-12);O=m['NORMAL'][:,:3].astype(float)
        if (N[k]*O).sum()<0: N=-N
        g=u8(m['NORMAL']);m['NORMAL'][:,:3]=(N[k] if g==1 else np.round(N[k]*g)).astype(m['NORMAL'].dtype)
def tied(b): # an apron is tied on: a band round the waist, over its torn upper edge and the seam of skirt and blouse. 31 Dec
    from folk_lean import u8
    ap=next((m for n,m in b.M.items() if n.startswith('apron')),None);sk=next((m for n,m in b.M.items() if n.startswith('skirt')),None)
    if ap is None or sk is None: return
    y=ap['POSITION'][:,1].max()-.035;arm=[z for z,n in enumerate(b.names) if 'Arm' in n or 'Hand' in n or 'Finger' in n];Q=[m['POSITION'].astype(float)[full(m,len(b.names))[:,arm].sum(1)<.12] for n,m in b.M.items() if not n.endswith(('_Skin','_Hair','_Eyes')) and not n.startswith(('sleeve','tape','cuff','shawl','cloak','lining','clasp','scarf','fringe','brooch'))];Q=np.concatenate(Q);n=64;t=np.linspace(0,2*np.pi,n,endpoint=False)
    h=b.B['Hips'];cx,cz=h[0],h[2];ang=lambda q:np.arctan2(q[:,2]-cz,q[:,0]-cx)
    prof=[(-.062,-.020),(-.055,.014),(-.020,.020),(.0,.021),(.020,.020),(.055,.014),(.062,-.020)];V=[];C=[];I=[];g=u8(ap['COLOR_0']);col=np.median(ap['COLOR_0'][:,:3].astype(float)/g,0)
    R=[]
    for dy in(-.05,0,.05): # the band goes over whatever sticks out furthest there
        q=Q[(np.abs(Q[:,1]-y-dy)<.035)];q=q[np.hypot(q[:,0]-cx,q[:,2]-cz)<.85];a=ang(q);r=np.hypot(q[:,0]-cx,q[:,2]-cz);R.append([np.percentile(r[k],90) if (k:=np.abs(np.angle(np.exp(1j*(a-x))))<.12).sum()>2 else np.nan for x in t])
    R=np.array(R)
    for z in R:
        if np.isnan(z).any(): ok=~np.isnan(z);z[:]=np.interp(t,t[ok],z[ok],period=2*np.pi)
    for _ in range(3): R=(np.roll(R,1,1)+2*R+np.roll(R,-1,1))/4
    for j,(u,d) in enumerate(prof):
        rr=np.array([np.interp(u,(-.05,0,.05),R[:,i]) for i in range(n)])+d;V.append(np.stack([cx+rr*np.cos(t),np.full(n,y+u)+.006*np.sin(t*2+1),cz+rr*np.sin(t)],1));C.append(np.repeat((col*(.70 if j in(0,6) else .93))[None],n,0)*(1+.05*np.sin(t*17+j))[:,None])
    for j in range(len(prof)-1):
        for z in range(n): p_,u_=j*n+z,j*n+(z+1)%n;I+=[[p_,p_+n,u_],[u_,p_+n,u_+n]]
    V=np.concatenate(V);I=np.array(I);cr=np.cross(V[I[:,1]]-V[I[:,0]],V[I[:,2]]-V[I[:,0]]);out=V[I].mean(1)-np.array([cx,y,cz])
    if (cr*out).sum()<0: I=I[:,::-1]
    S=sk['POSITION'].astype(float);G=full(sk,len(b.names));i,d=near(V,S,8);w=1/(d**2+1e-3);w/=w.sum(1,keepdims=True);F=(G[i]*w[...,None]).sum(1);F/=F.sum(1,keepdims=True);like=next(n for n in b.M if n.startswith('apron'));b.add('sash_Linen',like,V,I,np.concatenate(C),{n_:F[:,z] for z,n_ in enumerate(b.names) if F[:,z].max()>.01})
def tuck(b,skin,top,nk,down=.40,wide=.55,reach=.024,most=.08): # collar bones that stood through a collar in pale snippets go back behind it
    from folk_lean import u8
    P=skin['POSITION'].astype(float);q=np.where((P[:,1]<nk+.10)&(P[:,1]>nk-down)&(np.abs(P[:,0])<wide))[0]
    if not len(q): return
    S=top['POSITION'].astype(float);k=S[:,1]>nk-down-.15;S,N=S[k],(top['NORMAL'][:,:3].astype(float)/u8(top['NORMAL']))[k];M=(skin['NORMAL'][:,:3].astype(float)/u8(skin['NORMAL']))[q]
    if len(S)<20: return
    i,d=near(P[q],S,6);f=(N[i]*M[:,None]).sum(2)>.2;w=np.exp(-d**2/(2*.03**2))*f+1e-12;w/=w.sum(1,keepdims=True);n=(N[i]*w[...,None]).sum(1);n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9);v=P[q]-(S[i]*w[...,None]).sum(1);s=(v*n).sum(1);side=np.linalg.norm(v-s[:,None]*n,axis=1)
    mv=np.where((d.min(1)<.11)&f.any(1)&(side<.06)&(s>-reach),s+reach,0).clip(0,most);P[q]-=n*mv[:,None];skin['POSITION'][:]=P.astype(skin['POSITION'].dtype)
def poke(b,top): # what still stands out THROUGH the cloak behind and on the shoulders (a line from the middle of the chest meets the cloak before it meets the coat): away with it. Only Hollow had it, in a patch as big as a hand
    T=top['I'].reshape(-1,3).astype(int);V=top['POSITION'].astype(float)[T];sh,nk=b.B['UpperArmR'],b.B['Neck'];c=np.array([0,sh[1]-.35,nk[2]]);e1,e2=V[:,1]-V[:,0],V[:,2]-V[:,0];n_=0
    for n,m in b.M.items():
        if not n.startswith(('suit_','robe_','costume_','bodice_','tunic_','jumper_','waist_','shirt_','wool_','coat_','sleeve_')): continue
        P=m['POSITION'].astype(float);dead=np.zeros(len(P),bool)
        for i in np.where((P[:,1]>sh[1]-.25)&(P[:,2]>nk[2]-.10))[0]:
            d=P[i]-c;L=np.linalg.norm(d);d/=L;h=np.cross(d,e2);a=(e1*h).sum(1);a=np.where(abs(a)<1e-9,1e-9,a);s=c-V[:,0];u=(s*h).sum(1)/a;q=np.cross(s,e1);v=(q@d)/a;t=(e2*q).sum(1)/a;dead[i]=((u>=0)&(v>=0)&(u+v<=1)&(t>.05)&(t<L+.012)).any()
        if n.startswith('shirt_'): dead|=(P[:,2]>nk[2]+.03)&(P[:,1]>nk[1]-.12) # a white tongue in the nape, over the collar of the cloak
        I=m['I'].reshape(-1,3);k=dead[I].any(1);n_+=int(k.sum());m['I']=I[~k].ravel().astype(np.uint32)
    return n_
def beneath(b): # coats and sleeves came through the cloak or the shawl that lies on them, in pale and dark spots: what lies hidden under it at the shoulders and the upper arm is cut away
    sh,el=b.B['UpperArmR'],b.B['LowerArmR'];n_=0
    for t,low in (('cloak_Felt',sh[1]-.22),('shawl',el[1]+.12)):
        top=next((m for n,m in b.M.items() if n.startswith(t)),None)
        if top is None: continue
        for n,m in b.M.items():
            if m is top or not n.startswith(('suit_','sleeve_','robe_','costume_','bodice_','tunic_','jumper_','waist_','shirt_','lining_','wool_','coat_')): continue
            n_+=cover(b,m,top,.15,.13,lambda p:p[:,1]>low,.13)
            if t=='cloak_Felt': n_+=cover(b,m,top,.19,.10,lambda p:p[:,1]>sh[1]-.06,.07) # on top of the shoulder it lies on the coat always
            if n.startswith('lining_') and t=='cloak_Felt': # it looks the other way, so it was not found; on the shoulders nobody ever sees it
                T=m['I'].reshape(-1,3);y=m['POSITION'][:,1];k=((y>low)&(y<b.B['Neck'][1]-.02))[T].all(1);n_+=int(k.sum());m['I']=T[~k].ravel().astype(np.uint32)
    if 'cloak_Felt' in b.M: n_+=poke(b,b.M['cloak_Felt'])
    ride(b)
    nk=b.B['Neck'][1]
    du,sh_=b.M.get('dungaree_Linen'),b.M.get('shirt_Linen')
    if du is not None and sh_ is not None: n_+=cover(b,sh_,du,.12,.045) # and the shirt through the bib
    for t in ('bodice_','blouse_','tunic_','jumper_','suit_','waist_','robe_','costume_','coat_','wool_','shirt_'): # his own shoulder blades looked out through his coat (seen from behind: tools/folk_holes.py)
        for g,top in [q for q in b.M.items() if q[0].startswith(t)]:
            for n,m in b.M.items():
                if n.endswith('_Skin') and not n.startswith('fine'): n_+=cover(b,m,top,.16,.03,lambda P:(P[:,1]<nk-.08)&(P[:,1]>sh[1]-.75))
                if n.endswith('_Skin') and not n.startswith('fine'): tuck(b,m,top,nk)
    return n_
