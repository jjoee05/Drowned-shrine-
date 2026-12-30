"""THE PLAYER'S OWN HANDS, one skin that bends (people chat, 30 Dec). python3 people/hands.py → assets/people/hand_right.glb.xz, hand_left.glb.xz, build/geo/hand_skin_*.json (for the preview).
The hand of the MakeHuman body (CC0, a shape only: no picture is used or sent), warped joint for joint onto Shared/HandBones, so every pose of Shared/CraftWalk still fits, then cut fine, given its wrinkles, sinews and veins and
painted on its corners. Bones as in art/models/hands_fine.mjs plus one HALF bone at each joint (IndexH1 ...: half of that joint's turn, set by client/HandRig), which keeps a bent knuckle round."""
import os,sys,re,json,lzma
os.environ.setdefault('MPFB','/home/claude/makehumancommunity/mpfb2/src/mpfb/data')
sys.path[:0]=['people','beasts']
import numpy as np,fast_simplification as FS
from scipy.interpolate import RBFInterpolator
from scipy.spatial import cKDTree
import body as B
from core import A,unit,ss,fbm,noise,split,save
R=np.random.RandomState(3)
# ── our joints, as the choreography knows them
L_=open('src/shared/HandBones.luau').read();V=lambda s:[np.array([float(x) for x in q.split(',')]) for q in re.findall(r'Vector3\.new\(([^)]*)\)',s)]
HB={}
for m in re.finditer(r'\{ name = "(\w+)", at = \{(.*?)\}, r = \{(.*?)\}, axis = \{(.*?)\}, back = \{(.*?)\}',L_): HB[m[1]]=dict(at=V(m[2]),r=[float(x) for x in m[3].split(',')],back=V(m[5]))
NAMES=['Thumb','Index','Middle','Ring','Pinky']
# ── the body's hand
v0,vt,f,ft,g=B.base();v=v0.copy()
for t,w in(('macrodetails/caucasian-male-young',.7),('macrodetails/caucasian-male-old',.3),('macrodetails/universal-male-young-averagemuscle-averageweight',.7),('macrodetails/universal-male-old-averagemuscle-averageweight',.3)): B.target(v,t,w)
v=v*np.array([-1,1,-1]);G={}
for i,q in enumerate(g): G.setdefault(q,set()).update(f[i])
JN=lambda n:v[sorted(G['joint-r-'+n])].mean(0)
raw=json.load(open(B.D+'/rigs/standard/weights.game_engine.json'))['weights'];BO=['lowerarm','hand']+[f'{n.lower()}_0{k}' for n in NAMES for k in(1,2,3)]
W=np.zeros((len(v),len(BO)))
for j,b in enumerate(BO):
    for a,x in raw[b+'_r']: W[a,j]+=x
wr=JN('hand');P={(n,k):JN(f'finger-{i+1}-{k}') for i,n in enumerate(NAMES) for k in(1,2,3,4)}
mid=unit(P['Middle',1]-wr);wide=P['Index',1]-P['Pinky',1];wide=unit(wide-mid*(wide@mid)) # towards the thumb
back=np.cross(wide,mid);sel=[i for i,q in enumerate(f) if g[i]=='body' and W[q].sum(1).min()>.6 and np.linalg.norm(v[q].mean(0)-wr)<3.5 and (v[q].mean(0)-wr)@mid>-.62]
# which side is the back? the finger tips curl away from it
tipbend=sum((P[n,4]-P[n,1])@back for n in NAMES[1:]);back=back if tipbend<0 else -back
used=sorted({a for i in sel for a in f[i]});ix={a:i for i,a in enumerate(used)};X=v[used];F=[[ix[a] for a in f[i]] for i in sel];w=W[used];w/=w.sum(1,keepdims=True)
# ── warp: palm by a soft bend through its joints, each finger bone by a turn and a stretch
s0=np.linalg.norm(HB['Middle']['at'][0])/np.linalg.norm(P['Middle',1]-wr);M0=np.stack([back,wide,-mid]) # x back, y thumb, z towards the elbow
base=lambda p:(p-wr)@M0.T*s0
src=[wr,wr-mid*.35];dst=[A(0,0,0),A(0,0,.35*s0)]
for n in NAMES: src.append(P[n,1]);dst.append(HB[n]['at'][0])
th=.10/s0
for p,q in list(zip(src,dst)):
    for d in(back,-back): src.append(p+d*th*1.0);dst.append(q+A(.10*np.sign(d@back),0,0))
