"""The upper half of a robe as ONE piece of cloth. They came as four loose layers (body, two sleeves, a short cape over them) that tore at the armpit and came through one another whenever an arm moved. Body and sleeves are measured slice by slice, grown together with the arms half raised (so that there is cloth in the armpit), and lowered again; the torn cape is left out. Called by tools/folk_cloth.cloth after gown(). Owner: characters. 1 Jan."""
import numpy as np
from scipy.ndimage import gaussian_filter1d as gf,map_coordinates
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
NT=128
def profile(q,Y,cx,cz,tall=.05,wide=.07,pct=90,soft=(1.2,1.0)): # how far out the cloth stands, per height and direction
    R=np.full((len(Y),NT),np.nan);th=np.linspace(-np.pi,np.pi,NT,endpoint=False)
    for i,y in enumerate(Y):
        s=np.abs(q[:,1]-y)<tall
        if s.sum()<12: continue
        a=np.arctan2(q[s,0]-cx[i],q[s,2]-cz[i]);r=np.hypot(q[s,0]-cx[i],q[s,2]-cz[i])
        for j,x in enumerate(th):
            h=np.abs(np.angle(np.exp(1j*(a-x))))<wide
            if h.any(): R[i,j]=np.percentile(r[h],pct)
        ok=~np.isnan(R[i])
        if ok.sum()>6: R[i]=np.interp(th,th[ok],R[i][ok],period=2*np.pi)
        else: R[i]=np.nan
    good=np.flatnonzero(~np.isnan(R).any(1))
    for j in range(NT): R[:,j]=np.interp(np.arange(len(Y)),good,R[good,j])
    return gf(gf(R,soft[0],axis=1,mode='wrap'),soft[1],axis=0,mode='nearest')
def look(R,Y,p,cx,cz): # the same, read at any place
    i=np.clip((p[:,1]-Y[0])/(Y[1]-Y[0]),0,len(Y)-1);x=np.interp(i,np.arange(len(Y)),cx);z=np.interp(i,np.arange(len(Y)),cz);a=np.arctan2(p[:,0]-x,p[:,2]-z);r=np.hypot(p[:,0]-x,p[:,2]-z);j=(a+np.pi)/(2*np.pi)*NT
    return map_coordinates(np.concatenate([R,R[:,:2]],1),[i,j%NT],order=1,mode='nearest'),r,a
def blouse(b): # the same for the blouses of Ann, Bess and Dora: body and sleeves were two pieces that frayed at the shoulder
    if 'bodice_Linen' not in b.M or 'sleeve_Linen' not in b.M: return 0
    A,S=b.M['bodice_Linen'],b.M['sleeve_Linen'];o=len(A['POSITION']);keys=[q for q in A if isinstance(A[q],np.ndarray) and q!='I']
    if any(q not in S or S[q].dtype!=A[q].dtype for q in keys): print('  blouse: pieces differ');return 0
    m=dict(A);m.update({q:np.concatenate([A[q],S[q]]) for q in keys});m['I']=np.concatenate([A['I'],S['I']+o]).astype(np.uint32);b.M['robe_Felt']=m;n=onepiece(b,True);r=b.M.pop('robe_Felt')
    if not n: return 0
    b.M['bodice_Linen']=b.M.pop('robetop_Felt');T=r['I'].reshape(-1,3).astype(int);T=T[(T>=o).all(1)]-o;S['I']=T.ravel().astype(np.uint32)
    if not len(T): del b.M['sleeve_Linen']
    return n
