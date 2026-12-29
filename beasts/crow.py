"""The carrion crow that lives on the lamp post. python3 beasts/crow.py → assets/people/crow.glb. 47 cm long, 95 across. Not black: blue, violet and brown on black, new feathers beside bleached old ones, one missing.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from bird import *
S=.0326*1.12;R=np.random.RandomState(5);OUT='assets/people/crow.glb'
J={'Root':(0,0,0),'Body':(0,16.0,1.0),'Neck':(0,20.6,-6.4),'Neck2':(0,22.9,-8.4),'Head':(0,25.2,-10.2),'Jaw':(0,24.6,-12.2),'EyeR':(1.62,25.75,-12.3),'EyeL':(-1.62,25.75,-12.3),'LidR':(1.62,25.75,-12.3),'LidL':(-1.62,25.75,-12.3),'Tail':(0,13.0,9.4),'TailR':(.7,13.0,9.6),'TailL':(-.7,13.0,9.6)}
PAR={'Root':None,'Body':'Root','Neck':'Body','Neck2':'Neck','Head':'Neck2','Jaw':'Head','EyeR':'Head','EyeL':'Head','LidR':'Head','LidL':'Head','Tail':'Body','TailR':'Tail','TailL':'Tail'}
for s,q in((1,'R'),(-1,'L')):
    J.update({'Thigh'+q:(2.6*s,14.2,1.6),'Shin'+q:(3.1*s,11.4,-2.0),'Shank'+q:(2.7*s,6.6,2.4),'Foot'+q:(2.7*s,.6,.2),'Toes'+q:(2.7*s,.5,-.2),'Hallux'+q:(2.7*s,.5,.4)});PAR.update({'Thigh'+q:'Body','Shin'+q:'Thigh'+q,'Shank'+q:'Shin'+q,'Foot'+q:'Shank'+q,'Toes'+q:'Foot'+q,'Hallux'+q:'Foot'+q})
J={k:A(*v) for k,v in J.items()};wingbones(J,PAR,(3.4,19.2,-5.6),7.5,9.5,6.0);BN=list(J)
B=Body();ax=unit(A(0,-.42,1))
B.egg((0,17.0,-2.6),(4.5,5.0,7.2),flow=(0,-.45,1),rot=(.40,0,0)).egg((0,15.0,3.6),(3.9,3.9,6.6),2.,flow=(0,-.42,1),rot=(.40,0,0)).cone((0,14.2,7),(0,12.7,11.2),2.7,1.4,1.5,flow=(0,-.4,1))
B.cone((0,19.4,-5.8),(0,23.4,-9.0),3.4,2.5,2.2,flow=(0,-1,.55)).egg((0,25.35,-10.5),(2.35,2.2,2.9),1.4,flow=(0,-.15,1)).cone((0,25.4,-11.6),(0,25.1,-13.5),1.7,1.15,.8,flow=(0,.12,1))
B.both(lambda s:B.cone((2.5*s,14.6,1.8),(3.05*s,11.2,-1.6),2.5,1.7,1.4,flow=(0,-1,.25)).cone((3.05*s,11.4,-1.5),(2.75*s,7.4,1.9),1.7,.62,1.,flow=(0,-1,.45)))
v,n,f=mesh(B,(-7,5.5,-15.5),(7,29.5,14),.32,7000);vf,nf,ff=mesh(B,(-7,5.5,-15.5),(7,29.5,14),.32)
sd=lambda s:(lambda p:ss(-.2,1.4,p[:,0]*s))
SG={'Body':((0,16.8,-3),(0,14.2,7),3.6),'Neck':((0,20.2,-6.2),(0,22.4,-8),2.6),'Neck2':((0,22.8,-8.4),(0,24.2,-9.4),2.2),'Head':((0,25.4,-10),(0,25,-13),1.9),'Tail':((0,13,9.6),(0,12.4,12),1.3)}
for s,q in((1,'R'),(-1,'L')): SG.update({'Thigh'+q:((2.7*s,14,1.4),(3*s,12,-.8),1.6,sd(s)),'Shin'+q:((3.0*s,11,-1.4),(2.75*s,7.4,1.9),.9,sd(s))})
W=lambda p:weights(p,BN,SG,3.,.3)
# ── colours: blue-black with a violet bloom on back and wing, brownish where last year's feathers have bleached
BLK,BLU,VIO,BRN=hexc('#161617'),hexc('#1d2027'),hexc('#201e25'),hexc('#2b2521')
def sheen(p,seed=0): k=fbm(p*.22,seed)[:,None];o=(R.rand(len(p),1)<.07)*R.rand(len(p),1);c=BLK+(BLU-BLK)*np.clip(.5+.8*k,0,1)+(VIO-BLK)*np.clip(-.1-.9*k,0,1)*.8;return c*(1-o)+BRN*o
def fcol(c,edge=.62,shaft=.55): # dark shaft, soft worn edge
    return lambda t,e:c*(1.22-.55*(t<.05)-.10*t)*(1 if e else shaft+.35)*(1-(1-edge)*(t>.95))*(1+.32*e*(t>.3))
ln=lambda p:np.where(p[:,1]>23.6,.85+.35*ss(-12.5,-9,p[:,2]),np.where(p[:,2]<-4.5,1.7+.5*ss(24,18,p[:,1]),2.6))*np.where((p[:,1]<13)&(np.abs(p[:,0])>1.6)&(p[:,2]<5),.72,1)
eye=lambda c:((np.abs(c[:,0])>1.0)&((c[:,1]-25.75)**2+(c[:,2]+12.3)**2<.62**2))
P,N=scatter(vf,nf,ff,26000,lambda c:np.where(eye(c)|((c[:,2]<-14.3)&(c[:,1]>23)),0,1)*np.where(c[:,1]>23,2.6,1),R);P,N=spaced(P,N,lambda p:ln(p)*.30,R);o=np.argsort(-P[:,2]+.3*P[:,1]*0);P,N=P[o],N[o];F=B.flow(P)+.12*np.stack([noise(P*.4,k) for k in(1,2,3)],1)
L=ln(P)*(1+R.normal(0,.08,len(P)));shag=((P[:,1]<14.2)&(np.abs(P[:,0])>1.5)&(P[:,2]<6))|((P[:,1]<14.5)&(P[:,2]>1)&(P[:,2]<8));coatf=plume(P,N,F,L,L*np.where(shag,.40,.62),fcol(sheen(P)),R,lift=np.where(shag,.22,.10),rows=(0,.5,.88,1),wide=(.4,1.,.68,0));coatf['W']=W(coatf['src'])
# hackles: the pointed feathers of the throat, and loose barbs on belly and thighs
P,N=scatter(vf,nf,ff,5200,lambda c:np.where(((c[:,1]<24)&(c[:,1]>18)&(c[:,2]<-7.2))|((c[:,1]<14.6)&(c[:,2]<9)),1,.10)*np.where(eye(c)|(c[:,2]<-14.3),0,1),R);F=B.flow(P)+.25*np.stack([noise(P*.5,k) for k in(4,5,6)],1);L=ln(P)*R.uniform(.7,1.25,len(P));c=sheen(P,4);hk=coat(P,N,F,L,np.full(len(P),.16),c*.7,c*1.55,R,lift=.24,clump=.5,per=5,seg=2);hk['W']=W(hk['src'])
# ── wings and tail
def pc(i,t,e): t=np.asarray(t);c=(BLK*1.1+(BLU-BLK)*(.5 if e<0 else .15))*np.ones((len(t),3));old=.55 if i in(3,8) else .12;c=c*(1-old*ss(.5,1,t)[:,None])+BRN*(old*ss(.5,1,t))[:,None];return c*(1.7 if e==0 else 1+.10*np.sin(t*90+i))[...,None] if e else c*1.9
def cov(k,m,side): c=sheen(R.normal(0,6,(m,3)),7)*(1.05 if side>0 else .8);return fcol(c,.55)
fl,sm=wing(J,BN,dict(prim=[17.5,18.5,19.8,21.2,22.6,23.8,24.2,23.4,20.8,16.5],sec=15.5,w=(3.3,3.7),pc=pc,sc=pc,cov=cov,notch=.45,skin=BLK*.8,rows=[(8.2,2.7,1.2,13),(5.2,2.1,.5,16),(3.2,1.6,-.1,20)]),R)
fl=[q for k,q in enumerate(fl) if k!=6] # one primary short: it lost it on a chimney
# scapulars: long soft feathers on the back that hang over the shoulder of the shut wing
P,N=scatter(vf,nf,ff,900,lambda c:np.where((np.abs(c[:,0])>1.8)&(c[:,1]>18.2)&(c[:,2]>-7.5)&(c[:,2]<3),1,0),R);P,N=spaced(P,N,lambda p:np.full(len(p),.75),R);o=np.argsort(-P[:,2]);P,N=P[o],N[o];sc=plume(P,N,np.c_[np.sign(P[:,0])*.42,np.full(len(P),-.30),np.ones(len(P))],R.uniform(3.6,5.0,len(P)),2.0,fcol(sheen(P,9)),R,lift=.20,rows=(0,.4,.85,1),wide=(.4,1,.75,0));sc['W']=W(sc['src'])
tl=tail((0,13.0,9.6),BN,lambda x:'TailR' if x>.2 else 'TailL' if x<-.2 else 'Tail',12,18.0,3.3,pc,spread=.34,down=-.40)
# ── the bill: two lofted horns, a ridge above, nostrils hidden in bristles
def horn(u,v,up): # deep and straight, the ridge bending down only in the last third
    a=u*2*np.pi;t=v;h=(1.22*(1-.30*t)*np.sqrt(np.maximum(0,1-t**4.5)) if up else .62*(1-.25*t)*np.sqrt(np.maximum(0,1-t**4)))+.02;w=.92*(1-.62*t)*np.sqrt(np.maximum(0,1-t**5))+.02;x=np.sign(np.cos(a))*np.abs(np.cos(a))**.9*w;y=np.sin(a);y=np.where(y>0,y*h,y*.10) if up else np.where(y>0,y*.06,y*h);x=x*(1-.45*np.maximum(0,np.sin(a))**2) if up else x*(1-.3*np.maximum(0,-np.sin(a))**2)
    lip=24.82-.10*t-.62*t**3.2;return np.c_[x,lip+(.03 if up else -.03)+y,(-12.7-5.6*t) if up else (-12.5-5.35*t)]
bc=lambda u,v,p:(flat('#111113',len(u))*(1+.25*noise(p*A(3,3,.8),2))[:,None])*(1+.9*np.exp(-((v-.97)/.05)**2))[:,None]*(1+.25*(np.abs(np.sin(u*np.pi*2)-1)<.05))[:,None]
bill=[only(BN,'Head',sheet(lambda u,v:horn(u,v,True),20,22,bc,flip=True)),only(BN,'Jaw',sheet(lambda u,v:horn(u,v,False),18,18,bc,flip=True))]
bill.append(only(BN,'Jaw',sheet(lambda u,v:np.c_[(u-.5)*1.1*(1-v**2),24.74-.2*v**2+0*u,-13.2-3.6*v],4,8,lambda u,v,p:flat('#7a4a48',len(u))*(.45+.4*v)[:,None],flip=True)))
m=420;a=R.uniform(-1.1,4.2,m);P=np.c_[np.cos(a)*1.12,25.15+np.sin(a)*1.2,-13.2-R.rand(m)*.5];br=coat(P,unit(np.c_[np.cos(a),np.sin(a),-.4+0*a]),np.c_[-np.cos(a)*.25,-.05+0*a,-1+0*a],R.uniform(1.3,2.4,m),np.full(m,.13),BLK*.8*np.ones((m,3)),BLU*1.1*np.ones((m,3)),R,lift=.12,clump=.3,seg=2,bend=1);br=only(BN,'Head',br)
# ── eyes: small, dark brown, wet; a grey lid that comes up from below
eyes=[];lid=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q];M=euler(0,-s*1.22,0);r=.52
    def ball(u,v,o=o,M=M): a=v*1.9;t=u*2*np.pi;return np.c_[np.sin(a)*np.cos(t)*r,np.sin(a)*np.sin(t)*r,-np.cos(a)*r*(1+.06*np.exp(-(a/.7)**4))]@M.T+o
    eyes.append(only(BN,'Eye'+q,sheet(ball,24,14,lambda u,v,p:mix(flat('#050404',len(u)),mix(flat('#1d110a',len(u)),flat('#0b0807',len(u)),ss(.40,.46,v)),ss(.24,.27,v)))))
    ring=tube([o+(M@A(np.cos(a)*.53,np.sin(a)*.49,-.18)) for a in np.linspace(0,2*np.pi,15)],lambda t:.085+0*t,lambda u,v,p:flat('#242427',len(u)),6,28);bill.append(only(BN,'Head',ring))
    def cap(u,v,o=o,M=M): a=(u-.5)*2.9;b=-1.45+.62*v;return np.c_[np.sin(a)*np.cos(b),np.sin(b),-np.cos(a)*np.cos(b)]*.575@M.T+o
    lid.append(only(BN,'Lid'+q,sheet(cap,14,6,lambda u,v,p:flat('#26262a',len(u))*(.8+.3*v)[:,None],flip=True)))
lc=lambda p:flat('#232326',len(p))*(1+.35*noise(p*2.5,3))[:,None]*(1-.0)+hexc('#4a3f33')*(.5*ss(1.6,.1,p[:,1]))[:,None]
lg=leg(J,BN,'R',lc,(1.25,'#19191b'),r=(.50,.40),rt=.36)+leg(J,BN,'L',lc,(1.25,'#19191b'),r=(.50,.40),rt=.36)
sk=dict(v=v,n=n,c=BLK*.75*np.ones((len(v),3)),i=f,src=v,W=W(v))
parts=split(joinw(sk,*bill[:0]),'skin','Skin')+split(joinw(coatf,sc),'coat','Feather')+split(joinw(hk,br),'barbs','Feather')+split(joinw(*fl,*tl),'quills','Feather')+split(joinw(*sm),'coverts','Feather')+split(joinw(*bill,*lid,*lg),'horn','Horn')+split(joinw(*eyes),'eyes','Eyes')
save(OUT,parts,J,PAR,S);json.dump({k:[PAR[k] or '',*[round(float(x)*S,5) for x in J[k]]] for k in J},open('build/crow_skel.json','w'))