rbf=RBFInterpolator(np.array([base(p) for p in src]),np.array(dst)-np.array([base(p) for p in src]),kernel='thin_plate_spline',smoothing=.0004)
palm=lambda p:base(p)+rbf(base(p))
Y=np.zeros_like(X);Y+=(w[:,0]+w[:,1])[:,None]*palm(X)
for i,n in enumerate(NAMES):
    q=HB[n]
    # which way does the nail look: across the tip it is wider than deep
    tp=X[w[:,2+i*3+2]>.9];ax=unit(P[n,4]-P[n,3]);c=tp-tp.mean(0);c=c-(c@ax)[:,None]*ax;ev,U=np.linalg.eigh(c.T@c);wd=U[:,2]
    for k in(1,2,3):
        a,b=P[n,k],P[n,k+1];t=unit(b-a);A0,B0=q['at'][k-1],q['at'][k];T=unit(B0-A0);bk=unit(q['back'][k-1]-T*(q['back'][k-1]@T))
        if n=='Thumb': bm=np.cross(wd,t);bm*=np.sign(bm@(wide*.6+back*.8))
        else: bm=back
        bm=unit(bm-t*(bm@t));m=w[:,2+i*3+k-1]>.75;d=X[m]-a;d=d-(d@t)[:,None]*t;rm=np.median(np.linalg.norm(d,axis=1));fit={1:.93,2:.92,3:.79 if n=='Thumb' else .84}[k];ro=(q['r'][k-1]+q['r'][k])/2*fit
        sr=ro/rm;sl=np.linalg.norm(B0-A0)/np.linalg.norm(b-a)
        Mm=np.stack([bm,np.cross(bm,t),t]);Mo=np.stack([bk,np.cross(bk,T),T]);p=(X-a)@Mm.T*A(sr,sr,sl)
        Y+=w[:,2+i*3+k-1][:,None]*(p@Mo+A0-bk*((q['r'][k-1]+q['r'][k])/2*(.96-fit)))
# ── finer: Catmull-Clark, twice
def cc(Y,F,w):
    n=len(Y);E={};fc=[];at=np.c_[Y,w]
    fp=np.array([at[q].mean(0) for q in F]);ef={}
    for i,q in enumerate(F):
        for a,b in zip(q,q[1:]+q[:1]): ef.setdefault((min(a,b),max(a,b)),[]).append(i)
    ek=list(ef);en={e:n+len(F)+i for i,e in enumerate(ek)};ep=np.array([(at[a]+at[b]+fp[ef[a,b][0]]+fp[ef[a,b][1]])/4 if len(ef[a,b])==2 else (at[a]+at[b])/2 for a,b in ek])
    Fs=np.zeros_like(at);Es=np.zeros_like(at);k=np.zeros(n);ke=np.zeros(n);Bs=np.zeros_like(at);kb=np.zeros(n)
    for i,q in enumerate(F):
        for a in q: Fs[a]+=fp[i];k[a]+=1
    for a,b in ek:
        m=(at[a]+at[b])/2
        for c in(a,b): Es[c]+=m;ke[c]+=1
        if len(ef[a,b])<2:
            for c in(a,b): Bs[c]+=m;kb[c]+=1
    k=np.maximum(k,1)[:,None];ke=np.maximum(ke,1)[:,None];nv=(Fs/k+2*Es/ke+(k-3)*at)/k;m=kb>0;nv[m]=(Bs[m]/kb[m][:,None]+at[m])/2
    o=np.r_[nv,fp,ep];FF=[]
    for i,q in enumerate(F):
        for j,a in enumerate(q): b,p=q[(j+1)%len(q)],q[j-1];FF.append([a,en[min(a,b),max(a,b)],n+i,en[min(a,p),max(a,p)]])
    return o[:,:3],FF,o[:,3:]
Y0,F0=Y.copy(),F
for _ in range(2): Y,F,w=cc(Y,F,w)
T=np.array([t for q in F for t in((q[0],q[1],q[2]),(q[0],q[2],q[3]))])
def normals(p,t):
    n=np.zeros_like(p);fn=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])
    for k in range(3): np.add.at(n,t[:,k],fn)
    return unit(n)