def shirt(b): # under dungarees: a short-sleeved shirt with a second sleeve pushed up into it, which came through it in white scraps at every elbow. One shirt now, sleeves and all
    if 'shirt_Linen' not in b.M or 'sleeve_Linen' not in b.M or 'bodice_Linen' in b.M: return 0
    from folk_cloth import full
    A,S=b.M['shirt_Linen'],b.M['sleeve_Linen'];o=len(A['POSITION']);keys=[q for q in A if isinstance(A[q],np.ndarray) and q!='I']
    if any(q not in S or S[q].dtype!=A[q].dtype for q in keys): print('  shirt: pieces differ');return 0
    F=full(A,len(b.names));aw=F[:,[i for i,x in enumerate(b.names) if x.startswith(('UpperArm','LowerArm','Hand'))]].sum(1);x=np.r_[A['POSITION'][:,0],S['POSITION'][:,0]];arm=np.r_[aw>.5,np.ones(len(S['POSITION']),bool)];lab=np.where(arm,np.where(x>0,1,2),0)
    m=dict(A);m.update({q:np.concatenate([A[q],S[q]]) for q in keys});m['I']=np.concatenate([A['I'],S['I']+o]).astype(np.uint32);keep=b.M.get('robe_Felt');b.M['robe_Felt']=m;n=onepiece(b,True,lab);b.M.pop('robe_Felt')
    if keep is not None: b.M['robe_Felt']=keep
    if not n: return 0
    b.M['shirt_Linen']=b.M.pop('robetop_Felt');del b.M['sleeve_Linen'];braces(b);return n
def bib(b): # top of the bib before and behind, and how wide it is there
    P=b.M['dungaree_Linen']['POSITION'].astype(float);P=P[P[:,1]>b.B['Hips'][1]+.5];zc=(P[:,2].max()+P[:,2].min())/2;f=P[(np.abs(P[:,0])<.12)&(P[:,2]<zc)][:,1].max();k=P[(np.abs(P[:,0])<.10)&(P[:,2]>zc)][:,1].max();return f,k,np.abs(P[(P[:,2]<zc)&(P[:,1]>f-.08)&(P[:,1]<f-.01)][:,0]).max()
