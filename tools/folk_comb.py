#!/usr/bin/env python3
"""python3 tools/folk_comb.py [who ...] : the hair of whoever goes bareheaded. It was made of broad flat flakes and looked like leaves on a roof (2 Jan). Same cut, same colour: the outline of the old hair is measured, and fine locks are combed over it from the crown to its edge, the strands of the sheet along every lock.
On FINISHED bodies, after folk_mend, before player_bodies, folk_bones and folk_far. One combed already is left alone. Owner: characters."""
import lzma,os,re,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_kin import Body,ss
WILD=dict(tansy=.55) # she lives in a wood: long, tangled, under a hat
NA,ND,NY=40,9,22 # round the head; over the dome; down from there
def comb(b,seed=1,many=520,male=False,wild=0.):
    from folk_cloth import full
    from scipy.ndimage import gaussian_filter1d as gf
    from scipy.spatial import cKDTree
    old=[n for n in b.M if n.startswith('hair') and n.endswith('_Hair')]
    if not old or (not wild and any(n.startswith(('hat','hood')) for n in b.M)): return False
    r=np.random.default_rng(seed);H=np.concatenate([b.M[n]['POSITION'] for n in old]).astype(float);C=np.concatenate([b.M[n]['COLOR_0'][:,:3]/(1 if b.M[n]['COLOR_0'].dtype==np.float32 else np.iinfo(b.M[n]['COLOR_0'].dtype).max) for n in old]);W=np.concatenate([full(b.M[n],len(b.names)) for n in old])
    S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);e=b.B['EyeR'];S=S[S[:,1]>e[1]-.25];c=np.array([(S[:,0].max()+S[:,0].min())/2,e[1]+.03,(S[:,2].max()+S[:,2].min())/2+.02]);lo=H[:,1].min();top=H[:,1].max()
    A=np.linspace(-np.pi,np.pi,NA,endpoint=False);F=np.linspace(.06,np.pi/2,ND);Y=np.linspace(c[1],min(lo,c[1]-.05),NY)
    d=H-c;ha=np.arctan2(d[:,0],-d[:,2]);hr=np.linalg.norm(d,axis=1);hp=np.arccos(np.clip(d[:,1]/np.maximum(hr,1e-6),-1,1));hc=np.hypot(d[:,0],d[:,2]);s=S-c;sa=np.arctan2(s[:,0],-s[:,2]);sr=np.linalg.norm(s,axis=1);sp=np.arccos(np.clip(s[:,1]/sr,-1,1));sc=np.hypot(s[:,0],s[:,2])
    near=lambda x,a,w:np.abs(np.angle(np.exp(1j*(x-a))))<w
    G=np.full((NA,ND+NY-1),np.nan)
    for i,a in enumerate(A):
        for k,f in enumerate(F):
            w=(.16/max(np.sin(f),.16))*1.3;h=(near(ha,a,min(w,3.2)))&(np.abs(hp-f)<.14)&(d[:,1]>-.02);q=(near(sa,a,min(w,3.2)))&(np.abs(sp-f)<.12)
            if h.sum()>2: G[i,k]=max(np.percentile(hr[h],58),(sr[q].max()+.02) if q.any() else 0)
        for k,y in enumerate(Y[1:]):
            h=near(ha,a,.17)&(np.abs(H[:,1]-y)<.05);q=near(sa,a,.15)&(np.abs(S[:,1]-y)<.04)
            if h.sum()>2: G[i,ND+k]=max(np.percentile(hc[h],58),(sc[q].max()+.015) if q.any() else 0)
    end=np.zeros(NA) # how far down it goes, here
    for i in range(NA):
        k=0
        while k<G.shape[1] and not np.isnan(G[i,k]): k+=1
        if wild: v=np.where(~np.isnan(G[i]))[0];k=v.max()+1 if len(v) and abs(A[i])>.5 else 2 # under a hat it begins where the hat ends; the face stays free
        end[i]=max(k-1,1)
    end=gf(end,.7,mode='wrap');filled=G.copy()
    fr=np.abs(A)<.6
    if not wild and np.isnan(G[fr][:,3:6]).mean()>.5: return False # bald on top: he stays so
    step=Y[0]-Y[1];drop=lambda v:np.where(v<8,v,8+(v-8)*.05/step);short=(np.median(end[np.abs(A)>1.2])-8)*step<(.50 if male else .30);ab=np.abs(A);rs=np.random.default_rng(seed+5);hand=1 if rs.random()<.6 else -1
    if short: # a real cut: off the brow, and (men) over the ears and down to the nape; until then everybody had the same mushroom
        edge=np.interp(ab,[0,.55,.95,1.15,1.9,2.3,3.15],[5.8,6.1,7.2,8.2,8.2,11.5,13.5] if male else [6.0,6.4,7.6,10,12,13,14])+rs.uniform(-.5,.5)*(ab<.8)+.45*hand*np.sin(A*1.4)*(ab<1.1);end=np.minimum(end,drop(edge))
    end=gf(end,.6,mode='wrap');filled=G.copy()
    for i in range(NA):
        v=np.where(~np.isnan(G[i]))[0];filled[i]=np.interp(np.arange(G.shape[1]),v,G[i][v]) if len(v) else .33
    filled[:,:4]=np.where(np.arange(4)<1,filled[:,0].mean(),filled[:,:4]);filled=gf(gf(filled,1.1,0,mode='wrap'),.9,1,mode='nearest')
    skin=np.full_like(filled,np.nan)
    for i in range(NA):
        for z in range(filled.shape[1]):
            if z<ND: h=near(sa,A[i],min(3.2,.2/max(np.sin(F[z]),.1)))&(np.abs(sp-F[z])<.14);v=sr
            else: h=near(sa,A[i],.25)&(np.abs(S[:,1]-Y[z-ND+1])<.06);v=sc
            if h.any(): skin[i,z]=np.percentile(v[h],80)
    full_=rs.uniform(.060,.095) if male else rs.uniform(.085,.12)
    for i in range(NA): # no wigs: so much hair and no more stands on the head; and at its edge it lies on the skin (short hair, and every hairline over a brow)
        for z in range(filled.shape[1]):
            if np.isnan(skin[i,z]): continue
            if short or z<ND-1: filled[i,z]=min(filled[i,z],skin[i,z]+full_*(1.25 if z<3 else 1))
            if short or (ab[i]<1.3 and (end[i]-8)*step<.1): q=ss(end[i]-(3.6 if end[i]<9 else 3.6*.06/step),end[i]+.2,z);filled[i,z]+=(skin[i,z]+.016-filled[i,z])*q
    filled=gf(filled,.7,0,mode='wrap')
    def at(a,s,lift): # a place on the outline: a round the head, s = steps from the crown
        x=(a+np.pi)/(2*np.pi)*NA;i0=np.floor(x).astype(int);fx=x-i0;s=np.clip(s,0,filled.shape[1]-1.001);k0=s.astype(int);fs=s-k0;g=lambda i,k:filled[i%NA,k];R=(g(i0,k0)*(1-fx)+g(i0+1,k0)*fx)*(1-fs)+(g(i0,k0+1)*(1-fx)+g(i0+1,k0+1)*fx)*fs+lift
        f=np.where(s<ND-1,np.interp(s,np.arange(ND),F),np.pi/2);y=np.where(s<ND-1,R*np.cos(f),np.interp(s,np.arange(ND-1,ND+NY-1),Y)-c[1]);h=np.where(s<ND-1,R*np.sin(f),R);return np.stack([c[0]+h*np.sin(a),c[1]+y,c[2]-h*np.cos(a)],-1)
    P=[];N=[];U=[];K=[];I=[];n0=0;el=lambda a:np.interp((a+np.pi)/(2*np.pi)*NA,np.arange(NA+1),np.r_[end,end[0]])
    def put(p,nn,u,k,i): # one piece of the whole
        nonlocal n0
        P.append(p);N.append(nn);U.append(u);K.append(k);I.append(i+n0);n0+=len(p)
    a=np.repeat(np.linspace(-np.pi,np.pi,37),10);t=np.tile(np.linspace(0,1,10),37);p=at(np.where(a>=np.pi,a-1e-6,a),(6.9*(1-t) if wild else 0)+t*(el(a)-.30-np.where(el(a)>8,.07/step,0)-(1.5*ss(1.2,.7,np.abs(a)) if short else .5*ss(1.2,.7,np.abs(a)))),-.012*(1+t*0)-.012*(1-t));nn=p-(c+[0,-.05,0]);nn/=np.linalg.norm(nn,axis=1,keepdims=True);i=np.array([[q*10+j,(q+1)*10+j,q*10+j+1] for q in range(36) for j in range(9)]+[[(q+1)*10+j,(q+1)*10+j+1,q*10+j+1] for q in range(36) for j in range(9)]);put(p,nn,np.stack([a*.33/.5,t*el(a)*.07/.5],1),np.full(len(p),.50),i) # what lies under: dark, whole
    L=7;t=np.linspace(0,1,L)
    for j in range(many):
        lay=j/many;a0=(j*2.399963+r.normal(0,.05)+np.pi)%(2*np.pi)-np.pi;E=el(a0);first=r.random()<.30;long_=r.uniform(.45,.80)*max(E,4);s1=E+r.uniform(-.5,.45) if r.random()<.55 else r.uniform(.45,1)*E;s0=max(.15 if first else .3,s1-long_);s0=max(s0,7.1) if wild else s0;
        if wild and s1<s0+2: continue
        sweep=r.normal(0,.09)+.10*np.sin(a0+.7)+hand*.55*ss(1.15,.2,abs(a0))*(1 if short else .35);aa=a0+sweep*t**1.3+(.035+.16*wild)*np.sin(t*r.uniform(3,6)+r.uniform(0,6))*(1 if not wild else ss(0,.4,t))
        sq=s0+(s1-s0)*t;lift=.004+.020*lay+wild*.07*r.random()*t+.012*np.sin(np.pi*t)*r.uniform(.2,1.2)-.012*t**3;ctr=at(aa,sq,lift);dirn=np.gradient(ctr,axis=0);dirn/=np.maximum(np.linalg.norm(dirn,axis=1,keepdims=True),1e-9);out=ctr-(c+[0,-.06,0]);out[:,1]*=np.where(sq>ND,.2,1);out-=(out*dirn).sum(1,keepdims=True)*dirn;out/=np.maximum(np.linalg.norm(out,axis=1,keepdims=True),1e-9);side=np.cross(dirn,out)
        wd=(r.uniform(.020,.034))*(.35+.65*ss(0,.25,t))*(1-.95*ss(.45,1,t)**1.3);ln=np.r_[0,np.cumsum(np.linalg.norm(np.diff(ctr,axis=0),axis=1))];j0=r.uniform(0,1,2)
        p=np.stack([ctr-side*wd[:,None]-out*.008,ctr+out*(.25*wd)[:,None],ctr+side*wd[:,None]-out*.008],1).reshape(-1,3);nn=np.stack([out*.80-side*.6,out,out*.80+side*.6],1).reshape(-1,3);nn/=np.linalg.norm(nn,axis=1,keepdims=True);u=np.stack([np.stack([(q*wd)/.5+j0[0],ln/.5+j0[1]],1) for q in(-1,0,1)],1).reshape(-1,2)
        i=np.array([x for q in range(L-1) for o in(0,1) for x in((q*3+o,(q+1)*3+o,q*3+o+1),(q*3+o+1,(q+1)*3+o,(q+1)*3+o+1))]);tone=r.uniform(.74,1.22);put(p,nn,u,np.repeat(tone*(.72+.34*ss(0,.5,t)),3),i)
    P=np.concatenate(P);N=np.concatenate(N);U=np.concatenate(U);K=np.concatenate(K);I=np.concatenate(I);f=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);bad=(f*N[I].mean(1)).sum(1)<0;I[bad]=I[bad][:,::-1]
    cs=[]
    for n,m in b.M.items():
        if n.startswith('head') and n.endswith('_Skin'): p=m['POSITION'];cs.append(m['COLOR_0'][(np.abs(p[:,1]-e[1]+.14)<.06)&(np.abs(p[:,0])>.06)&(np.abs(p[:,0])<.16)&(p[:,2]-c[2]<-.1)][:,:3]/(1 if m['COLOR_0'].dtype==np.float32 else np.iinfo(m['COLOR_0'].dtype).max))
    md=np.median(np.concatenate(cs),0)
    for n,m in b.M.items(): # the shadow of the old fringe was painted on the skin: off with it wherever skin shows now
        if not (n.startswith('head') and n.endswith('_Skin')): continue
        p=m['POSITION'].astype(float);g=1 if m['COLOR_0'].dtype==np.float32 else np.iinfo(m['COLOR_0'].dtype).max;q=m['COLOR_0'][:,:3].astype(float)/g;d_=p-c;a_=np.arctan2(d_[:,0],-d_[:,2]);ph=np.arccos(np.clip(d_[:,1]/np.maximum(np.linalg.norm(d_,axis=1),1e-6),-1,1))
        st=np.where(d_[:,1]>0,np.interp(ph,F,np.arange(ND)),ND-1+np.maximum(-d_[:,1],0)/step);open_=ss(-.9,.1,st-el(a_))*np.maximum(ss(.0,.08,p[:,1]-e[1]-.02),ss(.112,.138,np.abs(p[:,0]))*ss(-.34,-.24,p[:,1]-e[1]))*(d_[:,2]<.12)
        l=q@[.3,.6,.1];ml=md@[.3,.6,.1];k=(open_*ss(.97,.80,l/ml))[:,None];tgt=md*(.97+.06*np.minimum(l/ml,1))[:,None];m['COLOR_0'][:,:3]=np.round((q+(tgt-q)*k)*g).astype(m['COLOR_0'].dtype) if g>1 else q+(tgt-q)*k
    col=np.median(C,0);col=col+(C[C@[.3,.6,.1]>np.median(C@[.3,.6,.1])].mean(0)-col)*.5;_,o=cKDTree(H).query(P,k=3);w=W[o].mean(1)
    like=old[0];b.add('comb_Hair',like,P,I,np.clip(K[:,None]*col,0,1),{n:w[:,z] for z,n in enumerate(b.names) if w[:,z].max()>.001});m=b.M['comb_Hair'];g=lambda x:1 if x.dtype==np.float32 else np.iinfo(x.dtype).max;lk=b.M[like]
    for k in lk:
        if isinstance(lk[k],np.ndarray) and k not in('I','POSITION'): m.setdefault(k,np.zeros((len(P),lk[k].shape[1]),lk[k].dtype))
    nt=m['NORMAL'];m['NORMAL']=(N*g(nt)).astype(nt.dtype);m['TEXCOORD_0']=U.astype(np.float32);m['_n']['TEXCOORD_0']=False
    ct=b.M[like]['COLOR_0'];q=m['COLOR_0'] if 'COLOR_0' in m else None
    b.drop(*[n for n in b.M if (n.startswith('hair') and n.endswith('_Hair')) or n.startswith('locks')]);b.M['hair_Hair']=b.M.pop('comb_Hair');return True
if __name__=='__main__':
    WAY=open('src/shared/PeopleWay.luau').read()
    for w in sys.argv[1:] or re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M):
        p=f'assets/people/{w}.glb.xz';b=Body(lzma.open(p).read());g=b.j.setdefault('asset',{}).get('generator','')
        if 'combed' in g or w.startswith('mate'): continue
        n0=sum(len(m['I'])//3 for m in b.M.values())
        if comb(b,sum(map(ord,w)),male=bool(re.search(r'^\t'+w+r' = \{.*male = true',WAY,re.M)),wild=WILD.get(w,0.)):
            b.j['asset']['generator']=g+' combed'
            with lzma.open(p,'wb',preset=9) as q:q.write(b.bytes())
            print(w,n0,'->',sum(len(m['I'])//3 for m in b.M.values()),flush=True)
