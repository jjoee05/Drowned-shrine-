"""Grumbold under the bridge: a gorilla's frame, an elephant's hide, a walrus's whiskers, two hundred years of moss. python3 beasts/troll.py → assets/people/troll.glb. 24 studs.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
k=Kit('troll',51);J,R,BN=k.J,k.R,k.BN;q_=lambda s:(lambda x,y,z:A(x*s,y,z))
B=Body()
B.egg((0,11.0,-.5),(4.2,3.9,3.7),flow=(0,-1,0)).egg((0,14.5,.5),(4.3,3.3,3.2),1.4,flow=(0,-1,0)).egg((0,16.8,1.6),(3.5,2.3,2.4),1.4,flow=(0,-1,.3)).egg((0,8.9,.7),(3.6,2.1,2.8),1.2,flow=(0,-1,0)).cone((0,17.2,-.6),(0,18.2,-3.4),2.2,1.7,1.2,flow=(0,-.6,1))
def lm(s):
    q=q_(s)
    B.cone(q(3.2,17.2,.6),q(4.9,16.9,.4),2.1,2.0,1.0,flow=(0,-1,0)).cone(q(4.9,16.9,.4),q(6.9,12.2,1.1),1.95,1.42,.7,flow=(0,-1,0)).egg(q(5.9,14.8,-.2),(1.5,2.0,1.3),.5,flow=(0,-1,0),rot=(0,0,.35*s)).cone(q(7.1,11.7,1.2),q(7.5,6.6,-.95),1.52,1.12,.6,flow=(0,-1,-.2)).egg(q(7.3,9.7,.35),(1.65,2.1,1.6),.6,flow=(0,-1,-.2)).egg(q(7.1,11.4,2.3),(.8,.9,.7),.5)
    B.egg(q(7.5,5.0,-1.45),(.78,1.45,1.35),.5,flow=(0,-1,0)).egg(q(3.0,16.0,-2.0),(1.7,1.5,1.2),.8,flow=(0,-1,0))
    for i in range(4): z=-2.55+.72*i;l=(1.0,1.18,1.1,.85)[i];p0=q(7.5,4.2,z*.93);p1=q(7.42,4.2-1.35*l,z);p2=q(7.2,4.2-2.6*l,z-.1);B.cone(p0,p1,.44,.42,.22,flow=(0,-1,0)).cone(p1,p2,.43,.36,.12,flow=(0,-1,0)).egg(p1,(.47,.36,.46),.1)
    B.cone(q(7.1,5.4,-2.4),q(6.85,4.3,-3.15),.52,.46,.3,flow=(0,-1,-.4)).cone(q(6.85,4.3,-3.15),q(6.75,3.3,-3.35),.46,.38,.12,flow=(0,-1,0))
    B.cone(q(2.3,8.6,.4),q(3.2,5.2,-.5),2.05,1.55,1.0,flow=(0,-1,0)).cone(q(3.2,5.2,-.5),q(3.3,1.9,.5),1.55,1.2,.6,flow=(0,-1,0)).egg(q(3.25,5.0,-1.4),(1.0,.9,.7),.5).egg(q(3.3,.95,-.6),(1.35,.85,1.9),.6,flow=(0,0,-1)).egg(q(3.3,.8,1.5),(1.1,.75,.8),.5)
    for i in range(4): x=(-1.0,-.32,.32,.92)[i];B.egg(q(3.35+x*1.05,.52,-2.45+.12*abs(i-1)*1.5),((.52,.42,.40,.36)[i],.48,.62),.22,flow=(0,0,-1))
B.both(lm)
H=Body();H.egg((0,18.9,-4.1),(2.05,1.75,2.0),flow=(0,-.4,1)).egg((0,18.0,-4.7),(2.25,1.5,1.9),1.0,flow=(0,-1,.4)).cone((0,18.2,-3.2),(0,18.0,-1.6),1.8,1.9,.8,flow=(0,-.4,1)).cone((0,18.9,-6.0),(0,17.7,-7.0),.55,.75,.5,flow=(0,-1,0))
H.both(lambda s:H.cone((.25*s,19.15,-6.15),(1.75*s,19.05,-5.65),.42,.38,.4,flow=(s,0,0)).egg((1.25*s,17.35,-6.0),(1.15,.85,.95),.55,flow=(s*.3,-1,0)).egg((1.75*s,18.0,-5.6),(.75,.7,.7),.5).egg((1.0*s,17.85,-6.45),(.5,.35,.4),.35).egg((.52*s,17.85,-7.15),(.42,.38,.42),.25).egg((.36*s,17.60,-7.35),(.20,.16,.30),.08,cut=True).egg((1.13*s,18.40,-6.85),(.44,.27,.70),.13,cut=True)).egg((0,18.02,-7.25),(.72,.68,.72),.35)
JW=Body();JW.egg((0,16.45,-5.0),(2.0,.85,1.75),flow=(0,-1,0)).egg((0,16.35,-6.15),(1.25,.62,.75),.5,flow=(0,-1,0)).cone((-1.1,16.95,-6.35),(1.1,16.95,-6.35),.30,.30,.35).both(lambda s:JW.egg((1.15*s,16.35,-4.4),(.95,.8,1.2),.5,flow=(0,-1,0)))
def wr(p,s): # hide: folds that run round the limbs, a net of cracks between them, lumps, warts
    q=p+.35*np.stack([noise(p*.8,k_) for k_ in(21,22,23)],1) # (31 Dec, nights) folds sag and wander; between them a net of fine cracks. It is all in the skin itself: he wore stuck-on plates before, and they looked like leaves
    a=np.clip(ridge(q*A(.42,1.25,.42),1),0,1)**6*.22;a2=np.clip(ridge(q*A(.9,2.6,.9),4),0,1)**4*.10;b=np.clip(ridge(p*2.2,2),0,1)**3*.055+np.clip(ridge(p*3.6,6),0,1)**3*.03;c=fbm(p*.7,3)*.18;w=np.clip(noise(p*1.9,7)-.42,0,1)*.6;return (-a-a2-b+c+w)*s,np.clip(a/.22*.9+a2/.10*.6+b/.085*.75,0,1)
v,n,f=mesh(B,(-9.8,.02,-5.2),(9.8,19.6,5.3),.175,46000);hv,hn,hf=mesh(H,(-3.2,15.8,-8.6),(3.2,21.0,.6),.095,36000);jv,jn,jf=mesh(JW,(-3.0,15.2,-7.4),(3.0,17.6,-2.6),.095,15000)
sd=lambda s:(lambda p:ss(.1,1.6,p[:,0]*s));ar=lambda s:(lambda p:ss(2.8,5.0,p[:,0]*s-(p[:,1]<13)*1.6*(p[:,1]>7)))
g={'Hips':((0,9.2,.4),(0,9.4,0),3.4),'Spine':((0,11,-.2),(0,12.8,0),3.6),'Chest':((0,14.4,.5),(0,16.6,1.2),3.5),'Neck':((0,17.7,-1.4),(0,18.1,-2.4),1.7)}
for s,q in((1,'R'),(-1,'L')):
    j=lambda b:J[b+q];m=ar(s);l=sd(s);g.update({'Shoulder'+q:(j('Shoulder'),j('Elbow')+A(0,1,0),1.6,m),'Elbow'+q:(j('Elbow'),j('Hand')+A(0,1,.3),1.2,m),'Hand'+q:(j('Hand')-A(0,.3,.1),j('Hand')-A(0,1.6,.3),1.0,m),'Fingers'+q:(j('Fingers')+A(0,-.2,0),j('Tips')+A(0,.3,0),.9,lambda p,m=m:m(p)*ss(4.5,3.9,p[:,1])*ss(-2.95,-2.6,p[:,2])),'Tips'+q:(j('Tips')-A(0,.1,0),j('Tips')-A(0,1.2,0),.9,lambda p,m=m:m(p)*ss(2.7,2.2,p[:,1])*ss(-3.0,-2.7,p[:,2])),'Thumb'+q:(j('Thumb')-A(0,.2,.1),j('Thumb')-A(.1*s,1.5,.6),.45,lambda p,m=m:m(p)*ss(-2.4,-2.75,p[:,2])),'Hip'+q:(j('Hip')-A(0,.3,0),j('Knee')+A(0,1,.2),1.7,lambda p,l=l:l(p)*ss(9.4,7.8,p[:,1])),'Knee'+q:(j('Knee')-A(0,.2,0),j('Foot')+A(0,.8,0),1.3,l),'Foot'+q:(j('Foot')-A(0,.5,0),j('Foot')+A(0,-1,-2.4),1.1,l)})
W=lambda p:weights(p,BN,g,3.,.06)
def WH(p): w=np.zeros((len(p),len(BN)));z=ss(-2.4,-1.4,p[:,2]);no=ss(1.05,.55,np.linalg.norm((p-A(0,18.0,-7.25))*A(1,1,.9),axis=1))*.8;w[:,BN.index('Head')]=(1-z)*(1-no);w[:,BN.index('Neck')]=z;w[:,BN.index('Nose')]=(1-z)*no;return w
one=lambda b:(lambda p:np.eye(len(BN))[[BN.index(b)]*len(p)])
S0,S1,S2,DK,PNK,MOS,LIC=map(hexc,('#4f4b3e','#665f4c','#3a382c','#16140f','#6e4a3e','#3f4820','#83866a'))
def hide(p,n_,cr,face=0):
    a=fbm(p*.35,3);b=fbm(p*1.7,5);c=mix(np.repeat(S0[None],len(p),0),np.repeat(S1[None],len(p),0),np.clip(.45+a+.3*b,0,1));c=mix(c,np.repeat(S2[None],len(p),0),np.clip(ss(.15,.5,-a)*.8,0,1));pk=np.clip((ss(3.4,1.6,p[:,1])*(np.abs(p[:,0])>6)*.55+ss(1.5,.4,p[:,1])*.3+face*.35*ss(-5.6,-6.8,p[:,2]))*(1+b),0,.7);c=mix(c,np.repeat(PNK[None],len(p),0),pk);c=mix(c,np.repeat(DK[None],len(p),0),np.clip(cr,0,1)*.86)
    li=.55*ss(.36,.60,noise(p*1.35,11)+.35*noise(p*5,2))*ss(-.2,.4,n_[:,1]);c=mix(c,np.repeat(LIC[None],len(p),0),li*.7);ms=mossy(p,n_);c=mix(c,np.repeat(MOS[None],len(p),0)*.6,ms*.8);wet=ss(2.6,.2,p[:,1]+b)*.5;return mix(c,np.repeat(hexc('#3b3223')[None],len(p),0),wet)*(1+.10*b)[:,None]
def mossy(p,n_): return np.clip(ss(.0,.5,n_[:,1]+.6*fbm(p*.6,9))*ss(13.5,16.5,p[:,1])*ss(-1.2,.8,p[:,2]+.4*np.abs(p[:,0])),0,1)
sk=[]
for vv,nn,ff,Wf,sc,fc in((v,n,f,W,1.,0),(hv,hn,hf,WH,.55,1),(jv,jn,jf,one('Jaw'),.5,1)):
    d,cr=wr(vv,sc);
    if fc: d=d*np.where(np.minimum(np.linalg.norm(vv-J['EyeR'],axis=1),np.linalg.norm(vv-J['EyeL'],axis=1))<.8,.2,1)
    p,m=push(vv,nn,ff,d);c=hide(vv,m,cr,fc)
    if vv is hv: ins=(vv[:,1]<17.05)&(nn[:,1]<-.35)&(vv[:,2]<-4.6)&(np.abs(vv[:,0])<1.7);c=np.where(ins[:,None],hexc('#4a2320')*(1+.3*noise(vv*3,1))[:,None],c)
    if vv is jv: ins=(vv[:,1]>16.9)&(vv[:,2]>-6.3)&(np.abs(vv[:,0])<1.4);c=np.where(ins[:,None],hexc('#5a2a26')*(1+.3*noise(vv*3,1))[:,None],c)
    sk.append(dict(v=p,n=m,c=c,i=ff,src=vv,W=Wf(vv)))
k.add('hide','Skin',*[box(dict(q,c=q['c']*np.where(np.minimum(np.linalg.norm(q['src']-J['EyeR'],axis=1),np.linalg.norm(q['src']-J['EyeL'],axis=1))<.6,1.,1.)[:,None]*(.62+.38*ss(-.8,.35,q['n'][:,1]))[:,None]),2.2) for q in sk])
# ── hair: thin and coarse on arms, chest and shins; moss in cushions on back and shoulders, hanging off him
hair=[]
P,N=scatter(v,n,f,21000,lambda c:(np.where((np.abs(c[:,0])>4.2)&(c[:,1]>5.4),1.2,.8)+(c[:,2]<-2)*(c[:,1]>13.5)*.5)*np.where((c[:,1]<10)&(c[:,1]>6)&(np.abs(c[:,0])<4),.15,1)*(c[:,1]>1.6)*np.where(np.minimum(*[np.linalg.norm(c-J['Hand'+q]-(J['Hand'+q]-J['Elbow'+q])*.35,axis=1) for q in('R','L')])<2.3,.06,1),R);o_=np.argsort(P[:,1]);P,N=P[o_],N[o_];tn_=np.clip(.45+.8*fbm(P*.5,6)+R.normal(0,.2,len(P)),0,1);c=mix(flat('#33291b',len(P)),flat('#8a7450',len(P)),tn_);h=coat(P,N,B.flow(P)+.45*np.stack([fbm(P*.9,q) for q in(1,2,3)],1)+.05*R.normal(0,1,(len(P),3)),R.uniform(.95,2.1,len(P))*np.where(np.abs(P[:,0])>5.2,.22+.78*ss(5.6,8.2,P[:,1]),.55+.45*ss(1.5,4.,P[:,1])),R.uniform(.07,.145,len(P)),c*.58,c*1.08,R,lift=.07,clump=.75,per=14,seg=2,bend=.9,soft=.97,jit=.10);lay(h,1.1);h['W']=W(P)[np.repeat(np.arange(len(P)),5)];hair.append(h)
P,N=scatter(v,n,f,60000,lambda c:1+0*c[:,0],R);m=mossy(P,N)>R.uniform(.35,.8,len(P));P,N=P[m][:17000],N[m][:17000];c=mix(flat('#3c471f',len(P)),flat('#7d8440',len(P)),np.clip(.4+.8*noise(P*1.6,4)+R.normal(0,.2,len(P)),0,1));h=coat(P+N*.02,N,A(0,-.7,0)+R.normal(0,.6,(len(P),3)),R.uniform(.12,.34,len(P)),np.full(len(P),.10),c*.40,c,R,lift=.9,clump=.5,per=12,seg=1);h['W']=np.repeat(W(P),3,0);hair.append(h)
P,N=scatter(v,n,f,3000,lambda c:np.where((c[:,1]>14.5)&(np.abs(c[:,0])>3.6)&(c[:,1]<18),1,0),R);m=(N[:,1]<.45)&(N[:,1]>-.5);P,N=P[m][:330],N[m][:330];c=mix(flat('#3c471f',len(P)),flat('#7d7a40',len(P)),R.rand(len(P)));h=fall(P,N,R.uniform(.7,2.6,len(P)),R.uniform(.05,.12,len(P)),c*.6,c,R,seg=5,rise=.2);h['W']=np.repeat(W(P),12,0);hair.append(h)
# whiskers, brows, beard, the wisps on his crown
wh=lambda b,P,O,L,w,c0,c1,**q:hair.append(k.on(b,fall(P,O,L,w,mix(flat(c0,len(P)),flat(c1,len(P)),R.rand(len(P)))*.6,mix(flat(c0,len(P)),flat(c1,len(P)),R.rand(len(P))),R,**q)))
for s,q in((1,'R'),(-1,'L')):
    m=60;P=np.c_[s*R.uniform(.75,1.75,m),17.35+R.normal(0,.16,m),0*np.ones(m)];P[:,2]=-6.95+.42*(np.abs(P[:,0])-.7);wh('Whisk'+q,P,np.c_[s*R.uniform(.6,1.5,m),R.uniform(-.35,.45,m),R.uniform(-.7,.1,m)],R.uniform(.8,2.4,m),R.uniform(.022,.05,m),'#6d6450','#b8ae94',rise=.85,wave=.02,drop=.35,seg=6)
    m=90;x=R.uniform(.3,1.95,m);P=np.c_[s*x,19.22+.10*np.sin(x*2),-6.42+.18*x*x];wh('Brow'+q,P,np.c_[s*R.uniform(.2,1.0,m),R.uniform(.1,1.1,m),-R.uniform(.3,1,m)],R.uniform(.35,1.05,m),.045,'#4c4632','#8a8062',rise=.6,seg=4)
m=420;x=R.uniform(-1.75,1.75,m);P=np.c_[x,15.95+.25*(x/1.7)**2+R.normal(0,.12,m),-6.55+.42*x*x+R.uniform(0,.7,m)];wh('Beard',P,np.c_[x*.25,-.6*np.ones(m),-R.uniform(.2,.9,m)],R.uniform(.9,2.9,m)*(1-.28*np.abs(x)),R.uniform(.04,.10,m),'#4b5030','#8e8a5e',rise=.28,seg=6)
m=420;P=np.c_[R.normal(0,1.0,m),20.35+0*R.rand(m),-4.2+R.normal(0,.9,m)];P[:,1]=18.9+1.72*np.sqrt(np.maximum(.05,1-(P[:,0]/2.05)**2-((P[:,2]+4.1)/2.0)**2));wh('Head',P,np.c_[P[:,0]*.7,R.uniform(.3,1,m),(P[:,2]+4.1)*.8+R.uniform(-.6,.4,m)],R.uniform(.5,1.9,m),R.uniform(.035,.09,m),'#4b5030','#7f7a50',rise=.4,seg=5)
k.add('hair','Feather',*hair)
# ── ears, nails, teeth, eyes
bare=[];eh=[]
for s,q in((1,'R'),(-1,'L')):
    a,b=ear(J['Ear'+q]-A(.45*s,0,0),(s*1.,-.12,.42),(s*.25,-.1,-1),2.9,.85,S0,PNK*.8,R,hairs=500,hl=.28);bare+=[k.on('Ear'+q,x) for x in a];eh+=[k.on('Ear'+q,x) for x in b]
k.add('earhair','Hair',*eh)
hn_=[]
def nail(b,c,d,up,w,l): d,up=unit(A(*d)),unit(A(*up));x=np.cross(d,up);hn_.append(k.on(b,sheet(lambda u,vv:A(*c)+x*(np.sin((u-.5)*2.4)*w)[:,None]+up*(np.cos((u-.5)*2.4)*w*.55-.12*w*vv)[:,None]+d*(l*(vv-.35)-.25*l*(2*u-1)**2*vv)[:,None],8,6,lambda u,vv,p:mix(flat('#5a4a36',len(u)),flat('#a8977a',len(u)),ss(.6,1,vv))*(.8+.2*noise(np.c_[u*8,vv*2,0*u],1))[:,None])))
for s,q in((1,'R'),(-1,'L')):
    for i in range(4):
        z=-2.55+.72*i;l=(1.0,1.18,1.1,.85)[i];nail('Tips'+q,(7.2*s+.14*s,4.2-2.55*l-.1,z-.1),(0,-1,0),(s,0,0),.30,.55);x=(-1.0,-.32,.32,.92)[i];nail('Foot'+q,((3.35+x*1.05)*s,.62,-2.95+.18*abs(i-1)),(0,-.25,-1),(0,1,0),(.40,.32,.30,.27)[i],.5)
    nail('Thumb'+q,(6.85*s,3.15,-3.62),(0,-1,-.1),(0,0,-1),.30,.55)
for x,l,w in((-1.05,.62,.20),(-.55,.38,.17),(.3,.46,.18),(.95,.80,.22)): hn_.append(k.on('Jaw',tube([(x,16.95,-6.35),(x*1.03,17.05+l*.5,-6.45),(x*1.06,17.0+l,-6.38)],lambda t,w=w:w*(1-t)**.35+.01,lambda u,vv,p:mix(flat('#6d5433',len(u)),flat('#c4b48c',len(u)),ss(.0,.5,vv))*(1+.2*noise(p*4,2))[:,None],9,8)))
for q in hn_:
    pass
ey=[];ld=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q]+A(0,-.03,.30);d=A(.12*s,-.03,-1);ey.append(k.on('Eye'+q,eye(o,d,.33,('#7a5520','#33230f'),pup=.40,white='#5e4c36')));ld.append(k.on('Lid'+q,lid(o,d,.365,(1,0,0),-1.08,'#241c14','#4f4334',cover=(-.38,1.2),wide=1.35)));
    skn=lambda u,vv,p:mix(flat('#5a4a3a',len(u)),flat('#2c231b',len(u)),np.clip(.45+.8*noise(p*5,2),0,1))*(.75+.25*np.sin(vv*46)[:,None]**2)
    for y0,h0,r0,out in((.03,.27,.115,-.22),(.16,.34,.13,-.26),(-.05,-.25,.085,-.20),(-.17,-.36,.10,-.16),(-.31,-.44,.075,-.08)): # old lids: folds of his own hide over and under, the bags of two hundred years
        ts=np.linspace(-1,1,13);ld.append(k.on('Head',tube([o+A(t*.50,y0+(h0-y0)*(1-abs(t)**2.2)*(1 if h0>0 else 1)-.10*s*t*(1 if h0>0 else -.4),out+.24*abs(t)**2) for t in ts],lambda t,r0=r0:r0*np.sin(np.pi*np.clip(t,.05,.95))**.7,skn,8,26)))
k.add('eyes','Eyes',*ey);k.add('bare','Skin',*bare,*ld)
# ── cloth: sacking apron on a rope, his own bad knitting, a hat that was never his
def weave(p,c,s,fr=9.): return np.repeat(hexc(c)[None],len(p),0)*(.82+.13*np.sin(p[:,0]*fr+p[:,2]*fr)*1+.13*np.sin(p[:,1]*fr)+.22*fbm(p*.8,s))[:,None]
def apron(u,vv): a=(u-.5)*3.7;r=1+.05*np.sin(a*7)*vv+.10*vv+.03*np.sin(a*17+vv*4);y=9.95-.2*np.cos(a)-4.7*vv*(1-.10*np.sin(a*3)**2)*(1-.05*np.abs(noise(np.c_[u*38,0*u,0*u],3))-.07*np.abs(noise(np.c_[u*11,0*u,0*u],5))-.30*np.exp(-((u-.21)/.012)**2)-.22*np.exp(-((u-.62)/.010)**2)-.16*np.exp(-((u-.86)/.014)**2));return np.c_[np.sin(a)*(4.55-.25*vv)*r,y,-.35-np.cos(a)*(4.25-.55*vv)*r]
ap=sheet(apron,150,18,lambda u,vv,p:weave(p,'#7d6a4c',5)*(1-.45*ss(.55,1,vv+.4*noise(p*.9,8)))[:,None]*(1-.5*ss(.30,.36,noise(p*.8,12)))[:,None])
if (ap['n'][:,2]*-1+0).mean()<0: ap['i']=ap['i'][:,::-1];ap['n']=-ap['n']
def Wc(p): h=ss(8.8,6.2,p[:,1])*.42;w=np.zeros((len(p),len(BN)));w[:,BN.index('Hips')]=1-h;s=ss(-1.5,1.5,p[:,0]);w[:,BN.index('HipR')]=h*s;w[:,BN.index('HipL')]=h*(1-s);return w
ap['W']=Wc(ap['v']);cl=[ap];m=260;u_=R.uniform(.01,.99,m);P=apron(u_,0*u_+.985);q=fall(P,np.c_[R.normal(0,.2,m),-np.ones(m),R.normal(0,.2,m)],R.uniform(.15,.55,m)*(1+(R.rand(m)<.12)*1.5),.035,flat('#4a3e2b',m),flat('#8a7650',m),R,seg=3);q['W']=Wc(q['v']);cl.append(q) # threads out of the hem
if 1: pass
def patch(u0,v0,w,h_,c): q=sheet(lambda u,vv:apron(u0+(u-.5)*w,v0+(vv-.5)*h_)*A(1.012,1,1)+A(0,0,-.05),9,8,lambda u,vv,p:weave(p,c,9,14)*(1-.45*((np.abs(u-.5)>.42)|(np.abs(vv-.5)>.42)))[:,None]);(q['n'][:,2].mean()>0) and (q.update(i=q['i'][:,::-1],n=-q['n']));q['W']=Wc(q['v']);cl.append(q)
patch(.33,.45,.13,.30,'#565a56');patch(.70,.62,.11,.24,'#7a4a34')
th=np.linspace(0,2*np.pi,60);rp=[tube(np.c_[np.sin(th)*4.62+.10*np.sin(th*46+o),9.85-.25*np.cos(th)+.13*np.cos(th*46+o),-.30-np.cos(th)*4.3],lambda t:.13+0*t,lambda u,vv,p:weave(p,'#8f7a52',2,20),6,220) for o in(0,np.pi)];cl+=[k.on('Hips',q) for q in rp]
def scf(bone,pts,w,tk,L,n_): # knitting: stripes, ribs of stitches
    P=curve(pts,n_+1);d=unit(np.gradient(P,axis=0));return P,d
sp=np.array([(np.sin(a)*2.75,17.25+.35*np.cos(a*2)-.55*np.cos(a),-1.35-np.cos(a)*2.55) for a in np.linspace(0,2*np.pi,26)])
def kn(p,t,u,rows): return np.where((np.floor(t*rows)%2==0)[:,None],hexc('#70402a'),hexc('#54564f'))*(.72+.28*np.abs(np.sin(u*np.pi*2*9))[:,None])*(.80+.20*np.abs(np.sin(t*np.pi*rows*7))[:,None])*(1+.25*fbm(p*1.2,4))[:,None]
cl.append(k.on('Chest',tube(sp,lambda t:.62*(1+.06*np.sin(t*40))+.03*np.sin(t*np.pi*2*70),lambda u,vv,p:kn(p,vv,u,14),18,150)))
tl=[(-1.5,16.9,-3.9),(-1.8,15.6,-4.35),(-1.75,14.0,-4.55),(-1.95,12.3,-4.75),(-1.9,11.0,-4.7)]
def sct(u,vv): P=curve(tl,40);i=vv*39;j=np.clip(i.astype(int),0,38);c=P[j]+(P[j+1]-P[j])*(i-j)[:,None];a=u*2*np.pi;return c+np.c_[np.cos(a)*.72,0*a,np.sin(a)*(.20+.05*np.sin(vv*60))]
cl.append(k.on('Scarf',outward(sheet(sct,18,90,lambda u,vv,p:kn(p,vv*.5,u,14)),A(-1.8,14,-4.45))));m=40;P=np.c_[-1.9+R.uniform(-.65,.65,m),np.full(m,11.05),-4.7+R.normal(0,.08,m)];cl.append(k.on('Scarf',fall(P,np.c_[R.normal(0,.2,m),-np.ones(m),0*np.ones(m)],R.uniform(.5,.8,m),.07,flat('#59382a',m),flat('#8d4a2a',m),R,seg=3)))
hx=J['Hat'];hr=[(0,1.62),(.55,1.60),(.80,1.52),(.86,1.38),(.80,.95),(.76,.45),(.78,.22),(1.05,.12),(1.34,.16),(1.42,.10),(1.36,.03),(1.0,0),(0,.02)]
def hatf(u,vv): a=u*2*np.pi;i=vv*(len(hr)-1);j=np.clip(i.astype(int),0,len(hr)-2);H_=np.array(hr);q=H_[j]+(H_[j+1]-H_[j])*(i-j)[:,None];r=q[:,0]*(1+.05*np.sin(a*2+1)+.04*np.sin(a*5+q[:,1]*4));y=q[:,1]+.10*np.sin(a+1)*(q[:,1]>1)-.10*np.cos(a*2)*(q[:,0]>1);p=np.c_[np.cos(a)*r,y,np.sin(a)*r];p[:,0]+=.10*p[:,1]-.12*np.exp(-((p[:,1]-.8)/.3)**2)*(np.cos(a)>.4);return p@euler(-.10,.3,-.16).T+hx-A(.12,.62,-.1)
cl.append(k.on('Hat',outward(sheet(hatf,40,48,lambda u,vv,p:np.where(((vv>.42)&(vv<.52))[:,None],hexc('#4a2420'),hexc('#2c2624'))*(1+.35*fbm(p*2.2,6)+.10*noise(p*14,2))[:,None]),hx+A(0,.5,0))))
[box(q_,1.6) for q_ in cl if 'u' not in q_];k.add('cloth','Web',*cl)
# ── stones grown into his shoulders, toadstools, the empty jar on his belt; cup and jam
st=[]
def stone(b,c,r,col,s_): 
    c=A(*c)
    def fs(u,vv): a=u*2*np.pi;e=(vv-.5)*np.pi;d=np.c_[np.cos(a)*np.cos(e),np.sin(e),np.sin(a)*np.cos(e)];return c+d*A(*r)*(1+.55*noise(d*1.6+s_,s_)+.16*noise(d*5+s_,2))[:,None]
    st.append(k.on(b,outward(sheet(fs,22,16,lambda u,vv,p:np.repeat(hexc(col)[None],len(u),0)*(1+.5*fbm(p*2,3))[:,None]),c)))
for i,(x,y,z,r) in enumerate(((3.6,18.4,1.6,.9),(-3.3,18.6,1.9,1.1),(-1.6,18.9,2.6,.8),(4.9,18.2,1.2,.6),(1.4,18.9,2.5,.65),(-5.2,18.0,1.0,.55))): stone('Chest',(x,y,z),(r,r*.6,r*.85),('#6d6a62','#7d776a')[i%2],i+1)
for x,z,h_ in((2.0,1.6,.9),(2.35,1.9,.6),(1.75,2.0,.5),(-2.4,1.5,.7),(-2.1,1.9,.45)):
    b0=A(x,18.55,z);st.append(k.on('Chest',tube([b0,b0+A(.05,h_*.6,.05),b0+A(.12,h_,.02)],lambda t:.10-.03*t,lambda u,vv,p:flat('#b8a98a',len(u)),7,6)));c=b0+A(.12,h_,.02);r=.30+.25*h_
    st.append(k.on('Chest',outward(sheet(lambda u,vv,c=c,r=r:c+np.c_[np.cos(u*6.2832)*r*np.sin(vv*np.pi*.62),.42*r*np.cos(vv*np.pi*.62)*1.5-.05,np.sin(u*6.2832)*r*np.sin(vv*np.pi*.62)],16,8,lambda u,vv,p:mix(flat('#8a4a2a',len(u)),flat('#b9925a',len(u)),vv)*(1+.3*noise(p*7,3))[:,None]),c-A(0,.3,0))))
def lathe(b,c,pr,cf,seg=20,n_=30,tilt=(0,0,0)): H_=np.array(pr,float);c=A(*c);return k.on(b,outward(sheet(lambda u,vv:(lambda i,j:(lambda q:np.c_[np.cos(u*6.28319)*q[:,0],q[:,1],np.sin(u*6.28319)*q[:,0]]@euler(*tilt).T+c)(H_[j]+(H_[j+1]-H_[j])*(i-j)[:,None]))(vv*(len(H_)-1),np.clip((vv*(len(H_)-1)).astype(int),0,len(H_)-2)),seg,n_,cf),c+A(0,.1,0)))
dg=J['Dangle'];glass=lambda u,vv,p:flat('#8fa09a',len(u))*(.75+.25*np.sin(u*6.28)+.1*noise(p*5,2))[:,None]
jar=lathe('Dangle',dg-A(0,1.55,.1),[(0,-.62),(.46,-.62),(.52,-.5),(.52,.32),(.40,.50),(.42,.62),(.36,.62),(.36,.45),(0,-.5)],glass);cord=k.on('Dangle',tube([dg+A(0,.1,0),dg+A(.05,-.5,-.05),dg+A(0,-.98,-.1)],lambda t:.05+0*t,lambda u,vv,p:weave(p,'#8f7a52',2,20),6,8))
k.add('stone','Bark',*st);k.add('nails','Horn',*hn_,cord)
k.add('jar','Eyes',jar)
c=A(-6.45,2.95,-3.5);tin=lambda u,vv,p:np.repeat(hexc('#8b8a80')[None],len(u),0)*(.8+.5*fbm(p*3,4))[:,None]
k.add('hold-cup','Horn',lathe('Hold',c,[(0,-.62),(.55,-.62),(.60,-.55),(.62,.55),(.66,.60),(.60,.60),(.56,.30),(0,.28)],tin),k.on('Hold',tube([c+A(.60,.35,0),c+A(1.0,.30,0),c+A(1.05,-.2,0),c+A(.60,-.38,0)],lambda t:.065+0*t,tin,8,16)))
k.add('hold-jam','Eyes',lathe('Hold',c-A(0,.1,0),[(0,-.62),(.55,-.62),(.62,-.5),(.62,.35),(.48,.55),(.50,.70),(.42,.70),(.42,.30),(0,.26)],lambda u,vv,p:np.where((vv<.42)[:,None],hexc('#5a1220'),hexc('#9aa39a'))*(.8+.2*np.sin(u*6.28))[:,None]))
k.save()
