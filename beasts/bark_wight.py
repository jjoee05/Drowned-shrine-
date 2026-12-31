"""The bark wight: a starved man's bones, made of dead roots. Bark in flakes, splinters for teeth, an ember behind the ribs. python3 beasts/bark_wight.py → assets/people/bark_wight.glb. 6 studs.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
k=Kit('bark_wight',61);J,R,BN=k.J,k.R,k.BN;q_=lambda s:(lambda x,y,z:A(x*s,y,z));B=Body()
def roots(pts,rs,n,rad,K=.035,seed=0,turn=2.2): # several roots twisted round a line of points
    P=curve(pts,13);rs=np.interp(np.linspace(0,1,13),np.linspace(0,1,len(rs)),rs);d=unit(np.gradient(P,axis=0));x=unit(np.cross(d,A(.3,.1,1)));y=np.cross(d,x)
    for i in range(n):
        ph=i/n*6.283+seed;tw=turn*R.uniform(.6,1.4);Q=[P[j]+(x[j]*np.cos(ph+tw*j/12)+y[j]*np.sin(ph+tw*j/12))*rs[j]*R.uniform(.80,1.15) for j in range(13)]
        for j in range(12): r=rad*(rs[j]/rs.max())**.6*R.uniform(.85,1.15);B.cone(Q[j],Q[j+1],r,r*.97,K,flow=tuple(d[j]))
roots([(0,2.35,.18),(0,3.0,.26),(0,3.7,.36),(0,4.4,.42),(0,4.95,.12),(0,5.25,-.25)],[.16,.13,.12,.13,.13,.13],5,.085,seed=1) # the spine
roots([(.42,2.5,.1),(.2,2.72,.16),(-.2,2.70,.16),(-.44,2.5,.1)],[.10,.15,.15,.10],6,.085)
for i in range(7): # ribs: branches bent forward round the heart
    y=4.72-.17*i;w=.50+.13*np.sin(i/6*np.pi)-.03*i
    for s in(1,-1):
        o=R.normal(0,.025);pts=curve([(0,y+.05,.42),(s*w*.75,y+.03+o,.30),(s*w,y-.10+o,-.02),(s*w*.72,y-.26+o,-.38),(s*(.10+.05*i if i<5 else .30+.04*i),y-.33+o,-.50+.02*i)],12);cut=9 if (i,s) in((3,-1),(5,1)) else 11
        for j in range(cut): r=.050*(1-.35*j/11);B.cone(pts[j],pts[j+1],r,r*.95,.03,flow=tuple(pts[j+1]-pts[j]))
def lm(s):
    q=q_(s);sd_=1 if s>0 else 2
    roots([q(0,4.85,.32),q(.5,4.95,.22),q(.86,4.8,.1)],[.12,.13,.12],4,.085,seed=sd_);roots([q(.15,4.75,-.35),q(.5,4.92,-.18),q(.86,4.82,.08)],[.05,.06,.07],3,.05,seed=sd_)
    roots([q(.86,4.85,.1),q(1.08,4.3,.24),q(1.40,3.45,.45)],[.13,.135,.10],5,.080,seed=sd_);roots([q(1.40,3.5,.48),q(1.52,2.8,.22),q(1.55,1.95,-.05)],[.11,.105,.065],5,.066,seed=sd_+2);B.cone(q(1.40,3.55,.50),q(1.62,3.85,.85),.07,.02,.03)
    roots([q(1.55,2.0,-.04),q(1.55,1.72,-.10),q(1.55,1.48,-.14)],[.075,.10,.10],5,.052,seed=sd_+1)
    roots([q(.40,2.62,.15),q(.52,2.1,-.06),q(.62,1.5,-.25)],[.15,.135,.10],5,.088,seed=sd_);roots([q(.62,1.55,-.27),q(.66,1.0,.06),q(.66,.42,.25)],[.115,.10,.07],5,.070,seed=sd_+3);B.egg(q(.62,1.5,-.33),(.11,.13,.09),.05)
    for a_,l in((-1.0,.42),(-.45,.66),(.0,.72),(.45,.62),(1.05,.40),(2.7,.36),(3.6,.34)): d=q(np.sin(a_),0,-np.cos(a_));p0=q(.66,.34,.22);pts=[p0,p0+d*l*.45+A(0,.02,0),p0+d*l*.8+A(0,-.16,0),p0+d*l+A(0,-.29,0)];[B.cone(pts[j],pts[j+1],.066-.017*j,.049-.014*j,.03,flow=tuple(d)) for j in range(3)]
B.both(lm)
H=Body();c=A(0,5.45,-.62) # the face: a mask of old wood, long like a deer's skull
H.egg((0,5.58,-.52),(.36,.34,.38),flow=(0,-1,.1)).cone((0,5.52,-.80),(0,5.10,-1.12),.19,.11,.12,flow=(0,-1,-.4)).both(lambda s:H.cone((.10*s,5.70,-.90),(.36*s,5.78,-.70),.065,.075,.05,flow=(s,.2,0)).cone((.33*s,5.42,-.78),(.16*s,5.16,-.98),.07,.05,.05,flow=(-s*.4,-1,-.4)).cone((.40*s,5.62,-.42),(.32*s,5.05,-.55),.07,.045,.06,flow=(0,-1,0)).egg((.205*s,5.555,-.98),(.125,.105,.22),.03,cut=True).egg((.055*s,5.20,-1.17),(.028,.055,.06),.015,cut=True).cone((.10*s,5.8,-.55),(.42*s,6.0,-.28),.09,.05,.06))
JW=Body();JW.both(lambda s:JW.cone((.30*s,5.02,-.55),(.09*s,4.84,-1.02),.055,.055,.04,flow=(0,-1,0))).egg((0,4.84,-1.02),(.12,.06,.09),.04,flow=(0,-1,0)).cone((0,4.80,-1.0),(.02,4.55,-1.10),.05,.012,.03)
v,n,f=mesh(B,(-2.1,-.02,-1.1),(2.1,5.6,1.2),.048,57000);hv,hn,hf=mesh(H,(-.62,4.8,-1.5),(.62,6.25,.1),.026,19000);jv,jn,jf=mesh(JW,(-.5,4.4,-1.3),(.5,5.2,-.3),.026,6000)
sd=lambda s:(lambda p:ss(.0,.25,p[:,0]*s));arm=lambda s:(lambda p:ss(.55,.95,p[:,0]*s))
g={'Hips':((-.25,2.65,.15),(.25,2.65,.15),.2),'Spine':((0,3.1,.25),(0,3.8,.36),.16),'Chest':[((0,4.0,.38),(0,4.8,.32),.2),((0,4.3,-.35),(0,4.3,.2),.5)],'Neck':((0,5.0,-.08),(0,5.25,-.25),.16)}
for s,q in((1,'R'),(-1,'L')): j=lambda b:J[b+q];m=arm(s);l=sd(s);g.update({'Shoulder'+q:(j('Shoulder'),j('Elbow')+A(0,.1,0),.18,m),'Elbow'+q:(j('Elbow'),j('Hand')+A(0,.1,0),.14,m),'Hand'+q:(j('Hand')-A(0,.05,0),j('Claws')+A(0,.05,0),.12,m),'Hip'+q:(j('Hip')-A(0,.1,0),j('Knee')+A(0,.12,0),.18,lambda p,l=l:l(p)*ss(2.7,2.3,p[:,1])),'Knee'+q:(j('Knee')-A(0,.05,0),j('Foot')+A(0,.12,0),.15,l),'Foot'+q:(j('Foot')-A(0,.08,0),j('Foot')-A(0,.35,.3),.2,l)})
W=lambda p:weights(p,BN,g,3.,.0025);one=lambda b:(lambda p:np.eye(len(BN))[[BN.index(b)]*len(p)])
C0,C1,C2,DK,GR=map(hexc,('#74766f','#abaca3','#484c4e','#0b0c0e','#7f8a72')) # driftwood: dead, silver, black in the furrows; on brown leaves at night you see every finger of it
def bark(p,F,s): # furrows that run with the grain
    d=unit(F);x=unit(np.cross(d,A(.21,.13,.97)));y=np.cross(d,x);q=np.c_[(p*d).sum(1)*2.2,(p*x).sum(1)*15,(p*y).sum(1)*15];a=np.clip(ridge(q,s),0,1)**2;b=np.clip(ridge(q*A(1.6,2.1,2.1),s+3),0,1)**2;return a,b
def wood(p,n_,a,b): t=fbm(p*1.4,5);c=mix(np.repeat(C0[None],len(p),0),np.repeat(C1[None],len(p),0),np.clip(.5+.9*t,0,1));c=mix(c,np.repeat(C2[None],len(p),0),ss(.1,.5,-t));c=mix(c,np.repeat(DK[None],len(p),0),np.clip(.80*a+.45*b,0,.9));gr=ss(.12,.5,noise(p*2.1,9)+.5*n_[:,1]-.12)*.55;c=mix(c,np.repeat(GR[None],len(p),0),gr);md=ss(.7,.05,p[:,1]+.3*t)*.6;return mix(c,np.repeat(hexc('#2b2118')[None],len(p),0),md)
sk=[]
for vv,nn,ff,Bd,Wf in((v,n,f,B,W),(hv,hn,hf,H,one('Head')),(jv,jn,jf,JW,one('Jaw'))): a,b=bark(vv,Bd.flow(vv),2);p,m=push(vv,nn,ff,-.022*a-.010*b+.010*fbm(vv*4,1));sk.append(dict(v=p,n=m,c=wood(vv,m,a,b),i=ff,src=vv,W=Wf(vv)))
so=lambda p:ss(.13,.07,np.minimum(np.linalg.norm((p-A(.205,5.555,-.86))*A(1,1,.7),axis=1),np.linalg.norm((p-A(-.205,5.555,-.86))*A(1,1,.7),axis=1)));sk[1]['c']=sk[1]['c']*(1-.93*so(hv))[:,None]
[box(q_,1.1) for q_ in sk];k.add('wood','Bark',*sk)
# ── loose bark lifting off, splinters, lichen, moss
fl=[]
for vv,nn,ff,Bd,Wf,num in((v,n,f,B,W,2600),(hv,hn,hf,H,one('Head'),420)):
    P,N=scatter(vv,nn,ff,num,lambda c:np.where(so(c)>.05,0,1)*np.where(c[:,1]<.35,.2,1),R);P,N=spaced(P,N,lambda p:np.full(len(p),.05),R);m=len(P);c=mix(np.repeat(C0[None],m,0),np.repeat(C1[None]*1.1,m,0),R.rand(m))*(1+R.normal(0,.1,(m,1)));q=plume(P,N,Bd.flow(P)*R.choice([1,-1],m)[:,None],R.uniform(.07,.24,m),R.uniform(.03,.075,m),lambda t,e:c*(.55+.5*t)*(1 if e else .85),R,lift=R.uniform(.05,.45,m),rows=(0,.4,.8,1),wide=(.8,1,.7,.35),camber=.18,soft=.35,jit=.12,droop=.0);q['W']=Wf(q['src']);fl.append(q)
P,N=scatter(v,n,f,30000,lambda c:np.where((c[:,1]>4.6)&(c[:,2]>-.1),1.6,.12),R);m=(noise(P*2.6,5)+.5*N[:,1])>.22;P,N=P[m][:9000],N[m][:9000];c=mix(flat('#39441d',len(P)),flat('#7f8446',len(P)),np.clip(.4+.8*noise(P*5,4)+R.normal(0,.2,len(P)),0,1));h=coat(P,N,R.normal(0,1,(len(P),3))+A(0,-.4,0),R.uniform(.035,.10,len(P)),np.full(len(P),.022),c*.4,c,R,lift=.9,clump=.5,per=12,seg=1);h['W']=np.repeat(W(P),3,0);fl.append(h)
for b,c0,m,sp in(('Moss',(0,4.95,.42),90,(.55,.12,.10)),('ElbowR',(1.42,3.45,.5),22,(.10,.12,.08)),('Head',(0,5.05,-.45),46,(.24,.05,.12)),('Hips',(0,2.55,.1),46,(.42,.08,.18))): P=A(*c0)+R.normal(0,1,(m,3))*A(*sp)*.8;c=mix(flat('#4a4a2c',m),flat('#8a8560',m),R.rand(m));fl.append(k.on(b,fall(P,np.c_[R.normal(0,.6,m),R.uniform(-.5,.2,m),R.uniform(-.3,.9,m)],R.uniform(.2,.85,m),R.uniform(.012,.03,m),c*.6,c,R,seg=5,rise=.2,wave=.08)))
[lay(q_,1.1) for q_ in fl if len(np.unique(q_['src'].round(5),axis=0))*2<len(q_['v'])];k.add('flakes','Feather',*fl)
# ── twigs, antlers, claws, splinter teeth
ho=[];lv=[]
def grow(b,p0,d,L,r,dep,leaves=0,**q):
    o=[];t=[];twig(p0,d,L,r,R,dep,o,t,**q);ho.extend(k.on(b,x) for x in limbs_(o,'#4a4c4c','#aeb0a6',R))
    if leaves and t: P=np.repeat(np.array([x[0] for x in t]),leaves,0);D=np.repeat(np.array([x[1] for x in t]),leaves,0)+R.normal(0,.8,(len(P),3));m=R.rand(len(P))<.7;P,D=P[m],D[m];lv.append(k.on(b,leaf(P,D,R.uniform(.10,.22,len(P)),R.uniform(.05,.10,len(P)),hexc('#6b4522'),hexc('#a8733a'),R)))
grow('AntlerR',(.26,5.82,-.55),(.45,1,.15),.62,.068,3,2,up=.35,spread=.7);grow('AntlerL',(-.26,5.82,-.55),(-.55,1,.2),.42,.066,1,0,up=.2,nmin=1,nmax=2)
for b,p,d in(('ShoulderR',(.95,4.95,.15),(.5,1,.5)),('ShoulderL',(-.95,4.95,.15),(-.7,.8,.6)),('Chest',(.25,4.9,.45),(.2,.7,1)),('Chest',(-.35,4.6,.45),(-.4,.4,1)),('ElbowR',(1.5,3.2,.42),(.5,.3,1)),('KneeL',(-.66,1.2,-.1),(-.6,.6,-.5)),('HipR',(.55,2.2,.1),(.8,.4,.4)),('ElbowL',(-1.5,3.0,.35),(-.7,.4,.6))): grow(b,p,d,R.uniform(.16,.38),.026,1,1)
for s,q in((1,'R'),(-1,'L')):
    for i,(a_,l) in enumerate(((-.95,.42),(-.35,.62),(.0,.70),(.35,.64),(.75,.50))):
        p=A(1.55*s,1.50,-.14)+A(np.sin(a_)*.09*s,0,-np.cos(a_)*.05+a_*.09);d=A(s*.10,-1,a_*.42-.10);ho.append(k.on('Claws'+q,tube([p+A(0,.10,0),p+d*l*.45+A(s*.05,0,0),p+d*l*.8,p+d*l+A(-s*.03,0,-.10)],lambda t:.040*(1-.55*t)*(1+.30*np.exp(-((t-.42)/.05)**2))*np.where(t>.72,(1-(t-.72)/.29)**.7,1)+.002,lambda u,vv,p:mix(flat('#5c4935',len(u)),flat('#120d0a',len(u)),ss(.5,.8,vv))*(1+.35*noise(np.c_[u*7,vv*5,0*u],i))[:,None],7,18)))
for i in range(11): x=(i-5)*.034;p=A(x,5.06+.012*abs(i-5),-1.10+.05*abs(x)*6);l=R.uniform(.05,.15);ho.append(k.on('Head',tube([p+A(0,.03,0),p-A(R.normal(0,.01),l*.6,0),p-A(R.normal(0,.015),l,-.01)],lambda t:.013*(1-.8*t),lambda u,vv,q:mix(flat('#8f7a58',len(u)),flat('#c9b68e',len(u)),vv),5,4)));p=A(x*.8,4.89,-1.06+.05*abs(x)*6);l=R.uniform(.05,.12);ho.append(k.on('Jaw',tube([p-A(0,.03,0),p+A(R.normal(0,.01),l,0)*A(1,1,1)*.5,p+A(0,l,0)],lambda t:.013*(1-.8*t),lambda u,vv,q:mix(flat('#8f7a58',len(u)),flat('#c9b68e',len(u)),vv),5,4)))
k.add('twigs','Bark',*ho);k.add('leaves','Feather',*lv)
# ── the ember in the ribs, two sparks in the sockets
def coal(b,c,r,s_): c=A(*c);return k.on(b,outward(sheet(lambda u,vv:(lambda d:c+d*A(*r)*(1+.45*noise(d*2+s_,s_))[:,None])(np.c_[np.cos(u*6.283)*np.sin(vv*np.pi),np.cos(vv*np.pi),np.sin(u*6.283)*np.sin(vv*np.pi)]),14,10,lambda u,vv,p:np.ones((len(u),3))),c))
k.add('glow','Glow',coal('Heart',(0,4.25,-.12),(.15,.21,.12),2),*[coal('Heart',(x,y,z),(.03,.03,.03),i) for i,(x,y,z) in enumerate(((.2,4.5,-.1),(-.22,4.42,-.05),(.12,3.95,-.12)))],*[coal('Head',(s*.205,5.555,-.83),(.056,.048,.036),3) for s in(1,-1)])
wf=[];P=A(0,4.25,-.12)+unit(R.normal(0,1,(26,3)))*A(.19,.25,.15);# roots that hold it
for p in P: d=unit(np.cross(p-A(0,4.25,-.12),R.normal(0,1,3)));wf.append(k.on('Heart',tube([p-d*.16+(p-A(0,4.25,-.12))*.4,p,p+d*.16+(p-A(0,4.25,-.12))*.4],lambda t:.013+0*t,lambda u,vv,q:flat('#2a1d14',len(u)),5,7)))
k.add('cage','Bark',*wf);k.save()