N=normals(Y,T);c0=Y.mean(0)
if ((Y-c0)*N).sum()<0: T=T[:,::-1];N=-N
E1=lambda a:np.exp(-a*a)
# ── where on the hand is each corner: finger, how far along, how far round
def local(n,k,p): q=HB[n];a,b=q['at'][k-1],q['at'][k];t=unit(b-a);bk=unit(q['back'][k-1]-t*(q['back'][k-1]@t));d=p-a;r0,r1=q['r'][k-1],q['r'][k];h=d@t;L=np.linalg.norm(b-a);return d@bk,d@np.cross(bk,t),h,L,r0,r1
def line(p,pts): # distance to a line drawn on the palm or the back, in y and z
    m=np.full(len(p),9.);
    for a,b in zip(pts,pts[1:]):
        a,b=np.array(a),np.array(b);d=b-a;t=np.clip(((p[:,1:]-a)@d)/(d@d),0,1);m=np.minimum(m,np.linalg.norm(p[:,1:]-a-t[:,None]*d,axis=1))
    return m
def nailmask(p,Nn): # 0 outside, 1 on the nail; and how far along it
    out=np.zeros(len(p));al=np.zeros(len(p));ed=np.zeros(len(p))
    for i,n in enumerate(NAMES):
        u,c,h,L,r0,r1=local(n,3,p);wf=w_[:,2+i*3+2]>.5;r=r1*.93;e=(np.abs(c/(r*.70))**2.8+np.abs((h-(L-r*.02))/(r*.98))**2.8)**(1/2.8);m=wf&(u>r*.25)
        out=np.where(m,ss(1.03,.95,e),out);al=np.where(m,(h-(L-r*.02))/(r*.98),al);ed=np.where(m,E1((e-1.07)/.09),ed)
    return out,al,ed
def detail(p,Nn,w):
    d=np.zeros(len(p));
    fold=np.zeros(len(p));red=np.zeros(len(p));blue=np.zeros(len(p));palmw=w[:,1]+w[:,0]
    for i,n in enumerate(NAMES):
        for k in(1,2,3):
            if k==1: continue
            u,c,h,L,r0,r1=local(n,k,p);near=E1(h/(r0*1.15))*(w[:,2+i*3+k-1]+w[:,2+i*3+k-2 if k>1 else 1]).clip(0,1);up=ss(-.05,.6,u/r0)*near;dn=ss(.0,.6,-u/r0)*near;wob=.07*np.sin(c/r0*2.6+i*1.7+k)+.05*noise(p*22,i)
            for a,s in((-.52,.5),(-.33,.8),(-.13,1),(.06,1),(.26,.8),(.47,.5)): # the skin that is too long for a straight finger
                q=E1((h/r0-a-wob*(1+a))/.055)*up*ss(1.05,.35,np.abs(c)/r0)*s;d-=.05*r0*q;fold+=.55*q
            red+=.75*up*E1(h/(r0*.8))
            for a,s in((.02,1),(.22,.55)): q=E1((h/r0-a-wob*.4)/.06)*dn*s;d-=.085*r0*q;fold+=.9*q
        u,c,h,L,r0,r1=local(n,1,p)
        if n!='Thumb': q=E1((h-L*.36)/(r0*.075))*ss(0,.6,-u/r0)*w[:,2+i*3];d-=.07*r0*q;fold+=.8*q
        u,c,h,L,r0,r1=local(n,3,p);red+=.55*ss(L*.2,L*.95,h)*w[:,2+i*3+2]
    x,y,z=p.T;up=ss(.15,.7,Nn[:,0])*palmw;dn=ss(.05,.6,-Nn[:,0])*palmw
    for c,s in(([(-.27,-.62),(-.12,-.72),(.08,-.77),(.22,-.8)],1),([(-.2,-.44),(0,-.56),(.18,-.66),(.29,-.68)],1),([(.03,-.1),(.02,-.34),(.1,-.52),(.28,-.67)],1.2)):
        q=E1((line(p,c)+.014*noise(p*6,4))/.012)*dn*s;d-=.008*q;fold+=.6*q
    for o in(-.03,.02,.05): q=E1((z-o-.01*noise(p*9,2))/.008)*(dn+.3*up);d-=.005*q;fold+=.5*q
    for n in NAMES[1:]: # sinews fan out from the wrist, and the big knuckles
        a=HB[n]['at'][0];q=E1(line(p,[(a[1]*.42,-.2),(a[1],a[2]+.1)])/.03)*up*ss(-.12,-.4,z);d+=.013*q
        kn=E1(np.hypot((y-a[1])/.08,(z-a[2]-.01)/.1))*ss(.2,.8,Nn[:,0]);d+=.014*kn;red+=.7*kn
        for o in(-.055,-.02,.012,.05): q=E1((z-a[2]-o-.012*np.sin((y-a[1])*38+a[1]*9)-.008*noise(p*20,6))/.0085)*E1((y-a[1])/.062)*ss(.2,.8,Nn[:,0]);d-=.0045*q;fold+=.42*q
    for c,s in(([(.02,.1),(.05,-.14),(.0,-.3),(.155,-.46),(.165,-.74)],1),([(0,-.3),(-.075,-.46),(-.0,-.74)],.8),([(-.075,-.46),(-.16,-.7)],.6)): q=E1((line(p,c)+.012*noise(p*8,8))/.021)*up*s;d+=.0085*q;blue+=.8*q
    d+=.0035*fbm(p*7,2)+.0016*noise(p*44,3)-.0012*np.abs(noise(p*70,5))
    dnall=ss(.1,.7,-Nn[:,0]);return d,fold,red,blue,dnall