def braces(b): # the straps were scraps with saw-tooth edges. Two new ones: from a button on the bib over the shoulder and down to the back, lying on the shirt
    if 'dungaree_Linen' not in b.M or 'shirt_Linen' not in b.M: return
    from folk_cloth import full,near
    from folk_lean import u8
    G=b.M['dungaree_Linen'];P=G['POSITION'].astype(float);I=G['I'].reshape(-1,3).astype(int);f,k,x0=bib(b);zc=(P[P[:,1]>f-.5][:,2].max()+P[P[:,1]>f-.5][:,2].min())/2;up=np.where(P[:,2]<zc,f,k);hi=P[:,1]>up+.015;I=I[~((P[:,1]>up+.07)[I].any(1)|hi[I].all(1))];z_=len(P);us,I=np.unique(I.ravel(),return_inverse=True);P[hi,1]=up[hi]+.004;G['POSITION']=P.astype(G['POSITION'].dtype) # the old straps go, corners and all: left behind, they cut holes in the shirt
    for q in list(G):
        if isinstance(G[q],np.ndarray) and q!='I' and len(G[q])==z_: G[q]=G[q][us]
    G['I']=I.ravel().astype(np.uint32);P=P[us]
    S=b.M['shirt_Linen'];F=full(S,len(b.names));X=S['POSITION'].astype(float);T=np.concatenate([X[S['I'].reshape(-1,3).astype(int)],P[G['I'].reshape(-1,3).astype(int)]]);sy=b.B['UpperArmR'][1];yc=sy-.45;C=G['COLOR_0'];g=u8(C);col=np.median(C[P[:,1]>f-.4][:,:3].astype(float)/g,axis=0)
    def out(x,a): # from the middle of the chest outwards in the plane of this x: the last thing met
        d=np.array([0,np.sin(a),-np.cos(a)]);o=np.array([x,yc,zc]);e1=T[:,1]-T[:,0];e2=T[:,2]-T[:,0];h=np.cross(d,e2);det=(e1*h).sum(1);q=np.where(np.abs(det)<1e-9,1e-9,det);s=o-T[:,0];u=(s*h).sum(1)/q;c=np.cross(s,e1);v=(c*d).sum(1)/q;r=(e2*c).sum(1)/q;ok=(np.abs(det)>1e-9)&(u>=-.01)&(v>=-.01)&(u+v<=1.01)&(r>.05)&(r<1.3);return r[ok].max() if ok.any() else np.nan
    Q=[];J=[];U=[];n=54;w=5
    for s_ in(-1,1):
        a=np.linspace(np.arctan2(f-.10-yc,.42),np.pi-np.arctan2(k-.06-yc,.42),n);xs=s_*np.interp(np.linspace(0,1,n),[0,.5,1],[x0-.075,min(.30,x0),x0*.55]);R=np.array([[out(x+o*.045,q) for o in np.linspace(-1,1,w)] for x,q in zip(xs,a)])
        for j in range(w): ok=~np.isnan(R[:,j]);R[:,j]=np.interp(np.arange(n),np.flatnonzero(ok),R[ok,j])
        R=gf(np.maximum(R,gf(R,2.5,axis=0)),1.2,axis=0);R=np.maximum(R,R.max(1,keepdims=True)-.03)+.024;o_=sum(map(len,Q));Y_=np.stack([xs[:,None]+np.linspace(-1,1,w)[None]*.045,yc+np.sin(a)[:,None]*R,zc-np.cos(a)[:,None]*R],2);low=np.stack([xs[:,None]+np.array([-1,1])*.045,yc+np.sin(a)[:,None]*(R[:,[0,-1]]-.026),zc-np.cos(a)[:,None]*(R[:,[0,-1]]-.026)],2);Y_=np.concatenate([low[:,:1],Y_,low[:,1:]],1);m=w+2;Q.append(Y_.reshape(-1,3))
        for i in range(n-1):
            for j in range(m-1): c=o_+i*m+j;J+=[[c,c+1,c+m],[c+1,c+m+1,c+m]]
    Q=np.concatenate(Q);J=np.array(J);q=np.cross(Q[J[:,1]]-Q[J[:,0]],Q[J[:,2]]-Q[J[:,0]]);J=J if (q*(Q[J].mean(1)-[0,yc,zc])).sum()>0 else J[:,::-1];i,d=near(Q,X,16);v=np.exp(-d**2/(2*.07**2))+1e-9;v/=v.sum(1,keepdims=True);W=(F[i]*v[...,None]).sum(1);edge=np.tile(np.r_[.55,.80,1,1,1,.80,.55],len(Q)//7);b.add('brace_Linen','dungaree_Linen',Q,J,col[None]*(1.08*edge)[:,None],{x:W[:,h] for h,x in enumerate(b.names) if W[:,h].max()>.01})
def pleats(a,d,n,seed,reach): # cloth drawn together along a seam: n folds round, each of its own width, depth and length, dying away with the distance d from the seam. Round backs, sharp valleys
    r=np.random.default_rng(seed);w=r.uniform(.6,1.5,n);e=np.concatenate([[0],np.cumsum(w)/w.sum()]);x=((a+.10*np.sin(2*a+d*2.2+seed)+.05*np.sin(5*a-d*3.1))/(2*np.pi)+.5)%1;k=np.clip(np.searchsorted(e,x,side='right')-1,0,n-1);f=(x-e[k])/(e[k+1]-e[k]);from_=r.uniform(.45,1.,n)[k];L=reach*r.uniform(.45,1.25,n)[k]
    v=np.sin(np.pi*f)**.75;fade=np.clip(1-np.maximum(d,0)/L,0,1)**1.2;return v*from_*fade,(1-v)*fade
def drape(b,X,I,w,S,Y0,H,th,nz,cz0,seen=True): # a linen blouse hangs from a yoke and is drawn in at waist, shoulder and wrist: that is where its folds are, and nowhere else. 2 Jan: it had looked like soft clay
    from folk_lean import ss
    sR=b.B['UpperArmR'];f=np.cross(X[I[:,1]]-X[I[:,0]],X[I[:,2]]-X[I[:,0]]);N=np.zeros_like(X)
    for i in range(3): np.add.at(N,I[:,i],f)
    N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);out=(N[:,0]*X[:,0]+N[:,2]*(X[:,2]-cz0)).sum();N=N if out>0 else -N
    y=X[:,1];a=np.arctan2(X[:,0],X[:,2]-cz0);tot=sum(w.values());bd=1-ss(.15,.75,tot);front=ss(0,.15,cz0-X[:,2]);ax=np.abs(X[:,0]);slit=front*(1-ss(.060,.10,ax))
    g1,v1=pleats(a,y-Y0-.06,30,3,.85);g2,v2=pleats(a*1.0,sR[1]-.02-y,34,5,.55);up=ss(0,.06,sR[1]-.02-y);D=bd*(1-slit)*(.040*g1+.026*g2*up);dark=bd*(1-slit)*(.30*v1+.20*v2*up)
    if not seen: D=-.030*bd*(1-ss(sR[1]-.02,sR[1]+.10,y)) # a bib lies over it: the shirt keeps inside
    for s_,d in S.items():
        s=d['s'];q=X;mid=np.stack([np.interp(q[:,1],d['Y'],d['mid'][:,i]) for i in(0,1)],1);r=np.arctan2(q[:,0]-mid[:,0],q[:,2]-mid[:,1]);y0=d['Y'][0];el=b.B['LowerArm'+s_][1];k=ss(.35,.85,w[s_]);g1,v1=pleats(r,s[1]+.02-y,13,7,.62);g2,v2=pleats(r,y-y0-.13,14,11,.60);up=ss(0,.03,y-y0-.13);c=np.sin((y-el)*17+1.3*np.sin(r+.6)+.5*np.sin(3*r));bow=np.exp(-((y-el)/.24)**2)*(.45+.55*ss(-.4,.8,-np.cos(r)));dr=np.abs(np.sin(r*1.5+(y-el)*3.4))
        D+=k*(.034*g1+.036*g2*up+.030*bow*np.abs(c)**.8+.020*dr**.8*(1-bow)-.014);dark+=k*(.24*v1+.28*v2*up+.28*bow*(1-np.abs(c))+.12*(1-dr))
    rn=np.arctan2(X[:,0],X[:,2]-nz);h=np.interp(rn,th,H,period=2*np.pi)-y;band=(1-ss(.055,.085,h))*(np.hypot(X[:,0],X[:,2]-nz)<.30);D=D*(1-band)+.016*band+.012*slit*(1-band);edge=np.exp(-((h-.085)/.022)**2)*(np.hypot(X[:,0],X[:,2]-nz)<.34)+front*np.exp(-((ax-.082)/.016)**2)*bd
    Z=X+N*D[:,None]
    if not seen and 'dungaree_Linen' in b.M: # straps and bib lie ON the shirt
        from folk_cloth import near
        G=b.M['dungaree_Linen'];Gp=G['POSITION'].astype(float);t3=Gp[G['I'].reshape(-1,3).astype(int)];Q=np.concatenate([Gp,t3.mean(1),(t3[:,0]+t3[:,1])/2,(t3[:,1]+t3[:,2])/2,(t3[:,0]+t3[:,2])/2]);Q=Q[(Q[:,1]>Y0-.1)&(Q[:,1]<bib(b)[0]+.02)]
        E=np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]);A=coo_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(len(X),)*2).tocsr();A.data[:]=1;dg=np.maximum(np.asarray(A.sum(1)).ravel(),1)
        for _ in range(3):
            i,d=near(Z,Q,10);v=Q[i]-Z[:,None];s=(v*N[:,None]).sum(2);lat=np.linalg.norm(v-s[...,None]*N[:,None],axis=2);s=np.where((lat<.075)&(np.abs(s)<.22),s,9).min(1);push=np.where(s<9,np.minimum(s-.030,0),0)*(tot<.6)
            far=push.copy()
            for _ in range(3): far=np.minimum(push,(A@far)/dg)
            Z=Z+N*far[:,None]
    return Z,np.clip(1.05-dark-.25*np.clip(edge,0,1),.55,1.08)
