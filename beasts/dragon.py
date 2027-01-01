"""The dragon: a monitor lizard's body, a crocodile's hide and jaw, a bat's wings, old and scarred. python3 beasts/dragon.py [cinder|tempest|pale] → assets/people/dragon.glb, dragon_tempest.glb, dragon_pale.glb. 74 studs.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
KIND=sys.argv[1] if len(sys.argv)>1 else 'cinder';k=Kit('dragon',21);J,R,BN=k.J,k.R,k.BN
PAL=dict(cinder=('#2a100d','#571c15','#8c3a28','#d2b57e','#4d120b','#b83c1e','#d98a22','#7a3a08'),tempest=('#33383a','#525a5c','#767f80','#c4cec8','#2d4450','#5b8394','#c9d6d2','#4f8396'),pale=('#8d877b','#aba393','#c4bba8','#e6dcc4','#7d6a60','#b49a8b','#cfd3d0','#9aa3a0'))[KIND]
DK,MD,LT,BE,W0,W1=[hexc(h) for h in PAL[:6]]
sx=lambda p,s:A(p[0]*s,p[1],p[2])
B=Body()
B.egg((0,12.0,-5.3),(5.7,6.6,6.9),flow=(0,-.05,1)).egg((0,12.4,2.4),(4.0,4.2,7),2.5,flow=(0,0,1)).egg((0,12.7,8.2),(3.8,3.7,4.6),2.5,flow=(0,0,1)).cone((0,16.4,-7),(0,15.3,9),1.7,1.4,2.2,flow=(0,0,1))
B.both(lambda s:B.egg((3.3*s,12.9,-8.2),(3.1,4.3,3.6),1.6,flow=(0,-.3,1))) # the great muscles of the breast, one each side
NK=[J['Chest']+A(0,.4,-5)]+[J[f'Neck{i}'] for i in range(1,7)]+[J['Head']];NR=[5.0,4.3,3.6,3.05,2.64,2.3,2.02,1.78]
for i in range(7): B.cone(NK[i],NK[i+1],NR[i],NR[i+1],1.6 if i<2 else .8,flow=tuple(NK[i]-NK[i+1]))
TL=[J['Hips']+A(0,.2,0)]+[J[f'Tail{i}'] for i in range(1,9)]+[A(0,4.9,40.6),A(0,5.4,43.4)];TR=[3.5,3.0,2.5,2.0,1.6,1.25,.96,.72,.52,.35,.17]
for i in range(10): B.cone(TL[i],TL[i+1],TR[i],TR[i+1],1.0 if i<2 else .5,flow=tuple(TL[i+1]-TL[i]))
def limbs(s):
    a=lambda n:sx(J[n+'R'],s)
    B.cone(sx((2.4,14.6,-5.8),s),a('Shoulder'),3.6,3.7,1.8,flow=(0,-1,.4)).cone(a('Shoulder'),a('Elbow'),3.5,1.95,1.3,flow=(0,-1,.3)).egg(sx((4.7,9.8,-5.8),s),(1.6,2.5,1.7),.8,flow=(0,-1,.2)).cone(a('Elbow'),a('Hand'),1.78,1.02,.8,flow=(0,-1,-.3)).cone(a('Hand'),sx((4.9,1.0,-7.4),s),1.05,1.0,.4,flow=(0,-1,-.6))
    B.cone(sx((2.2,14.2,9),s),a('Hip'),2.8,3.7,1.8,flow=(0,-1,0)).cone(a('Hip'),a('Knee'),3.7,2.0,1.5,flow=(0,-1,-.4)).cone(a('Knee'),a('Hock'),1.9,1.05,.8,flow=(0,-1,.6)).egg(sx((4.9,6.9,6.6),s),(1.4,2.1,1.8),.7,flow=(0,-1,.5)).cone(a('Hock'),a('Toes'),1.05,1.0,.5,flow=(0,-1,-.6))
    # wing arm: shoulder muscle, long bones, the web of skin in front of the elbow
    B.cone(sx((2.0,16.0,-4),s),a('Arm'),1.7,1.5,1.6,flow=(s,0,0)).cone(a('Arm'),a('Fore'),1.35,.82,.9,flow=(s,0,.5)).egg(sx((5.8,16.6,-2.6),s),(2.3,.95,1.3),.8,flow=(s,0,.6),rot=(0,-.75*s,0)).cone(a('Fore'),a('Wrist'),.85,.58,.5,flow=(s,0,-.5)).egg(sx((14,16.6,.0),s),(2.6,.72,.8),.6,flow=(s,0,-.5),rot=(0,.63*s,0)).egg(a('Wrist'),(.95,.7,.9),.4,flow=(s,0,0))
B.both(limbs)
TOE=[]
for s,q in((1,'R'),(-1,'L')):
    for foot,c,l in(('Hand',sx((4.9,.75,-7.3),s),2.3),('Toes',sx((4.8,.75,7.0),s),2.6)):
        for i,an in enumerate((-.62,-.18,.22,.68)):
            d=A(np.sin(an+.06*s),0,-np.cos(an));L=l*(1,1.12,1.08,.86)[i];p0=c+d*.25;p1=c+d*L*.5+A(0,.28,0);p2=c+d*L+A(0,-.12,0);B.cone(p0,p1,.74,.60,.35,flow=tuple(d)).cone(p1,p2,.60,.48,.2,flow=tuple(d));TOE.append((foot+q,p2,d))
        if foot=='Hand': d=A(-s*.5,0,.8);B.cone(c+d*.2,c+d*1.2+A(0,.1,0),.45,.34,.3,flow=tuple(d));TOE.append((foot+q,c+d*1.2+A(0,.1,0),unit(d)))
# ── the head: a long flat skull, ridges, a jaw with muscle
H=Body();H.cone((0,25.2,-25.4),(0,25.3,-28.2),1.75,1.75,.8,flow=(0,0,1)).egg((0,25.6,-28.4),(1.95,1.35,2.3),.8,flow=(0,.1,1)).cone((0,25.4,-29.4),(0,25.05,-34.9),1.42,.98,.8,flow=(0,.1,1),sq=((0,1,0),.80)).egg((0,25.1,-35.0),(1.12,.70,.95),.5,flow=(0,0,1))
H.both(lambda s:H.cone((.95*s,26.05,-32.2),(1.75*s,26.75,-28.6),.22,.50,.5,flow=(0,.2,1)).cone((1.75*s,26.75,-28.6),(2.0*s,26.3,-27.0),.5,.55,.5,flow=(0,0,1)).cone((.55*s,26.1,-31.2),(.62*s,25.75,-34.6),.26,.30,.35,flow=(0,0,1)).egg((.62*s,25.62,-35.15),(.42,.34,.5),.25,flow=(0,.3,1)).cone((1.15*s,24.85,-34.6),(1.75*s,24.95,-29.4),.34,.42,.4,flow=(0,0,1)).egg((1.85*s,25.0,-27.6),(.85,1.15,1.6),.7,flow=(0,0,1)))
H.both(lambda s:H.cone((1.05*s,26.30,-31.7),(2.02*s,26.56,-29.9),.20,.40,.22,flow=(0,.1,1)).cone((2.02*s,26.56,-29.9),(2.10*s,26.40,-28.3),.40,.34,.25,flow=(0,0,1)).cone((1.0*s,25.35,-31.9),(1.95*s,25.10,-29.0),.20,.42,.3,flow=(0,0,1))) # brow like a ledge, and a cheekbone under it
H.both(lambda s:H.egg((2.0*s,25.80,-29.72),(.66,.40,.60),.16,cut=True).egg((.66*s,25.72,-35.62),(.17,.13,.24),.08,cut=True))
H.cone((0,23.9,-28.5),(0,24.1,-35.6),.95,.55,.3,cut=True,sq=((0,1,0),.55)) if 0 else None
JW=Body();JW.both(lambda s:JW.cone((1.55*s,24.18,-27.0),(.66*s,24.08,-34.7),.72,.42,.4,flow=(0,0,1))).egg((0,23.85,-30.5),(1.25,.55,3.9),.6,flow=(0,0,1)).egg((0,24.05,-34.7),(.86,.46,.74),.4,flow=(0,0,1)).egg((0,23.7,-27.0),(1.5,.9,1.4),.6,flow=(0,0,1))
print('flesh');lo,hi=(-24.5,.05,-26.8),(24.5,19,44)
def big(h,t=None): # in three blocks would tear; the wings are thin, so one grid
    return mesh(B,(-24.5,.05,-27.5),(24.5,28.5,44.2),h,t)
v,n,f=big(.34,19000);vf,nf,ff=v,n,f
hv,hn,hf=mesh(H,(-3.6,22.6,-37),(3.6,28.6,-24.6),.13,15000);jv,jn,jf=mesh(JW,(-3,22.2,-36),(3,25.4,-24.6),.13,8000)
# ── weights
g={'Hips':((0,12.7,7),(0,12.7,9.5),2.7),'Belly':((0,12.8,1),(0,12.8,4.5),3.2),'Chest':((0,13.4,-7.4),(0,13.4,-2.5),3.6)};SD=lambda s:(lambda p:ss(.2,2.2,p[:,0]*s))
for i in range(1,7): g[f'Neck{i}']=(NK[i],NK[i+1]*.9+NK[i]*.1,NR[i]*.8)
for i in range(1,9): g[f'Tail{i}']=(TL[i],TL[i+1] if i<8 else TL[10],TR[i]*.8)
g['Head']=((0,25.2,-27.4),(0,25.2,-29),1.5)
for s,q in((1,'R'),(-1,'L')):
    a=lambda n:J[n+q];w=(lambda p,s=s:ss(1.2,3.6,p[:,0]*s)*ss(14.0,15.6,p[:,1]));lw=(lambda p,s=s:ss(.4,2.4,p[:,0]*s)*ss(15.8,14.4,p[:,1]))
    g.update({'Shoulder'+q:(a('Shoulder'),a('Elbow')+A(0,.8,-.5),1.6,lw),'Elbow'+q:(a('Elbow'),a('Hand')+A(0,.8,0),1.0,lw),'Hand'+q:(a('Hand')-A(0,.4,0),a('Hand')+A(0,-1.4,-1.8),.8,lw),'Hip'+q:(a('Hip'),a('Knee')+A(0,.9,.8),2.1,lw),'Knee'+q:(a('Knee'),a('Hock')+A(0,.8,-1),1.1,lw),'Hock'+q:(a('Hock'),a('Toes')+A(0,.8,.7),.75,lw),'Toes'+q:(a('Toes')-A(0,.3,0),a('Toes')+A(0,-.6,-2),.8,lw),'Arm'+q:(a('Arm')+A(.6*s,0,0),a('Fore')*.88+a('Arm')*.12,1.0,w),'Fore'+q:(a('Fore'),a('Wrist')*.9+a('Fore')*.1,.7,w),'Wrist'+q:(a('Wrist'),a('Wrist')+A(.3*s,0,0),.6,w)})
W=lambda p:weights(p,BN,g,3.,.06)
# ── colours: slate back, a broken pattern of bands, dust in the hollows, belly like old ivory; scars
AX=np.array(NK[::-1]+TL[1:]) # the line of the spine
def belly(p,N): z=p[:,2];return ss(-.45,-.80,N[:,1])*(np.abs(p[:,0])<4)*((z<14)|(z>14)) if N is not None else 0*z
def hide(p,N):
    a=fbm(p*.16,3);b=fbm(p*.7,5);band=ss(.05,.5,np.sin(p[:,2]*.55+2.2*a)+.5*b)*.7;c=mix(np.repeat(DK[None],len(p),0),np.repeat(MD[None],len(p),0),np.clip(.45+.9*b+.2*a,0,1));c=mix(c,np.repeat(DK[None]*.7,len(p),0),band*.75);top=ss(.2,.9,N[:,1]);c=mix(c,np.repeat((DK*.8)[None],len(p),0),top*.55);c=mix(c,np.repeat(LT[None],len(p),0),np.clip(ss(.1,-.6,N[:,1])*.5+.25*ss(.2,.6,a),0,1));be=belly(p,N)*(np.abs(p[:,0])<3.6)
    c=mix(c,np.repeat(BE[None],len(p),0)*(1+.2*b)[:,None],be*.85);dust=ss(4,.3,p[:,1])*.5;return mix(c,np.repeat(hexc('#6d5c47')[None],len(p),0),dust)
def slen(p): # length of a scale by place
    x,y,z=np.abs(p[:,0]),p[:,1],p[:,2];L=np.full(len(p),1.05);L=np.where(z>10,np.clip(1.15-.026*(z-10),.38,1.15),L);L=np.where((z<-9)&(y>15.5)&(x<3.4),.95-.02*(y-15),L);L=np.where((y<11)&(x>2.6)&(z<11),.45+.055*y,L);L=np.where((x>3.6)&(y>15),np.clip(.95-.028*x,.38,.95),L);return np.maximum(L*1.2,.36)
def shield(P,N,F,L,wd,cfun,lift,keel=.16,rows=(0,.3,.68,.92,1),wide=(.86,1.,.86,.42,0),soft=.35,jit=.05):
    m=len(P);c=cfun;tone=(1+R.normal(0,.13,(m,1)));worn=np.clip(R.normal(.25,.2,(m,1)),0,.7)
    def col(t,e): base=c*tone*(.50+.5*min(1,t*2.1));edge=(.30*worn if (e==1 or t>.85) else 0);return base*(1-edge)+LT*1.35*edge+(base*.35 if e==0 and t>.1 else 0)
    return horny(P,N,F,L*1.06,L*wd*1.05,c,R,lift=lift,rim=LT*1.15,keel=np.maximum(keel,.10) if np.ndim(keel) else keel,jit=jit)
def hidecoat(v,n,f,Bd,num,dens,lf,Wf,room=.52,**kw):
    P,N=scatter(v,n,f,num,dens,R);o=np.argsort(-lf(P)+R.normal(0,.02,len(P)));P,N=spaced(P[o],N[o],lambda p:lf(p)*room,R);F=Bd.flow(P);be=belly(P,N)>.5;L=lf(P)*(1+R.normal(0,.09,len(P)));q=shield(P,N,F,L,np.where(be,1.12,.92),hide(P,N),np.where(be,.03,.13),**kw);q['W']=Wf(q['src']);return q
# the pale front: broad plates from the throat to under the tail, each lapping the next, like the belly of a snake; no small scales under them
LINE=curve(AX,400);LT_=np.gradient(LINE,axis=0);LT_/=np.linalg.norm(LT_,axis=1)[:,None]
def under(p): # → along the spine 0..399, angle from straight down (0) round to straight up (pi)
    from scipy.spatial import cKDTree
    i=cKDTree(LINE).query(p)[1];t=LT_[i];w=p-LINE[i];up=A(0,1,0)[None]-t*t[:,1:2];up/=np.linalg.norm(up,axis=1)[:,None]+1e-6;y=(w*up).sum(1);x=w[:,0];return i,np.arctan2(np.abs(x),-y)
def reach_(z): return np.interp(z,[-28,-20,-11,-5,4,12,22],[.95,.95,.88,.74,.66,.6,.35]) # how far round they go
def plates():
    k9=np.hanning(91);k9/=k9.sum();LT_=np.stack([np.convolve(np.pad(globals()['LT_'][:,q],45,'edge'),k9,'valid') for q in range(3)],1);LT_/=np.linalg.norm(LT_,axis=1)[:,None] # turned slowly, or the plates fan open at the breast and bunch in the crook of the neck
    from scipy.spatial import cKDTree
    kd=cKDTree(v);out=[];RU=lambda z:np.interp(z,[-27,-20,-9,0,12,21],[1.9,2.45,6.2,6.2,4.1,2.4]);UP=A(0,1,0)[None]-LT_*LT_[:,1:2];UP/=np.linalg.norm(UP,axis=1)[:,None]
    def out_(o,dr,r0): # the skin seen from the backbone along dr: every corner on its own ray, so no plate bunches up or stretches
        r=r0.copy()
        for _ in range(7): q=v[kd.query(o+dr*r[:,None],k=4)[1]].mean(1);r=.35*r+.65*np.clip(((q-o)*dr).sum(1),.3*r0,1.8*r0)
        return o+dr*r[:,None]
    U_=out_(LINE,-UP,RU(LINE[:,2]));ker=np.ones(17)/17;U_=np.stack([np.convolve(np.pad(U_[:,q],8,'edge'),ker,'valid') for q in range(3)],1);s=np.r_[0,np.cumsum(np.linalg.norm(np.diff(U_,axis=0),axis=1))]+1e-6*np.arange(400);at=.8 # measured along her belly, not her backbone: they are longer at the breast
    while True:
        i=int(np.searchsorted(s,at))
        if i>=398 or LINE[i][2]>21: break
        q=LINE[i];z=q[2];L=float(np.interp(z,[-27,-20,-9,2,12,21],[.62,.78,1.16,1.14,.95,.68]));wide=float(reach_(z));nu,nv=20,6;s0,s1=-.44+R.normal(0,.05),.44+R.normal(0,.05);gu=np.r_[np.linspace(-1,s0-.05,5),s0,np.linspace(s0+.05,s1-.05,9),s1,np.linspace(s1+.05,1,5)];U,VV=np.meshgrid(gu,np.r_[0,.22,.45,.68,.87,.97,1.]);u,w=U.ravel(),VV.ravel()
        gap=np.minimum(np.abs(u-s0),np.abs(u-s1))<.02;mid=(u>s0)&(u<s1);jut=np.where(mid,0,np.where(u<0,R.uniform(-.10,.05),R.uniform(-.10,.05)));back=1-.26*np.abs(u)**2.6+jut-.07*gap+.03*np.sin(u*17+i);d=at+L*1.42*(w*back)-.1;fi=np.interp(d,s,np.arange(400.));o=np.stack([np.interp(fi,np.arange(400.),LINE[:,q]) for q in range(3)],1);t=unit(np.stack([np.interp(fi,np.arange(400.),LT_[:,q]) for q in range(3)],1));up=A(0,1,0)[None]-t*t[:,1:2];up/=np.linalg.norm(up,axis=1)[:,None]
        a=u*wide;dr=-up*np.cos(a)[:,None]+A(1,0,0)[None]*np.sin(a)[:,None];r0=RU(o[:,2]);p=out_(o,dr,r0);_,k_=kd.query(p,k=4);nn=n[k_].mean(1);nn/=np.linalg.norm(nn,axis=1)[:,None]+1e-6
        rise=.03+.44*w**1.25*(1-.45*np.abs(u)**3)*(1-.10*np.where(mid,(u/.44)**2,0));rise=np.where(w>.98,.0,np.where(w>.95,rise*.72,rise));rise=np.where(gap,rise*.35,rise);rise=np.where(np.abs(u)>.97,.01,rise);p=p+nn*(rise*(.55+.25*L))[:,None]
        tone=R.uniform(.86,1.06);co=np.repeat(BE[None],len(p),0)*(tone*(.20+.82*ss(0,.50,w)+.12*(np.abs(w-.87)<.05))*(1-.30*np.abs(u)**4)*np.where(w>.98,.28,np.where(w>.95,.72,1))*np.where(gap,.38,1))[:,None]*(1+.20*noise(p*A(2.6,.8,.8),6)+.16*noise(p*5,3))[:,None];co=mix(co,np.repeat((MD*1.1)[None],len(p),0),.45*ss(.62,1,np.abs(u)))
        m=np.arange((nu+1)*nv).reshape(nv,nu+1)[:,:-1].ravel();tr_=np.concatenate([np.c_[m,m+1,m+nu+2],np.c_[m,m+nu+2,m+nu+1]]);g_=np.cross(p[tr_[:,1]]-p[tr_[:,0]],p[tr_[:,2]]-p[tr_[:,0]])
        if (g_*nn[tr_[:,0]]).sum()<0: tr_=tr_[:,::-1];g_=-g_
        N_=np.zeros_like(p)
        for q_ in range(3): np.add.at(N_,tr_[:,q_],g_)
        out.append(dict(v=p,n=unit(N_+1e-9),c=np.clip(co,0,1),i=tr_,src=p,W=W(np.repeat(p[(nu+1)*2+nu//2][None],len(p),0)*.5+p*.5)));at+=L
    return out
PLT=plates();from scipy.spatial import cKDTree as KD_;KP=KD_(np.concatenate([x for q in PLT for x in(q['v'],(q['v'][q['i'][:,0]]+q['v'][q['i'][:,1]]+q['v'][q['i'][:,2]])/3,(q['v'][q['i'][:,0]]+q['v'][q['i'][:,1]])/2)]))
plated=lambda c:np.where(KP.query(c)[0]<np.interp(c[:,2],[-19,-14],[.20,.36]),0,1)
sc=hidecoat(vf,nf,ff,B,60000,lambda c:1/slen(c)**2*np.where((c[:,2]<-26.2)&(c[:,1]>20),0,1)*plated(c),slen,W)
hs=lambda p:np.clip(.62-.055*(-27-p[:,2]),.17,.62)*np.where(np.hypot(p[:,1]-25.85,p[:,2]+29.65)<1.5,.5,1)
WH=lambda p:(lambda w:w)(np.eye(len(BN))[[BN.index('Head')]*len(p)]);WJ=lambda p:np.eye(len(BN))[[BN.index('Jaw')]*len(p)]
inner=lambda c:(c[:,1]<24.62)&(c[:,2]<-28.6);eyeh=lambda c:np.hypot(c[:,1]-25.82,(c[:,2]+29.70)/1.25)<.42
hsC=hidecoat(hv,hn,hf,H,22000,lambda c:np.where(inner(c)|(eyeh(c)&(np.abs(c[:,0])>1.0)),0,1/hs(c)**2),hs,WH,room=.60,keel=.2)
jt=lambda c:(c[:,1]>24.22+.02*(c[:,2]+30))&(c[:,2]<-28.0)
jsC=hidecoat(jv,jn,jf,JW,14000,lambda c:np.where(jt(c),0,1/hs(c)**2),hs,WJ,room=.60)
wrk=lambda p,N,q=1.:hide(p,N)*(.42+.22*np.abs(np.sin(noise(p*1.4,2)*9))[:,None])
def mouth(p,c,m): r=mix(flat('#6b302c',len(p)),flat('#2a0f0e',len(p)),np.clip(.4+noise(p*A(3,1,1.6),4)+ss(-31,-28.5,p[:,2]),0,1));return np.where(m[:,None],r*(1+.18*np.sin(p[:,2]*7))[:,None],c)
pl_=ss(.20,.08,KP.query(v)[0]);skin=[dict(v=v,n=n,c=mix(wrk(v,n),np.repeat(BE[None],len(v),0)*(.62+.12*noise(v*A(1.5,.8,.8),6))[:,None],pl_),i=f,src=v,W=W(v)),dict(v=hv,n=hn,c=mouth(hv,wrk(hv,hn),inner(hv)&(hn[:,1]<-.2)),i=hf,src=hv,W=WH(hv)),dict(v=jv,n=jn,c=mouth(jv,wrk(jv,jn),jt(jv)&(hn[:0,0].sum()==0)),i=jf,src=jv,W=WJ(jv))]
k.add('skin','Skin',*skin);
for q_ in PLT: # the belly plates: grain across each, by where it lies along her
    c_=q_['v'].mean(0);q_['u']=np.c_[q_['v'][:,0],np.linalg.norm(q_['v'][:,1:]-c_[1:],axis=1)*np.sign((q_['v'][:,1:]-c_[1:])@A(.5,-.8))]/3.+np.random.RandomState(int(abs(c_[2])*99)).rand(2)
lay(sc,3.);lay(hsC,2.);lay(jsC,2.);k.add('scales','Scale',sc,*PLT);k.add('face','Scale',hsC,jsC)
# ── plates along the back, crocodile fashion: two rows that become one down the tail; thorns among them
HC,HT='#4a4036','#a3927a'
if KIND=='pale': HC,HT='#8f8471','#d9d0bb'
bone=[];sp=curve(AX,240)
from scipy.spatial import cKDTree as KD
kd=KD(v);kh=KD(hv)
def ontop(q): # the highest skin over a point of the spine
    m=(np.abs(v[:,2]-q[2])<.6)&(np.abs(v[:,0]-q[0])<.5)&(v[:,1]>q[1]-.4)&(v[:,1]<q[1]+5.2);i=np.where(m)[0];return v[i[np.argmax(v[i,1])]] if len(i) else q
seq=np.r_[np.arange(14,236,3)]
for j,i in enumerate(seq):
    q=sp[i];t=unit(sp[min(239,i+1)]-sp[i-1]);upv=unit(A(0,1,0)-t*t[1]) if abs(t[1])<.98 else A(0,0,1);r=np.interp(q[2],[-26,-9,0,8,20,30,43],[1.0,1.5,1.7,1.6,1.15,.8,.35]);two=q[2]<12 and q[2]>-12
    for s in((1,-1) if two else(0,)):
        side=np.cross(t,upv);w=side*s*r*.62;ds,ii=kd.query(q+upv*np.interp(q[2],[-26,-10,0,10,43],[1.7,3.2,3.4,3.0,.3])+w);b=v[ii]-upv*.15
        if np.linalg.norm(b-q)>6.5: continue
        h=r*R.uniform(.8,1.25)*(1.0 if not two else .9)*np.interp(q[2],[-26,-21,-15,-10,4,9,16],[2.1,1.9,1.1,.62,.62,1.2,1.3]);br=R.rand()<.10;e=b+upv*h*(.45 if br else 1)+t*h*(.75 if not br else .4)+w*.12
        c=tube([b-t*r*.42,b+upv*h*.45+t*h*.1,e],lambda u,h=h,br=br:.40*h*(1-u)**(.8 if not br else .35)+.03,lambda u,vv,p:mix(flat(HC,len(u)),flat(HT,len(u)),np.clip(vv*1.2-.1,0,1))*(.75+.25*np.abs(np.sin(vv*13))[:,None])*(1+.25*noise(p*A(3,1,3),2))[:,None],7,9);c['W']=np.repeat(W(b[None]),len(c['v']),0);bone.append(c)
# ── horns: two great ones swept back (his left is broken), four behind the jaw, a row along the brow
def hn_(pts,r,**q): bone.append(k.on('Head',horn(pts,r,HC,HT,**q)))
hn_([(1.35,26.5,-27.6),(1.9,27.9,-26.0),(2.5,28.9,-23.2),(2.75,29.0,-20.2),(2.55,28.5,-17.9)],.62,rings=17,seg=12,nv=44)
bone.append(k.on('Head',tube([(-1.35,26.5,-27.6),(-1.9,27.9,-26.0),(-2.4,28.75,-23.9)],lambda t:.62*(1-.42*t)*(1+.07*np.abs(np.sin(t*np.pi*8))),lambda u,vv,p:mix(flat(HC,len(u)),flat(HT,len(u)),np.where(vv>.97,1.1,vv*.5))*(.7+.3*np.abs(np.sin(vv*np.pi*8))[:,None]),12,24)))
bone.append(k.on('Head',tube([(-2.38,28.74,-23.95),(-2.44,28.80,-23.70),(-2.5,28.62,-23.52)],lambda t:.36*(1-t)**.4,lambda u,vv,p:flat('#b8a88c',len(u))*(.7+.4*noise(p*6,1))[:,None],10,5)))
for s in(1,-1):
    for a,b_,r in(((2.25,25.9,-26.9),(3.6,26.5,-24.2),.34),((2.35,25.0,-26.8),(3.9,25.0,-24.5),.36),((2.1,24.2,-26.9),(3.2,23.5,-24.9),.30)): hn_([sx(a,s),sx((np.array(a)+b_)/2+A(.25,.1,0),s),sx(b_,s)*A(1,1,1)+A(0,R.normal(0,.15),0)],r*R.uniform(.85,1.1),rings=7,nv=16)
    for a,b_,r in(((.55,26.9,-27.2),(1.0,29.2,-23.4),.36),((1.9,26.3,-27.2),(3.5,28.0,-23.0),.42)): hn_([sx(a,s),sx((np.array(a)+b_)/2+A(.1,.45,-.2),s),sx(b_,s)],r*R.uniform(.9,1.1),rings=9,nv=20) # a crown, not two horns
    for i in range(1,6): # and a ruff of thorns down each side of the neck
        for m_ in(.15,.62): 
            q_=NK[i+1]*(1-m_)+NK[i]*m_;a_=J['Chest']-J['Head'];a_=unit(A(0,a_[1],a_[2]));b0=q_+A(s*NR[i]*.86,NR[i]*.48,0);l_=1.0+.22*(6-i);c=horn([b0-A(s*.2,.1,0),b0+A(s*.45,.35,.35)*l_,b0+A(s*.62,.45,1.15)*l_],.26+.03*(6-i),HC,HT,rings=4,seg=7,nv=9);c['W']=np.repeat(W(q_[None]),len(c['v']),0);bone.append(c)
    for i in range(6): z=-31.0+.72*i;b0=A((1.12+.13*i)*s,26.95+.06*np.sin(i),z);hn_([b0-A(0,.15,0),b0+A(.12*s,.28,.2),b0+A(.2*s,.42+.05*i,.62)],.17+.018*i,rings=3,seg=6,nv=6)
    for i in range(5): z=-34+1.25*i;b0=A((.55+.2*i)*s,23.62,z);bone.append(k.on('Jaw',horn([b0,b0+A(.1*s,-.25,.15),b0+A(.15*s,-.42,.45)],.15+.02*i,HC,HT,rings=3,seg=6,nv=6)))
for b,p,d in TOE: d=unit(d*A(1,0,1));l=R.uniform(1.15,1.45);bone.append(k.on(b,tube([p-d*.18+A(0,.05,0),p+d*l*.45+A(0,.30,0),p+d*l*.85+A(0,.02,0),p+d*l+A(0,-.50,0)],lambda t:.36*(1-t)**.75+.02,lambda u,vv,p:mix(flat('#1f1a17',len(u)),flat('#6a5b4a',len(u)),ss(.55,1,vv))*(.8+.3*noise(np.c_[u*9,vv*2,vv*0],1))[:,None],8,10)))
# teeth, uneven, stained at the gum
th=[]
for s in(1,-1):
    for i in range(15):
        z=-35.5+.46*i;wd=np.interp(z,[-35.8,-34.8,-33.4,-29.0],[.35,.95,1.08,1.66]);l=(.55+.42*np.sin(i*1.9+.6)**2)*R.uniform(.8,1.15)*(1 if i<11 else .6)*(1.5 if i in(2,3) else 1.15 if i==7 else 1);tr_=.135*(1.45 if i in(2,3,7) else 1);p=A(wd*s,24.72,z)
        if R.rand()>.07: th.append(k.on('Head',tube([p+A(0,.22,0),p+A(.05*s,-l*.45,-.02),p+A(-.02*s,-l,.10)],lambda t,tr_=tr_:tr_*(1-t)**.7+.01,lambda u,vv,q:mix(flat('#7d6238',len(u)),flat('#d8ccae',len(u)),ss(.1,.55,vv)),6,6)))
        z+=.23;wd=np.interp(z,[-35.4,-34.6,-33,-29],[.3,.72,.86,1.45]);p=A(wd*s,24.18,z);l*=.8
        if R.rand()>.10 and i>1: th.append(k.on('Jaw',tube([p-A(0,.25,0),p+A(.05*s,l*.45,0),p+A(0,l,.08)],lambda t:.12*(1-t)**.7+.01,lambda u,vv,q:mix(flat('#7d6238',len(u)),flat('#d8ccae',len(u)),ss(.1,.55,vv)),6,6)))
for s in(1,-1): # gums: dark wet flesh the teeth stand in
    for b,y,sg,zz,ww in(('Head',24.80,-1,[-35.8,-34.8,-33.4,-31,-29.0],[.35,.95,1.08,1.38,1.66]),('Jaw',24.16,1,[-35.4,-34.6,-33,-31,-29],[.3,.72,.86,1.16,1.45])):
        q=tube([A(w*s,y,z) for z,w in zip(zz,ww)],lambda t:.17*(1+.35*np.abs(np.sin(t*np.pi*15)))*(1-.5*t**4),lambda u,vv,p:mix(flat('#4a1d1b',len(u)),flat('#241010',len(u)),np.clip(.5+.8*noise(p*3,2),0,1)),7,60);th.append(k.on(b,q))
k.add('horn','Horn',*bone,*th)
tg=k.on('Jaw',sheet(lambda u,vv:np.c_[(u-.5)*1.3*np.sqrt(np.maximum(.03,1-(1-vv)**3)),24.25+.22*np.cos((u-.5)*3)-.10*np.exp(-((u-.5)/.06)**2)+.12*np.sin(vv*4),-34.4+5.6*vv],10,16,lambda u,vv,p:flat('#6e3a3a',len(u))*(1-.5*vv+.2*noise(p*4,1))[:,None]))
if (np.cross(tg['v'][tg['i'][0][1]]-tg['v'][tg['i'][0][0]],tg['v'][tg['i'][0][2]]-tg['v'][tg['i'][0][0]]))[1]<0: tg['i']=tg['i'][:,::-1];tg['n']=-tg['n']
# ── eyes and lids (the lid turns about z, Anim/dragon)
ey=[];ld=[tg]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q]-A(.02*s,.03,.02);d=A(s,-.02,-.50);ey.append(k.on('Eye'+q,eye(o,d,.42,(PAL[6],PAL[7]),slit=(.09,.70),bulge=.04)))
    ld.append(k.on('Lid'+q,lid(o,A(s,.05,-.25),.47,(0,0,1),-s*1.187,'#171310',PAL[1],cover=(-.35,1.05),wide=1.25)))
    ld.append(k.on('Head',tube([o+A(s*(.22-.07*abs(np.cos(a))),np.sin(a)*(.36 if np.sin(a)<0 else .30),np.cos(a)*.52) for a in np.linspace(0,2*np.pi,17)],lambda t:.10+.025*np.sin(t*40),lambda u,vv,p:np.repeat(DK[None]*.8,len(u),0)*(1+.3*noise(p*5,2))[:,None],7,34)))
k.add('eyes','Eyes',*ey);k.add('lids','Skin',*ld)
# ── wings: finger bones with knuckles, and skin like a bat's: veins, a paler light through it, tears at the edge
WY=16.4;wri=A(22.5,WY,-6.5);elb=A(10.8,WY,2.2);sho=A(3.3,WY,-5);rad=np.pi/180;fang=[a*rad for a in(7,33,59,86)];WS=1.5;flen=[24.5*WS,25.5*WS,22.5*WS,18.5*WS];fore=np.arctan2(elb[2]-wri[2],elb[0]-wri[0]);pt=lambda a,l,y=0:wri+A(np.cos(a)*l,y,np.sin(a)*l)
fing=[];web=[]
def veil(f,uv,seed,nu,nv,b,s,tear=1.):
    nu,nv=int(nu*1.7),int(nv*.62);U,V=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1)**.8);u,vv=U.ravel(),V.ravel();Q=np.random.RandomState(int(seed)*7+3);end=1-.035*np.abs(noise(np.c_[u*16,0*u,0*u+seed],3))-.05*np.abs(noise(np.c_[u*5,0*u,0*u+seed],7))
    for _ in range(int(3*tear)+1): u0,dp,wd_=Q.uniform(.08,.92),Q.uniform(.08,.34),Q.uniform(.030,.055);end=end-dp*np.maximum(0,1-np.abs(u-u0)/wd_)*(1-.0*u) # old tears run up from the edge and close to a point
    p=f(u,vv*np.clip(end,.4,1));nz=noise(np.c_[p[:,0]*.9,p[:,2]*.9,0*u+seed],seed);p[:,1]+=.05*np.sin(vv*26+3*nz)+.10*nz*np.minimum(1,4*u*(1-u))
    ve=np.exp(-(np.abs(noise(np.c_[u*7+vv*1.4,vv*2.6,0*u+seed*3],seed+4))/.060)**2)*1.0+np.exp(-(np.abs(noise(np.c_[u*17,vv*8,0*u+seed*5],seed+9))/.07)**2)*.4;th=np.minimum(u,1-u)*2
    c=mix(np.repeat(W0[None],len(u),0),np.repeat(W1[None],len(u),0),np.clip(.02+1.05*th**.8*(.55+.45*ss(.05,.55,vv))+.30*nz,0,1));lit=(np.clip(th,0,1)**1.3*ss(.10,.5,vv)*(1-.5*ss(.86,1,vv)))[:,None];c=c*(1-.55*lit)+np.clip(W1*A(2.3,1.75,1.35)+A(.10,.02,0),0,1)*.55*lit # the moon stands behind his wings: between the bones the skin is lit through, along them it is dark
    c=c*(1+.12*noise(np.c_[u*30,vv*30,0*u],seed))[:,None]*(1-.62*np.clip(ve,0,1))[:,None]*(1-.40*ss(.8,1,vv))[:,None]*(.75+.25*ss(0,.2,vv))[:,None]
    i=np.arange((nu+1)*nv).reshape(nv,nu+1)[:,:-1].ravel();t=np.concatenate([np.c_[i,i+1,i+nu+2],np.c_[i,i+nu+2,i+nu+1]]);pass
    if s<0: p=p*A(-1,1,1)
    g=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]);t=t if g[:,1].mean()>0 else t[:,::-1];nn=np.zeros_like(p)
    for j in range(3): np.add.at(nn,t[:,j],np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]]))
    return k.on(b,dict(v=p,n=unit(nn+A(0,1e-6,0)),c=c,i=t,src=p))
def patch(a0,a1,r0,r1,cup=.5,sc_=.12,lead=0,rmin=.4):
    def f(u,vv): a=a0+(a1-a0)*u;e=(ss(0,1,u) if lead else 4*u*(1-u));R1=(r0+(r1-r0)*u)*(1-sc_*e);r=rmin+(R1-rmin)*vv;return np.c_[wri[0]+np.cos(a)*r,WY-cup*e*vv*vv*1.6-.05,wri[2]+np.sin(a)*r]
    return f
def quad(a,b,c,d,edge):
    a,b,c,d=map(lambda q:A(*q),(a,b,c,d))
    def f(u,vv): e=4*u*(1-u);u_,v_=u[:,None],vv[:,None];p=(a+(b-a)*u_)*(1-v_)+(d+(c-d)*u_)*v_;p[:,1]-=.35*e*vv;p[:,2]-=edge*e*vv*vv;return p
    return f
c3=(fang[2]+fang[3])/2;c4=(fang[3]+fore)/2;r3=17.2*WS;r4=17*WS;cr=pt(c4-.05,r4+.2,-.7);tr=A(8.6,WY-.5,17.0)
for s,q in((1,'R'),(-1,'L')):
    for i,a in enumerate(fang):
        L=flen[i];pts=[sx(x,s) for x in(pt(a,-.3),pt(a-.02,L*.33,.12),pt(a,L*.5),pt(a+.03,L*.8,-.25),pt(a+.075,L+.4,-1))];r=.55-.06*i
        fing.append(k.on(f'Finger{i+1}{q}',tube(pts,lambda t:r*(1-t*.84)*(1+.5*np.exp(-((t-.41)/.03)**2)+.35*np.exp(-((t-.74)/.02)**2)+.05*np.sin(t*90)),lambda u,vv,p:hide(p,np.c_[0*u,np.sin(u*6.283),0*u])*(.55+.35*np.abs(np.sin(vv*L*2.2))[:,None]),9,70)))
        if i==0: 
            for dx,z in((-1.2,.9),(-.3,1.3)): fing.append(k.on(f'Finger1{q}',horn([sx(wri+A(dx,.1,0),s),sx(wri+A(dx-.2,.6,-1.6*z),s),sx(wri+A(dx+.5,-.3,-2.9*z),s)],.36,HC,HT,nv=14)))
    S_=5*(s<0);web+=[veil(patch(fang[0],fang[1],flen[0],flen[1]*.97,sc_=.17),0,1+S_,22,30,'Web1'+q,s),veil(patch(fang[1],fang[2],flen[1]*.97,flen[2]*.97,sc_=.18),0,2+S_,22,30,'Web2'+q,s),veil(patch(fang[2],c3+.03,flen[2]*.97,r3,.4,0,1),0,3+S_,13,28,'Web3a'+q,s),veil(patch(fang[3],c3-.03,flen[3]*.97,r3,.4,0,1),0,4+S_,13,28,'Web3b'+q,s),veil(patch(fang[3],c4+.07,flen[3]*.97,r4,.4,0,1),0,5+S_,13,28,'Web4a'+q,s),
      veil(quad(pt(c4-.05,.5,-.1),elb+A(.2,-.05,-.1),tr,cr,1.4),0,6+S_,20,24,'Web4b'+q,s),veil(quad(elb+A(.5,-.2,-.3),sho+A(-.6,-.4,.6),(2.9,WY-1.6,11.5),tr+A(1.3,-.25,-.6),1.6),0,7+S_,18,22,'Web5'+q,s)]
k.add('fingers','Scale',*fing);k.add('web','Web',*web)
# ── the fire in him: skin a finger under the scales at throat, neck and chest. Dark until Anim/dragon lights it
def ember(sel,name,only=None):
    vv,nn,ff_=v,n,f;c=vv[ff_].mean(1);nm=nn[ff_].mean(1);t=ff_[sel(c,nm)];u,r=np.unique(t,return_inverse=True);q=dict(v=vv[u]+nn[u]*.05,n=nn[u],c=np.ones((len(u),3)),i=r.reshape(-1,3),src=vv[u]);q['W']=W(vv[u]);k.add(name,'Glow',q)
und=lambda N:N[:,1]<-.15
thr=lambda c,N:(np.abs(c[:,0])>.4)&(np.abs(c[:,0])<1.35)
ember(lambda c,N:und(N)&thr(c,N)&(c[:,2]<-20)&(c[:,1]>20)&(noise(c*1.1,1)>-.1),'glow');ember(lambda c,N:(N[:,2]<0)&thr(c,N)&(c[:,2]>=-20)&(c[:,2]<-11.5)&(c[:,1]>13)&(np.abs(c[:,0])<2.8)&(noise(c*1.1,1)>-.05),'glow_neck');ember(lambda c,N:und(N)&(np.abs(c[:,0])>.7)&(np.abs(c[:,0])<2.3)&(c[:,2]>=-13)&(c[:,2]<-3)&(c[:,1]<14)&(noise(c*1.,1)>.05),'glow_chest')
if KIND=='cinder': ember(lambda c,N:(np.abs(noise(c*.55,8))<.035)&(np.abs(c[:,0])<4.4)&(c[:,2]>-20)&(c[:,2]<4)&(c[:,1]>9.5)&(N[:,1]<.6)&(np.abs(c[:,0])<3.6)&~((c[:,1]>14)&(np.abs(c[:,0])>2.4)&(c[:,2]>-7)),'cracks')
# ── the old wound: mismatched plates grown over a broken bolt; torn open when it breaks
o=J['Wound'];nw=unit(A(.86,-.05,-.5));d_=v-o;al=d_@nw;nr_=np.linalg.norm(d_-al[:,None]*nw,axis=1)<.9;o=o+nw*max(0,al[nr_].max()-.15 if nr_.any() else 0);side=unit(np.cross(nw,A(0,1,0)));up=np.cross(side,nw)
pl=[]
for a,b,l,wd in((-1.1,.9,2.0,1.5),(.7,1.1,1.7,1.4),(-.2,.0,2.3,1.9),(1.1,-.7,1.6,1.3),(-1.2,-.9,1.7,1.4)):
    P=(o+side*a+up*(b+.7)+nw*.10)[None];q=shield(P,nw[None],(-up+side*R.normal(0,.25))[None],np.array([l]),wd/l*1.15,np.repeat(hexc('#6d4f3a')[None],1,0),.10,keel=.22,rows=(0,.2,.5,.8,1),wide=(.6,1,1,.7,.0));pl.append(k.on('Wound',q))
pl.append(k.on('Wound',tube([o-nw*.3,o+nw*1.3+up*.05,o+nw*2.4+up*.3],lambda t:.17*(1-.25*t),lambda u,vv,p:flat('#4b3a2a',len(u))*(.7+.5*noise(p*A(6,1,6),2))[:,None],8,10)))
k.add('wound-plate','Horn',*pl)
def gash(u,vv): x=(u-.5)*2;w_=(1-x**2)**.7*(.62+.22*np.sin(x*9));y=(vv-.5)*2;return o+nw*(.32-.30*(1-y**2)*(1-x**2))[:,None]+side*(x*2.0)[:,None]+up*(y*w_+.35*np.sin(x*3))[:,None]
gs=sheet(gash,26,12,lambda u,vv,p:mix(flat('#5c1210',len(u)),flat('#2c0a08',len(u)),1-np.abs(vv-.5)*2)*(1+.5*noise(p*5,3))[:,None])
if (gs['n']@nw).mean()<0: gs['i']=gs['i'][:,::-1];gs['n']=-gs['n']
k.add('wound-open','Eyes',k.on('Wound',gs))
if KIND=='pale': # moss and hanging lichen on his back: he has not moved for years
    P,N=scatter(v,n,f,9000,lambda c:np.where((c[:,1]>14.6)&(c[:,2]>-10)&(c[:,2]<13)&(np.abs(c[:,0])<3.4)&(noise(c*.5,4)>.05),1,0),R);c=mix(flat('#4d5a30',len(P)),flat('#8a8d58',len(P)),R.rand(len(P)));m=coat(P,N,A(0,-.6,.3)+N*.2+R.normal(0,.4,(len(P),3)),R.uniform(.25,.7,len(P))*(1+2*(np.abs(P[:,0])>2.4)*(R.rand(len(P))<.4)),np.full(len(P),.10),c*.45,c,R,lift=.5,clump=.5,per=14,seg=1);m['W']=W(m['src']);k.add('moss','Hair',m)
# ── the head again (1 Jan, the PM beside Jamie's picture: "a crocodile's: long flat jaws. His has a shorter, deeper skull, a brow, and horns sweeping back from it"): the whole head, teeth, tongue and bones with it, is drawn shorter and deeper here, in one place
def reshape(p):
    p=p.copy();x,y,z=p.T;f=np.minimum(0,z+28.4);deep=ss(-25.5,-29.2,z)*(1-.80*ss(-30.2,-35.2,z))
    y2=24.55+(y-24.55)*(1+np.where(y>24.55,.34,.42)*deep);brow=.30*np.exp(-((z+30.3)/1.1)**2-((np.abs(x)-1.75)/.7)**2)*ss(26.0,26.5,y)
    q=np.c_[x*(1+.07*deep),y2+brow-.05*f*0,z-f*.23];piv=A(0,26.2,-27.4);d=q-piv;r=np.linalg.norm(d*A(.8,1,1),axis=1);k_=1+.38*ss(1.6,4.6,r)*ss(-28.2,-26.2,z)*ss(25.2,26.6,y);return piv+d*k_[:,None]
hb_=[BN.index(b) for b in('Head','Jaw','Mouth') if b in BN];rig_=[b for b in BN if b[:3] in('Eye','Lid')]
for d in k.parts:
    w=d['W'][:,hb_].sum(1)
    if w.max()>.01: d['v']=d['v']+(reshape(d['v'])-d['v'])*w[:,None]
    for b in rig_:
        m=d['W'][:,BN.index(b)]>.5
        if m.any(): c=J[b];d['v'][m]=c+(d['v'][m]-c)*1.12+(reshape(c[None])[0]-c)
for b in [b for b in BN if b=='Jaw' or b=='Mouth' or b in rig_ or k.PAR.get(b) in('Head','Jaw')]: J[b]=reshape(A(*J[b])[None])[0]
k.save('dragon' if KIND=='cinder' else 'dragon_'+KIND)