w_=w;nm,al,ed=nailmask(Y,N);d,fold,red,blue,dn=detail(Y,N,w);rt=np.array([.0])
# nails: a smooth curved plate, a little proud of its bed
tipR=np.zeros(len(Y));
for i,n in enumerate(NAMES): tipR+=w[:,2+i*3+2]*HB[n]['r'][3]
d=d*(1-nm)+nm*tipR*(.055+.03*ss(.6,1,al))-ed*tipR*.13;Z=Y+N*d[:,None]
# ── the count: as many triangles as two meshes hold, thickest where it matters
dense=len(T);Zs,Ts=FS.simplify(Z.astype(np.float32),T.astype(np.int32),target_count=38000,agg=4);Zs=Zs.astype(float);j=cKDTree(Z).query(Zs,k=3);wt=1/(j[0]+1e-6);wt/=wt.sum(1,keepdims=True);pick=lambda a:(a[j[1]]*(wt[:,:,None] if a.ndim==2 else wt)).sum(1)
Nz=normals(Z,T);Nn=unit(pick(Nz)*.6+normals(Zs,Ts)*.4*np.sign((normals(Zs,Ts)*pick(Nz)).sum(1,keepdims=True)))
if (np.cross(Zs[Ts[:,1]]-Zs[Ts[:,0]],Zs[Ts[:,2]]-Zs[Ts[:,0]])*Nn[Ts[:,0]]).sum()<0: Ts=Ts[:,::-1]
# ── paint
fold,red,blue,dn,nm,al,ed,W2=[pick(a) for a in(fold,red,blue,dn,nm,al,ed,w)]
def mul(c,m,k): return c*(1+(np.array(m)-1)*np.clip(k,0,1)[:,None])
c=np.tile(np.array([.79,.595,.475]),(len(Zs),1));m1=fbm(Zs*7,11);m2=noise(Zs*30,12);m3=noise(Zs*85,13)
c=c*(1+.07*m1+.045*m2+.03*m3)[:,None];c=mul(c,[1.04,.93,.9],.5+.9*fbm(Zs*4,14)) # blotches, as living skin has
c=mul(c,[1.06,1.0,.98],dn*.7);c=mul(c,[1.0,.76,.70],red*.75);c=mul(c,[.84,.93,1.0],blue*.7);c=mul(c,[.62,.42,.36],fold*.85)
fr=np.zeros(len(Zs));spots=R.rand(46,3)*A(.12,.5,.95)+A(.08,-.25,-.95);ds,_=cKDTree(spots).query(Zs);c=mul(c,[.80,.66,.56],E1(ds/.012)*ss(.2,.7,Nn[:,0])*.6) # freckles
stain=ss(.25,.6,fbm(Zs*9,21))*dn*(W2[:,2:].sum(1));c=mul(c,[.72,.58,.46],stain*.4) # varnish, never quite washed off
nail=np.tile(np.array([.86,.63,.55]),(len(Zs),1))*(1+.02*np.sin(Zs[:,1:2]*900));nail=mul(nail,[1.07,1.2,1.24],E1((al+.95)/.3));nail=mul(nail,[1.04,1.26,1.32],ss(.62,.76,al));nail=mul(nail,[.55,.45,.4],ss(.9,1.0,al)*.5)
c=c*(1-nm[:,None])+nail*nm[:,None];c=mul(c,[.62,.42,.36],ed*.85)
# the shade between the fingers and under the cuff: how much sky each corner sees
from numpy.linalg import norm
H=unit(R.normal(size=(40,3)));tr=cKDTree(Zs);occ=np.zeros(len(Zs))
for q in range(1,6):
    s=.028*q;pp=Zs+Nn*s*1.2;dd,ii=tr.query(pp);inside=((pp-Zs[ii])*Nn[ii]).sum(1);occ+=np.clip((s*1.2-np.where(inside<0,0,dd))/(s*1.2),0,1)/5