def onepiece(b,thin=False,lab=None):
    from skimage.measure import marching_cubes
    from folk_lean import u8,ss
    from folk_cloth import full,near
    m=b.M.get('robe_Felt')
    if m is None: return 0
    P=m['POSITION'].astype(float);T0=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();T=k[T0];E=np.concatenate([T[:,[0,1]],T[:,[1,2]]]);_,l=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(len(u),)*2),directed=False)
    if lab is not None: l=np.zeros(len(u),int);l[k]=lab
    hip=b.B['Hips'][1];sR,eR=b.B['UpperArmR'],b.B['LowerArmR']
    used=np.zeros(len(u),bool);used[T.ravel()]=True;C={c:u[(l==c)&used] for c in np.unique(l[T[:,0]])};C={c:q for c,q in C.items() if len(q)>150};sl={};cape=body=None
    for c,q in C.items():
        if np.ptp(q[:,0])<.75 and np.ptp(q[:,1])>1.1 and abs(q[:,0].mean())>.35: sl['R' if q[:,0].mean()*sR[0]>0 else 'L']=c
        elif np.ptp(q[:,0])>1.0 and q[:,1].min()>hip+.4: cape=c
        elif np.ptp(q[:,0])>.9 and np.ptp(q[:,1])>1.: body=c
    if lab is not None: cape,body=None,0
    if (cape is None and not thin) or body is None or len(sl)<2: print('  robe: not one piece',cape,body,sl);return 0
    rope=[q for c,q in C.items() if np.ptp(q[:,0])>.8 and np.ptp(q[:,1])<.3];yw=rope[0][:,1].mean() if rope and not thin else C[body][:,1].min()+.07 if thin else hip+.25
    B=C[body]
    if thin: # not what covers the arm
        fw=full(m,len(b.names));ar=[i for i,x in enumerate(b.names) if x.startswith(('UpperArm','LowerArm','Hand'))];aw=np.zeros(len(u));aw[k]=fw[:,ar].sum(1);B=u[(l==body)&used&(aw<.45)];K=B
    else: K=C[cape];B=np.concatenate([B,K[(K[:,1]>sR[1]-.02)&(np.abs(K[:,0])<abs(sR[0])+.05)]])
    top=B[:,1].max();cz0=(B[:,2].max()+B[:,2].min())/2;Y=np.arange(yw-.06,top+.13,.03);cx=np.zeros(len(Y));nz=b.B['Neck'][2];cz=cz0+(nz-cz0)*ss(sR[1]-.35,sR[1]+.1,Y);RB=profile(B,Y,cx,cz);a_=np.linspace(-np.pi,np.pi,NT,endpoint=False);RB=gf(gf(RB,4,axis=1,mode='wrap'),3,axis=0,mode='nearest') if thin else RB;RB+=(0 if thin else 1)*(.016*np.sin(11*a_+1.3*np.sin(3*a_))+.009*np.sin(19*a_+2))[None]*(1-ss(sR[1]-1.0,sR[1]-.25,Y))[:,None] # it hangs in soft folds from the chest down
    th=np.linspace(-np.pi,np.pi,NT,endpoint=False);q=K[(np.hypot(K[:,0],K[:,2]-nz)<(.34 if thin else .52))];a=np.arctan2(q[:,0],q[:,2]-nz);H=np.array([q[h][:,1].max() if (h:=np.abs(np.angle(np.exp(1j*(a-x))))<.2).any() else np.nan for x in th]);ok=~np.isnan(H);H=gf(np.interp(th,th[ok],H[ok],period=2*np.pi),4,mode='wrap')+(0 if thin else .07)*ss(.1,.8,np.cos(th)) # the line of the neck, higher in the nape
    ang=np.radians(58);S={}
    for s_,c in sl.items():
        q=C[c];s=b.B['UpperArm'+s_];sg=np.sign(s[0]);Ys=np.arange(q[:,1].min(),q[:,1].max(),.03);mid=np.array([[(w[:,0].max()+w[:,0].min())/2,(w[:,2].max()+w[:,2].min())/2] if len(w:=q[np.abs(q[:,1]-y)<.05])>8 else [np.nan]*2 for y in Ys]);g=~np.isnan(mid[:,0]);mid=np.stack([gf(np.interp(Ys,Ys[g],mid[g,i]),2,mode='nearest') for i in(0,1)],1);f=.90-.10*ss(s[1]-.9,s[1]-.1,Ys);f=f*0+1 if thin else np.maximum(f,1-.1*(Ys>s[1]-.9)-ss(0,1,Ys)*.06);R=profile(q,Ys,mid[:,0],mid[:,1])*np.where(Ys<q[:,1].min()+.45,1,f)[:,None];R=np.minimum(R,1.22*np.median(R,1)[:,None]) if lab is not None else R;R=gf(gf(R,7,axis=1,mode='wrap'),5,axis=0,mode='nearest') if thin else R;co,si=np.cos(sg*ang),np.sin(sg*ang);S[s_]=dict(s=s,Y=Ys,mid=mid,R=R,rot=np.array([[co,-si,0],[si,co,0],[0,0,1]]),top=s[1]+.02,c=c)
    give=.085 if any(n.startswith('scarf') for n in b.M) else 0 # room for a scarf
    def fields(p):
        R,r,a=look(RB,Y,p,cx,cz);ft=R-r-give*ss(sR[1]-.55,sR[1]-.15,p[:,1]);ft=ft-(.12*(1-ss(Y[0]+.10,Y[0]+.36,p[:,1])) if thin else 0);ft=np.minimum(ft,p[:,1]-Y[0]);h=np.interp(a,th,H,period=2*np.pi);hh=(h-.085*ss(.185,.25,r)-.42*np.maximum(r-.22,0)) if thin else h-.34*np.maximum(r-.24,0)-.25*np.maximum(r-.50,0);ft=np.minimum(ft,hh-p[:,1]);ft=np.minimum(ft,top+.10-p[:,1]);rn=np.hypot(p[:,0],p[:,2]-nz);ft=np.minimum(ft,np.where(p[:,1]>h-.15+.10*ss(0,.15,p[:,2]-nz),rn-(.172 if thin else .235)+(0 if thin else .03)*ss(0,.15,p[:,2]-nz),1)) # the opening for the neck
        fs={}
        for s_,d in S.items():
            o=(p-d['s'])@d['rot']+d['s'];R,r,a=look(d['R'],d['Y'],o,d['mid'][:,0],d['mid'][:,1]);f=R-r;e=o[:,1]-d['Y'][0];f=np.minimum(f,e);f=np.where((e<.14)&(R-r>.04),-(R-r-.04),f);f=np.minimum(f,np.sqrt(np.maximum(0,1))*(d['top']+.14-o[:,1]));fs[s_]=f
        return ft,fs
    q=[]
    for d in S.values(): q.append((C[d['c']]-d['s'])@d['rot'].T+d['s'])
    q=np.concatenate(q+[B[B[:,1]>yw-.1]]);lo,hi=q.min(0)-.12,q.max(0)+.12;h=.030;n=np.ceil((hi-lo)/h).astype(int);G=np.stack(np.meshgrid(*[lo[i]+h*np.arange(n[i]) for i in range(3)],indexing='ij'),-1).reshape(-1,3);V=np.zeros(len(G));k_=.085
    join=lambda a,c:(lambda w:np.maximum(a,c)+w*w*k_*.25)(np.maximum(k_-np.abs(a-c),0)/k_)
    for i in range(0,len(G),200000):
        ft,fs=fields(G[i:i+200000]);v=ft
        for f in fs.values(): v=join(v,f)
        V[i:i+200000]=v
    X,I,_,_=marching_cubes(np.clip(V,-.1,.1).reshape(n),0.,spacing=(h,)*3);X=X+lo;I=I.astype(int);z=len(X)
    E=np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]);_,l2=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),(z,z)),directed=False);bg=np.bincount(l2).argmax();I=I[l2[I[:,0]]==bg];uu,I=np.unique(I.ravel(),return_inverse=True);X=X[uu];I=I.reshape(-1,3);z=len(X);E=np.concatenate([I[:,[0,1]],I[:,[1,2]],I[:,[2,0]]]);A=coo_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(z,z)).tocsr();A.data[:]=1;dg=np.maximum(np.asarray(A.sum(1)).ravel(),1);avg=lambda x:(A@x)/(dg if x.ndim==1 else dg[:,None])
    for _ in range(4):
        for L in(.5,-.52): X=X+L*(avg(X)-X)
    ft,fs=fields(X);w={}
    for s_,f in fs.items():
        v=ss(-.14,.14,f-np.minimum(ft,.14));
        for _ in range(14): v=.5*v+.5*avg(v)
        w[s_]=v
    Fo=full(m,len(b.names));FO=np.zeros((len(u),Fo.shape[1]));FO[k]=Fo;nm=b.names;ch=nm.index('Chest');arms=[i for i,x in enumerate(nm) if x.startswith(('UpperArm','LowerArm','Hand','Finger','Thumb'))];bi=np.flatnonzero((l==body)|(l==(-1 if cape is None else cape))&(u[:,1]>sR[1]-.1));FB=FO[bi].copy();FB[:,ch]+=FB[:,arms].sum(1);FB[:,arms]=0
    def take(x,src,W,s=.10): i,d=near(x,src,24);v=np.exp(-(d**2-d.min(1,keepdims=True)**2)/(2*s*s));v/=v.sum(1,keepdims=True);return (W[i]*v[...,None]).sum(1)
    rest=X.copy()
    for s_,d in S.items():
        v=w[s_];M=(1-v)[:,None,None]*np.eye(3)+v[:,None,None]*d['rot'];rest=np.where((v>.002)[:,None],np.linalg.solve(M,(X-v[:,None]*(d['s']-d['rot']@d['s']))[...,None])[...,0],rest)
    for _ in range(6): # a corner that ran away from its neighbours comes back to them
        far=np.zeros(z);e=np.linalg.norm(rest[E[:,0]]-rest[E[:,1]],axis=1);lone=np.bincount(E.ravel(),weights=np.repeat(e>.16,2),minlength=z)>=np.maximum(dg-1,1)
        if not lone.any(): break
        q=(~lone).astype(float);rest=np.where(lone[:,None],(A@(rest*q[:,None]))/np.maximum(A@q,1e-9)[:,None],rest)
    tot=sum(w.values());W=take(rest,u[bi],FB)*(1-tot)[:,None]
    for s_,d in S.items():
        si=np.flatnonzero(l==d['c']);FS=FO[si].copy();ua=nm.index('UpperArm'+s_);own=[nm.index(x+s_) for x in('UpperArm','LowerArm','Hand') if x+s_ in nm];o=[i for i in range(len(nm)) if i not in own];FS[:,ua]+=FS[:,o].sum(1);FS[:,o]=0;a=w[s_]>.002;W[a]+=take(rest[a],u[si],FS)*w[s_][a][:,None]
    W/=np.maximum(W.sum(1,keepdims=True),1e-9);g=u8(m['COLOR_0']);cc=m['COLOR_0'][:,:3].astype(float)/g;col=np.percentile(cc[np.isin(l[k],[body] if cape is None else [body,cape])],62,axis=0);C_=np.repeat(col[None],z,0)*(1+.035*np.sin(rest[:,0]*9+rest[:,1]*5)*np.sin(rest[:,1]*7+rest[:,2]*4))[:,None]
    f=np.cross(rest[I[:,1]]-rest[I[:,0]],rest[I[:,2]]-rest[I[:,0]]);c=rest[I].mean(1);s=(f[:,2]*(c[:,2]-cz0))[np.abs(c[:,0])<.3].sum()
    if s<0: I=I[:,::-1]
    if thin: rest,sh=drape(b,rest,I,w,S,Y[0],H,th,nz,cz0,lab is None);C_=C_*sh[:,None]
    drop=np.isin(l[T[:,0]],[body]+([] if cape is None else [cape])+list(sl.values()));m['I']=T0[~drop].ravel().astype(np.uint32);top_=dict(m);b.add('robetop_Felt','robe_Felt',rest,I,C_,{x:W[:,i] for i,x in enumerate(nm) if W[:,i].max()>.005});return len(I)
