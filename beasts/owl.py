"""The barn owl of the hollow oak (31 Dec, to Jamie's picture: white heart of a face with a gold rim, black eyes, white breast finely specked, back of gold and grey; she was a tawny before). python3 beasts/owl.py → assets/people/owl.glb. 38 cm, a metre across. Bark colours: cream feathers with a dark shaft and cross bars, a face of fine radiating plumes, black eyes, one toe scarred.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from bird import *
S=.0326*1.25;R=np.random.RandomState(8);OUT='assets/people/owl.glb'
J={'Root':(0,0,0),'Body':(0,14.0,.6),'Neck':(0,24.6,.4),'Head':(0,27.4,0),'Jaw':(0,29.2,-5.6),'EyeR':(2.75,31.3,-5.0),'EyeL':(-2.75,31.3,-5.0),'LidR':(2.75,31.3,-5.0),'LidL':(-2.75,31.3,-5.0),'Tail':(0,9.4,5.0),'TailR':(.7,9.3,5.2),'TailL':(-.7,9.3,5.2)}
PAR={'Root':None,'Body':'Root','Neck':'Body','Head':'Neck','Jaw':'Head','EyeR':'Head','EyeL':'Head','LidR':'Head','LidL':'Head','Tail':'Body','TailR':'Tail','TailL':'Tail'}
for s,q in((1,'R'),(-1,'L')):
    J.update({'Thigh'+q:(2.9*s,10.4,.4),'Shin'+q:(3.3*s,7.6,-2.6),'Shank'+q:(3.0*s,4.9,1.0),'Foot'+q:(3.0*s,.8,-.6),'Toes'+q:(3.0*s,.6,-1.0),'Hallux'+q:(3.0*s,.6,-.2)});PAR.update({'Thigh'+q:'Body','Shin'+q:'Thigh'+q,'Shank'+q:'Shin'+q,'Foot'+q:'Shank'+q,'Toes'+q:'Foot'+q,'Hallux'+q:'Foot'+q})
J={k:A(*v) for k,v in J.items()};wingbones(J,PAR,(4.7,22.6,-.6),7.6,9.6,6.2);BN=list(J)
B=Body();B.egg((0,17.6,-.6),(7.2,9.2,6.6),flow=(0,-1,.18)).egg((0,12.0,1.0),(6.0,5.6,5.9),3,flow=(0,-1,.35)).cone((0,10.6,3.4),(0,7.6,6.4),3.0,1.8,2,flow=(0,-1,.6)).cone((0,22,0),(0,29,-.1),6.6,6.3,3,flow=(0,-1,.12))
B.egg((0,31.4,.2),(6.7,5.7,5.9),2,flow=(0,-.75,1)).both(lambda s:B.egg((2.8*s,31.0,-3.3),(3.7,4.3,2.7),1.2,flow=(s,0,.4))).cone((0,33.6,-4.9),(0,30.0,-6.0),.8,.6,1.0,flow=(0,1,.3))
B.both(lambda s:B.egg((2.95*s,31.3,-6.6),(1.10,1.12,1.7),.8,cut=True))
B.both(lambda s:B.cone((2.9*s,10.6,.2),(3.3*s,7.8,-2.2),2.9,2.1,1.6,flow=(0,-1,.1)).cone((3.3*s,7.8,-2.2),(3.0*s,4.9,.8),1.9,1.25,1.,flow=(0,-1,.2)).cone((3.0*s,4.9,.8),(3.0*s,1.3,-.6),1.2,.85,.6,flow=(0,-1,-.2)))
lo,hi=(-9,.2,-9),(9,38.5,11);v,n,f=mesh(B,lo,hi,.42,8000);vf,nf,ff=mesh(B,lo,hi,.40)
sd=lambda s:(lambda p:ss(-.2,1.4,p[:,0]*s));SG={'Body':((0,20,-.4),(0,11,1.5),5.6),'Neck':((0,24.6,0),(0,26.6,0),5.0),'Head':((0,31.5,.6),(0,31,-4),5.2),'Tail':((0,9,5),(0,7.6,6.6),1.6)}
for s,q in((1,'R'),(-1,'L')): SG.update({'Thigh'+q:((2.9*s,10.2,.2),(3.2*s,8.4,-1.6),2.0,sd(s)),'Shin'+q:((3.3*s,7.4,-2.2),(3.0*s,5.2,.6),1.4,sd(s)),'Shank'+q:((3.0*s,4.6,.6),(3.0*s,1.2,-.5),1.0,sd(s))})
W=lambda p:weights(p,BN,SG,3.,.3)
CR,TW,BR,DB,GY=hexc('#ddd3c4'),hexc('#b4915f'),hexc('#7f7770'),hexc('#33291f'),hexc('#a59a8e')
E=np.stack([J['EyeR'],J['EyeL']])
def eyed(p): return np.minimum(*[np.hypot((p[:,0]-e[0])/1.0,(p[:,1]-e[1]+.35)/1.18) for e in E])
def disc(p): # the heart of the face: two lobes running down to a point; 3.6 is its rim, less is inside; only the front
    q=np.c_[np.abs(p[:,0]),p[:,1]];a,b=A(2.45,32.1),A(0,28.3);h=np.clip(((q-a)@(b-a))/((b-a)@(b-a)),0,1);d=np.linalg.norm(q-a-h[:,None]*(b-a),axis=1)-(3.25-1.75*h);return np.where(p[:,2]<-1.2,np.maximum(d+3.6,.0),9.)
bare=lambda c:(np.minimum(*[np.linalg.norm((c-e)*A(1,1,.0),axis=1) for e in E])<.92)&(c[:,2]<-3.5)|((np.abs(c[:,0])<.42)&(c[:,1]>28.4)&(c[:,1]<30.4)&(c[:,2]<-5.9))
ln=lambda p:(.5+.5*ss(3.8,4.9,np.where(p[:,1]>25.5,disc(p),9)))*np.where(p[:,1]>27,1.5+.6*ss(-3,3,p[:,2]),np.where(p[:,1]<6.6,.9,np.where((np.abs(p[:,0])>2)&(p[:,1]<9.5),1.7,2.35)))
P,N=scatter(vf,nf,ff,60000,lambda c:np.where(bare(c)|(disc(c)<3.75),0,1)*np.where(c[:,1]>26,2.4,1),R);P,N=spaced(P,N,lambda p:ln(p)*.24,R);o=np.argsort(P[:,1]+.4*(P[:,1]>28)*-P[:,2]);P,N=P[o],N[o];F=B.flow(P)+.10*np.stack([noise(P*.35,k) for k in(1,2,3)],1);L=ln(P)*(1+R.normal(0,.08,len(P)))*(1+.55*ss(20.5,23,P[:,1])*ss(28,26,P[:,1]))*np.where(P[:,1]>27,1.12,1.28) # longer at the neck, where the skin folds when she turns her head
def pattern(P,N,seed=0): # what one feather looks like: breast cream with a dark shaft and bars, back brown, freckled
    m=len(P);bk=np.clip(ss(-1.5,2.0,P[:,2]+.25*np.abs(P[:,0])-1.0),0,1)*(P[:,1]<27)+(P[:,1]>=27)*np.maximum(ss(-3.2,.5,P[:,2]),ss(4.1,4.6,disc(P))*ss(29,31.5,P[:,1]));k=fbm(P*.35,seed);tw=np.clip(.45+.7*k+R.normal(0,.12,m),0,1)[:,None]
    gy=ss(-.12,.18,fbm(P*.55,seed+11)+R.normal(0,.10,m))[:,None];g=(CR*(1-tw*.16)+TW*tw*.16)*(1-bk)[:,None]+(TW*(1-gy*.75)+BR*gy*.75)*bk[:,None];spk=(R.rand(m)<.30*(1-bk)*(P[:,1]<25)+.55*bk)*1.;g=g*(1+R.normal(0,.07,(m,1)));leg=ss(9.5,7,P[:,1])[:,None];g=g*(1-leg)+CR*.95*leg;dq=disc(P);rg=(ss(3.45,3.6,dq)*ss(4.35,4.0,dq)*(P[:,1]>25.5))[:,None];g=g*(1-rg)+hexc('#8a6a45')*rg;ph=R.rand(m)*.6;dk=(1-.8*leg[:,0])*R.uniform(.7,1,m)
    def col(t,e):
        s=(.10+.22*bk if e==0 else 0);b=.16*bk*ss(.2,.8,np.sin((t*6.5+ph)*2*np.pi));dot=spk*(.85 if e==0 and .55<t<.95 else 0);a=np.clip((s+b+dot)*dk,0,.92)[:,None];wh=(spk*bk*(1 if t>=.95 else 0))[:,None]*.8;return ((g*(1-a)+DB*a)*(1-wh)+CR*wh)*(.66+.34*min(1,t*2.2)) # a dark drop on the shaft, and on the back a white one at its tip
    return col
ct=plume(P,N,F,L,L*np.where(P[:,1]>27,.44,.40),pattern(P,N,3),R,lift=.10,rows=(0,.34,.74,1),wide=(.5,1,.70,0),soft=.95,jit=.07,droop=.08);lay(ct,10.,.7);ct['W']=W(ct['src'])
# down along every edge, so that nothing on her has a hard outline
P,N=scatter(vf,nf,ff,17000,lambda c:np.where(bare(c)|(disc(c)<4.6),0,1)*np.where(c[:,1]<10,2.,1)*np.where((c[:,2]<0)&(c[:,1]<27),1.8,.8),R);F=B.flow(P)+.35*np.stack([noise(P*.5,k) for k in(4,5,6)],1);L=ln(P)*R.uniform(.75,1.25,len(P));bk=ss(-1.5,2.5,P[:,2])[:,None]*(P[:,1:2]>9);c=(CR*(1-bk)+TW*bk)*(1+R.normal(0,.2,(len(P),1)));fr_=ss(1.5,-1.5,P[:,2])*(P[:,1]>7);dn=coat(P+N*(.16*fr_)[:,None],N,F,L*(1+.25*fr_),.12-.045*fr_,c*(.5+.38*fr_[:,None]),c,R,lift=.2,clump=.4,per=5,seg=1,soft=1.);dn['W']=W(dn['src'])
# ── the face: hair-fine plumes lying outward from each eye, in faint rings; a dark rim; two pale brows
P,N=scatter(vf,nf,ff,15000,lambda c:np.where((disc(c)<4.25)&~bare(c),1,0),R);ei=np.argmin(np.stack([np.linalg.norm(P-e,axis=1) for e in E]),0);F=(P-E[ei])*A(1,1,.15)+A(0,-.5,0);d=disc(P);a=np.arctan2(P[:,1]-E[ei,1],np.abs(P[:,0])-2.75)
c=mix(np.repeat(hexc('#fbf7f0')[None],len(P),0),np.repeat(hexc('#eadccb')[None],len(P),0),np.clip(.25+.10*np.sin(d*5.2)+.15*noise(P*1.5,2),0,1));rs=(ss(1.7,.9,eyed(P))*ss(.4,-.8,(np.abs(P[:,0])-2.75))*.75)[:,None];c=c*(1-rs)+hexc('#a5673a')*rs;rim=ss(3.12,3.24,d);c=c*(1-rim)[:,None]+(mix(np.repeat(hexc('#4a2f1c')[None],len(P),0),np.repeat(hexc('#b08a52')[None],len(P),0),ss(3.50,3.72,d))*(1+.15*np.sin(np.arctan2(P[:,1]-30.6,P[:,0])*46))[:,None])*rim[:,None];br=ss(1.5,.7,np.abs(np.abs(P[:,0])-1.0-.28*(P[:,1]-31)))*ss(30.6,31.6,P[:,1])*(d<4.2);c=c*(1-br)[:,None]+hexc('#d6ccb8')*br[:,None];nr=ss(1.25,.95,eyed(P))[:,None];c=c*(1-.5*nr);wsk=ss(1.3,.5,np.abs(P[:,0]))*ss(30.6,30,P[:,1]);c=c*(1-wsk)[:,None]+hexc('#c9bda6')*wsk[:,None]
fc=coat(P+N*.10,N,F,.62+.20*ss(1.3,3.5,d)+.10*rim,np.full(len(P),.13),c*.90,c*(1+R.normal(0,.035,(len(P),1))),R,lift=.03,clump=.0,per=6,seg=1,soft=1.,jit=.05);fc=only(BN,'Head',fc)
# ── wings and tail, barred
def pc(i,t,e): t=np.asarray(t);b=ss(-.15,.35,np.sin((t*5.2+.17*i+(.12 if e<0 else 0))*2*np.pi))[:,None];bg=(TW*1.08 if e>=.5 else CR*.97);c=bg*(.35+.65*b)+(BR*.9)*(1-b)*.65;c=c*(1-.35*ss(.86,1,t))[:,None];return c*.72 if e==0 else c
def cov(k,m,side):
    P=np.c_[R.uniform(-6,6,m),R.uniform(12,24,m),np.full(m,4. if side>0 else -6.)];g=pattern(P,None,7+k);sp=(R.rand(m)<(.16 if side>0 and k<3 else 0))[:,None]
    return lambda t,e:g(t,e)*(1-sp*(t>.55)*(e>0))+CR*sp*(t>.55)*(e>0)
import bird as _b;_pl=_b.plume
_b.plume=lambda P,N,F,L,W,c,R,lift=.06,rows=0,wide=0,**k:lay(_pl(P,N,F,np.asarray(L)*1.16,np.asarray(W)*.80,c,R,lift=lift,rows=(0,.28,.60,.86,1),wide=(.45,1,.90,.48,0),soft=.9,**k),10.,.7)
fl,sm=wing(J,BN,dict(prim=[16.5,17.6,18.6,19.6,20.4,20.8,20.4,18.8,16.0,12.4],sec=15.0,w=(4.3,4.6),pc=pc,sc=pc,cov=cov,notch=.22,skin=BR,rows=[(8.0,2.4,1.2,20),(6.0,1.9,.7,26),(4.4,1.5,.2,32),(3.0,1.2,-.2,38)]),R)
tl=tail((0,9.4,5.0),BN,lambda x:'TailR' if x>.2 else 'TailL' if x<-.2 else 'Tail',12,12.4,3.6,pc,spread=.20,down=-1.35)
# scapulars with their row of pale spots
P,N=scatter(vf,nf,ff,2200,lambda c:np.where((np.abs(c[:,0])>2.6)&(c[:,1]>17)&(c[:,1]<25.5)&(c[:,2]>.6),1,0),R);P,N=spaced(P,N,lambda p:np.full(len(p),.74),R);P,N=P[np.argsort(P[:,1])],N[np.argsort(P[:,1])];g=pattern(P,N,9);sp=(R.rand(len(P))<.22)[:,None]*.75;sc=plume(P,N,np.c_[np.sign(P[:,0])*.25,-np.ones(len(P)),np.full(len(P),.3)],R.uniform(3.8,5.2,len(P)),1.75,lambda t,e:g(t,e)*(1-sp*(e>0)*(t>.4))+CR*sp*(e>0)*(t>.4),R,lift=.12,rows=(0,.28,.60,.86,1),wide=(.45,1,.9,.48,0));sc['W']=W(sc['src'])
# ── bill, eyes, lids, feet
hc=lambda u,v,p:mix(np.repeat(hexc('#6f664e')[None],len(u),0),np.repeat(hexc('#a89b78')[None],len(u),0),ss(.2,.8,v))*(1+.15*noise(p*4,3))[:,None]
bill=[only(BN,'Head',tube([(0,31.1,-6.2),(0,30.4,-7.15),(0,29.3,-7.55),(0,28.35,-7.15)],lambda t:.50*(1-t**1.9)+.03,hc,14,14)),only(BN,'Jaw',tube([(0,29.5,-6.0),(0,29.0,-6.75),(0,28.75,-6.95)],lambda t:.40*(1-.8*t**2),hc,10,6))]
eyes=[];lid=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q]+A(0,0,.30);M=euler(0,-s*.22,0);r=.98 # set in, with a dark rim, as in Jamie's picture
    def ball(u,v,o=o,M=M): a=v*2.0;t=u*2*np.pi;return np.c_[np.sin(a)*np.cos(t)*r,np.sin(a)*np.sin(t)*r,-np.cos(a)*r*(1+.09*np.exp(-(a/.75)**4))]@M.T+o
    eyes.append(only(BN,'Eye'+q,sheet(ball,34,20,lambda u,v,p:mix(flat('#030202',len(u)),mix(flat('#120a07',len(u))*(1+.3*noise(np.c_[np.cos(u*6.283)*8,np.sin(u*6.283)*8,v*9],3))[:,None],flat('#080505',len(u)),ss(.42,.47,v)),ss(.29,.32,v)))))
    lid.append(only(BN,'Head',tube([o+(M@A(np.cos(a)*.93,np.sin(a)*.90,-.47)) for a in np.linspace(0,2*np.pi,19)],lambda t:.19+0*t,lambda u,v,p:flat('#1d120d',len(u))*(.8+.2*np.cos(u*6))[:,None],6,36)))
    def cap(u,v,o=o,M=M): a=(u-.5)*2.7;b=2.2-1.35*v;return np.c_[np.sin(a)*np.cos(b)*np.sign(np.cos(b)+1e-6)*1.,np.sin(b),-np.cos(a)*np.cos(b)]*1.11@M.T+o
    l=sheet(cap,16,10,lambda u,v,p:mix(flat('#efe5d6',len(u)),flat('#8a5c3a',len(u)),ss(.9,1,v)));lid.append(only(BN,'Lid'+q,l))
lc=lambda p:flat('#a89a80',len(p))*(1+.2*noise(p*2,3))[:,None]
lg=[x for q in('R','L') for x in leg(J,BN,q,lc,(1.9,'#1c1714'),r=(.5,.5),rt=.52,toe=(2.6,3.0,2.5,2.0),ang=(-.62,-.05,.62))[1:]]
fz=[]
for q in('R','L'): # feathered toes
    c=J['Foot'+q];m=900;an=R.choice([-.62,-.05,.62],m)*(1 if q=='R' else -1);d=np.c_[np.sin(an),0*an,-np.cos(an)];k=R.rand(m)*2.3;th=R.uniform(-1.3,1.3,m);P=c+d*k[:,None]+np.c_[np.cos(an)*np.sin(th)*.55,.12+np.cos(th)*.50,np.sin(an)*np.sin(th)*.55]*(1-.12*k)[:,None];N=unit(np.c_[np.cos(an)*np.sin(th),np.cos(th),np.sin(an)*np.sin(th)]);cc=CR*(1+R.normal(0,.12,(m,1)))*.92;fz.append(only(BN,'Toes'+q,coat(P,N,d+A(0,-.35,0),np.full(m,.8),np.full(m,.10),cc*.55,cc,R,lift=.15,clump=.3,per=5,seg=1)))
sk=dict(v=v,n=n,c=mix(np.repeat((CR*.66)[None],len(v),0),np.repeat((TW*.62)[None],len(v),0),ss(-1.5,1.5,v[:,2])),i=f,src=v,W=W(v))
dv_=disc(v);sk['c']=np.where(((dv_<3.2)&(v[:,1]>25.5))[:,None],hexc('#efe6da')*.95,sk['c'])
sk['c']=np.where(((eyed(v)<1.45)&(v[:,2]<-3))[:,None],DB*.8,sk['c'])
for q_ in [sc,*sm]:
    if 'u' not in q_ and len(np.unique(q_['src'].round(5),axis=0))*4<len(q_['v']): lay(q_,10.,.7)
parts=split(sk,'skin','Skin')+split(joinw(ct,sc),'coat','Feather')+split(joinw(dn,*fz),'down','Feather')+split(fc,'face','Feather')+split(joinw(*fl,*tl),'quills','Feather')+split(joinw(*sm),'coverts','Feather')+split(joinw(*bill,*lid,*lg),'horn','Horn')+split(joinw(*eyes),'eyes','Eyes')
save(OUT,parts,J,PAR,S);json.dump({k:[PAR[k] or '',*[round(float(x)*S,5) for x in J[k]]] for k in J},open('build/owl_skel.json','w'))