c=c*(1-.55*np.clip(occ,0,1))[:,None]
# ── bones, half bones
JO={'Root':A(0,0,0),'Forearm':A(0,0,0),'Hand':A(0,0,0)};PA={'Root':None,'Forearm':'Root','Hand':'Root'}
for n in NAMES:
    for k in(1,2,3): JO[n+str(k)]=HB[n]['at'][k-1];PA[n+str(k)]='Hand' if k==1 else n+str(k-1)
    for k in(1,2,3): JO[f'{n}H{k}']=HB[n]['at'][k-1];PA[f'{n}H{k}']='Hand' if k==1 else n+str(k-1)
BN=list(JO);WW=np.zeros((len(Zs),len(BN)));WW[:,2]=W2[:,1]+W2[:,0]*(Zs[:,2]<.12);WW[:,1]=W2[:,0]*(Zs[:,2]>=.12)
for i,n in enumerate(NAMES):
    a=[WW[:,2]]+[W2[:,2+i*3+k] for k in(0,1,2)]
    for k in(1,2,3):
        lo,hi=a[k-1],a[k];h=2*np.minimum(lo,hi)*.92
        if k==1:
            tot=W2[:,2:].reshape(len(Zs),5,3)[:,i].sum(1);h=h*(tot>.02)
        a[k-1]=lo-h/2;a[k]=hi-h/2;WW[:,BN.index(f'{n}H{k}')]+=h
    WW[:,2]=a[0]
    for k in(1,2,3): WW[:,BN.index(n+str(k))]+=a[k]
WW=np.maximum(WW,0);t=np.argsort(-WW,1)[:,4:];np.put_along_axis(WW,t,0,1);WW/=WW.sum(1,keepdims=True)
os.makedirs('build/geo',exist_ok=True)
for side,x in(('right',1),('left',-1)):
    S=A(x,1,1);t=Ts if x>0 else Ts[:,::-1];jo={k:q*S for k,q in JO.items()};q=dict(v=Zs*S,n=Nn*S,c=np.clip(c,0,1),W=WW,i=t)
    o=f'assets/people/hand_{side}.glb';save(o,split(q,'hand','Skin'),jo,PA,1.0);open(o+'.xz','wb').write(lzma.compress(open(o,'rb').read(),preset=9));os.remove(o)
    b4=np.argsort(-WW,1)[:,:4];json.dump(dict(bones=[[k,PA[k],*[round(float(z),5) for z in jo[k]]] for k in BN],p=np.round(q['v'],5).ravel().tolist(),n=np.round(q['n'],3).ravel().tolist(),c=np.round(q['c'],3).ravel().tolist(),i=t.ravel().tolist(),b=b4.ravel().tolist(),w=np.round(np.take_along_axis(WW,b4,1),3).ravel().tolist()),open(f'build/geo/hand_skin_{side}.json','w'))
print('dense',dense,'corners',len(Zs),'triangles',len(Ts),'lo',Zs.min(0).round(2),'hi',Zs.max(0).round(2))