def office(b): # the Clerk of the Guild: two white bands at the neck, and a brass chain with the hooked wand on its medal. Laid on the finished gown, so they lie on the cloth
    if 'tassel_Knit' not in b.M or 'robetop_Felt' not in b.M: return
    from folk_cloth import rays,full,near
    from folk_kin import lin,tubes
    m=b.M['robetop_Felt'];P=m['POSITION'].astype(float);V=P[m['I'].reshape(-1,3).astype(int)];V=V[V[:,:,2].min(1)<b.B['Neck'][2]];F=full(m,len(b.names));nk=b.B['Neck'];yt=P[(np.abs(P[:,0])<.06)&(P[:,2]<nk[2]-.1)][:,1].max()
    def lay(x,y,out): z=rays(V,np.asarray(x,float),np.asarray(y,float));ok=~np.isnan(z);z=np.where(ok,z,np.interp(np.arange(len(z)),np.flatnonzero(ok),z[ok]) if ok.any() else -.4);return np.stack([x,y,z-out],1)
    def put(name,Q,I,C): i,d=near(Q,P,12);w=np.exp(-d**2/(2*.08**2))+1e-9;w/=w.sum(1,keepdims=True);W=(F[i]*w[...,None]).sum(1);b.add(name,'robetop_Felt',Q,I,C,{x:W[:,j] for j,x in enumerate(b.names) if W[:,j].max()>.01})
    Q=[];I=[]
    for s in(-1,1):
        n,h=6,16;o=len(Q)*0+sum(len(q) for q in Q);v,t=np.meshgrid(np.linspace(0,1,n),np.linspace(0,1,h));x=s*(.012+v*(.055+.075*t)+.012*t);y=yt-.03-.46*t-.012*v;q=lay(x.ravel(),y.ravel(),.020);z=q[:,2].reshape(h,n);z=np.minimum.accumulate(z[::1],0)*.35+z*.65;q[:,2]=z.ravel()-.008*np.sin(np.pi*v.ravel());Q.append(q)
        for a in range(h-1):
            for c in range(n-1): i=o+a*n+c;I+=[[i,i+n,i+1],[i+1,i+n,i+n+1]] if s<0 else [[i,i+1,i+n],[i+1,i+n+1,i+n]]
    Q=np.concatenate(Q);I=np.array(I);f=np.cross(Q[I[:,1]]-Q[I[:,0]],Q[I[:,2]]-Q[I[:,0]]);I=np.where((f[:,2]>0)[:,None],I[:,::-1],I);put('tie_Linen',Q,I,np.repeat(lin('#e9e2d2')[None],len(Q),0))
    L=[];g=[];t=np.linspace(-1,1,53);x=.35*t;y=yt-.02-.90*(1-np.abs(t)**2.1);c=lay(x,y,.030);c[:,2]=np.minimum(c[:,2],np.convolve(np.pad(c[:,2],3,mode="edge"),np.ones(7)/7,"valid"));k=np.linspace(0,2*np.pi,9)
    for a in range(0,52,2): p,q=c[a],c[min(a+2,52)];d=(q-p);l=np.linalg.norm(d);d/=l;u=np.cross(d,[0,0,1.]);u/=np.linalg.norm(u);side=u if a%4 else np.cross(d,u);L.append(((p+q)/2+d*(np.cos(k)*l*.60)[:,None]+side*(np.sin(k)*.022)[:,None],np.full(9,.0068),1.))
    mid=c[26]+[0,-.105,-.012];a=np.linspace(0,2*np.pi,25);L.append((mid+np.stack([.088*np.sin(a),.088*np.cos(a),0*a],1),np.full(25,.010),1.));w=np.linspace(0,1,14);hook=np.stack([.030*np.where(w>.6,np.sin((w-.6)/.4*np.pi*1.25),0),-.058+.10*np.minimum(w/.6,1)+np.where(w>.6,.022*(1-np.cos((w-.6)/.4*np.pi*1.25)),0)*.8,np.full(14,-.010)],1);L.append((mid+hook,np.linspace(.011,.006,14),1.))
    Q,I,_,N=tubes(L,6);C=np.repeat(lin('#c8963c')[None],len(Q),0)*np.where(N%2,1.,.82)[:,None];o=len(Q);a=a[:-1];disc=np.concatenate([mid+np.stack([.084*np.sin(a),.084*np.cos(a),0*a+.004],1),[mid+[0,0,.0]]]);J=np.array([[o+24,o+i,o+(i+1)%24] for i in range(24)]);Q=np.concatenate([Q,disc]);f=np.cross(Q[J[0,1]]-Q[J[0,0]],Q[J[0,2]]-Q[J[0,0]]);J=J if f[2]<0 else J[:,::-1];put('chain_Metal',Q,np.concatenate([np.asarray(I).reshape(-1,3),J]),np.concatenate([C,np.repeat(lin('#8a5f22')[None],25,0)]))
