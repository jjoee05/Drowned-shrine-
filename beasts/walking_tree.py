"""The walking tree: an old stag-headed oak on seven roots. Furrowed bark in plates, knots for eyes, bracket fungus, moss, its last leaves. python3 beasts/walking_tree.py → assets/people/walking_tree.glb. 33 studs.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
k=Kit('walking_tree',71);J,R,BN=k.J,k.R,k.BN;B=Body();UP=(0,1,0)
TC=[(0,.9,0),J['Base'],A(.3,6.2,.05),J['Trunk2'],A(.35,14,.1),J['Trunk3'],A(-.25,21,0),A(-.1,24.5,-.15),A(.15,28,-.2),A(.3,31,-.1)];TR=[2.35,2.0,1.72,1.55,1.32,1.05,.80,.55,.30,.10]
for i in range(9): B.cone(TC[i],TC[i+1],TR[i],TR[i+1],.25,flow=UP)
for a in np.linspace(0,6.28,7)[:6]: # flutes: the trunk is not round
    a+=R.normal(0,.2);o=lambda t,r:A(*TC[t])+A(np.cos(a+t*.12)*r,0,np.sin(a+t*.12)*r);[B.cone(o(t,TR[t]*.72),o(t+1,TR[t+1]*.72),TR[t]*.42,TR[t+1]*.40,.35,flow=UP) for t in range(0,5)]
rts=[]
for i in range(1,8): # seven great roots, each with its side roots
    a,b,c=(J[f'Root{q}{i}'] for q in'ABC');d=unit((c-b)*A(1,0,1));e=c+d*1.5+A(0,-.28,0);B.cone(a*A(.55,1,.55)+A(0,.9,0),a,1.0,.88,.6,flow=tuple(-d+A(0,1,0))).cone(a,b,.88,.66,.35,flow=tuple(a-b)).cone(b,c,.62,.40,.25,flow=tuple(b-c)).cone(c,e,.40,.14,.15,flow=tuple(c-e));rts.append((i,b,c,d))
    for s in(1,-1): x=np.cross(d,A(0,1,0))*s;p=b*.45+c*.55;B.cone(p,p+d*.8+x*.7+A(0,-.35,0),.28,.20,.15,flow=tuple(-d)).cone(p+d*.8+x*.7+A(0,-.35,0),p+d*1.5+x*1.4-A(0,p[1]*.65,0),.20,.07,.1,flow=tuple(-d))
arms=[]
for q in('R','L'):
    a,b,c=J['Arm'+q],J['Fore'+q],J['Hand'+q];r0=a*A(.2,1,1);m1=(a+b)/2+A(0,-.45,.2);m2=(b+c)/2+A(.35*np.sign(b[0]),-.1,-.25);B.cone(r0,a,1.0,.80,.6,flow=tuple(a-b)).cone(a,m1,.78,.62,.25,flow=tuple(a-b)).cone(m1,b,.62,.52,.2,flow=tuple(a-b)).cone(b,m2,.50,.40,.2,flow=tuple(b-c)).cone(m2,c,.40,.33,.15,flow=tuple(b-c)).egg(m1,(.72,.62,.66),.2)
fr=lambda y:np.interp(y,[c_[1] for c_ in TC],TR)
def face(y,x,out=0): c=np.array([np.interp(y,[c_[1] for c_ in TC],[c_[i] for c_ in TC]) for i in range(3)]);r=fr(y)*1.10;return A(x,y,c[2]-np.sqrt(max(.05,r*r-(x-c[0])**2))-out)
EY={q:J['Eye'+q] for q in('R','L')};mc=J['Maw']
for q,o in EY.items(): B.egg(o+A(0,0,.05),(.66,.60,.42),.18,flow=UP);B.egg(o+A(0,.02,-.42),(.52,.40,.80),.10,cut=True)
B.cone(mc+A(-.85,.42,-.05),mc+A(.1,.0,-.12),.16,.34,.10,cut=True).cone(mc+A(.1,.0,-.12),mc+A(.80,-.42,-.02),.34,.14,.10,cut=True)
hh=J['Heart'];B.egg(hh+A(0,.4,-.3),(.32,1.5,.5),.2,cut=True).egg(A(-1.4,16.4,.8),(.5,.8,.5),.2,cut=True)
nose=(EY['R']+EY['L'])/2+A(0,-1.05,-.05);B.cone(nose+A(0,.6,.1),nose+A(.05,-.25,-.35),.24,.30,.2,flow=UP)
print('wood');v,n,f=mesh(B,(-8.6,.0,-8.2),(8.6,31.4,8.4),.185,76000)
sd=lambda s:(lambda p:ss(.6,1.6,p[:,0]*s)*(p[:,1]>9));g={'Base':((0,1.2,0),(0,3.4,0),1.6),'Trunk1':((0,4.2,0),(.4,8.8,0),1.5),'Trunk2':((.4,10.6,0),(0,17.4,0),1.1),'Trunk3':((-.1,19.2,0),(.2,30,0),.5)}
for q,s in(('R',1),('L',-1)): g.update({'Arm'+q:(J['Arm'+q]+A(.4*s,.2,0),J['Fore'+q]*.92+J['Arm'+q]*.08,.55,sd(s)),'Fore'+q:(J['Fore'+q],J['Hand'+q]*.95+J['Fore'+q]*.05,.4,sd(s)),'Hand'+q:(J['Hand'+q],J['Hand'+q]+A(0,.3,0),.3,sd(s))})
for i,b,c,d in rts:
    a=J[f'RootA{i}'];lo=lambda p,d=d:ss(.2,1.2,p@d)*ss(3.6,2.9,p[:,1]);g.update({f'RootA{i}':(a,b*.9+a*.1,.75,lo),f'RootB{i}':(b,c*.9+b*.1,.5,lo),f'RootC{i}':(c,c+d*1.4-A(0,.2,0),.35,lo)})
W=lambda p:weights(p,BN,g,3.,.03)
def grain(p): return B.flow(p)
def bark(p,F): # oak: long plates between deep furrows, cracked across
    d=unit(F);x=unit(np.cross(d,A(.21,.13,.97)));y=np.cross(d,x);w=.35*fbm(p*.5,4);u=(p*d).sum(1);q=np.c_[u*.42,(p*x).sum(1)*2.6+w,(p*y).sum(1)*2.6+w];a=np.clip(ridge(q,2),0,1)**1.6;b=np.clip(ridge(np.c_[u*2.2,q[:,1]*.8,q[:,2]*.8],6),0,1)**3;c=np.clip(ridge(q*A(2.5,2.6,2.6),9),0,1)**2;return a,b,c
C0,C1,C2,DK,ALG,LIC=map(hexc,('#6b6152','#8d8371','#4d4438','#1b1612','#5d6a3c','#a3a88c'))
def paint(p,n_,a,b,c):
    t=fbm(p*.45,5);t2=fbm(p*2.2,7);k_=mix(np.repeat(C0[None],len(p),0),np.repeat(C1[None],len(p),0),np.clip(.45+.8*t+.5*t2,0,1));k_=mix(k_,np.repeat(C2[None],len(p),0),ss(.05,.4,-t)*.7);k_=mix(k_,np.repeat(DK[None],len(p),0),np.clip(1.15*a+.55*b+.35*c,0,.96));al=np.clip(ss(-.1,.5,n_[:,2]*.6+.8*fbm(p*.5,11)+.4*n_[:,1])*ss(17,3,p[:,1])*.7,0,.75);k_=mix(k_,np.repeat(ALG[None],len(p),0)*(1-.55*a)[:,None],al);li=ss(.34,.42,noise(p*1.1,13)+.3*noise(p*4,2))*(p[:,1]>4)*(1-a);k_=mix(k_,np.repeat(LIC[None],len(p),0),li*.65);dead=ss(21,27,p[:,1])*.7;k_=mix(k_,np.repeat(hexc('#a59d8c')[None],len(p),0)*(1-.5*a)[:,None],dead);md=ss(1.6,.2,p[:,1]+.5*t2)*.6;return mix(k_,np.repeat(hexc('#352a1e')[None],len(p),0),md)
F=grain(v);a,b,c=bark(v,F);nk=np.minimum(np.linalg.norm(v-EY['R'],axis=1),np.linalg.norm(v-EY['L'],axis=1));sc=np.clip(np.interp(v[:,1],[0,3,10,18,26,31],[.5,1,1,.75,.35,.1])*np.where(np.abs(v[:,0])>2.4,.6,1),0,1)*ss(.45,.9,nk);d=sc*(-.46*a-.18*b-.12*c+.12*fbm(v*.8,1))-np.clip(np.sin((nk-.35)*17),-1,1)*.045*ss(1.5,.6,nk);p,m=push(v,n,f,d);col=paint(v,m,a,b,c)
hole=np.maximum.reduce([ss(.44,.30,nk)*(np.abs(v[:,2]-EY['R'][2])<.7)*(n[:,2]>-.2),ss(.30,.12,np.linalg.norm((v-mc-A(0,.02,0))*A(.28,1.1,.5)+A(0,(v[:,0]-mc[0]).mean()*0,0),axis=1))*.9,ss(.5,.2,np.linalg.norm((v-hh-A(0,.4,-.05))*A(1.4,.30,1),axis=1))*.7]);col=col*(1-.88*hole)[:,None]
k.add('bark','Bark',box(dict(v=p,n=m,c=col,i=f,src=v,W=W(v)),3.2))
# ── plates of bark lifting, moss, brackets, ivy, twigs, the last leaves
P,N=scatter(p,m,f,9000,lambda c:np.where((c[:,1]>1)&(c[:,1]<24),1,.1),R);P,N=spaced(P,N,lambda q:np.full(len(q),.36),R);a_,_,_=bark(P,grain(P));q=(a_<.35)&(np.minimum(np.linalg.norm(P-EY['R'],axis=1),np.linalg.norm(P-EY['L'],axis=1))>1.0)&(np.linalg.norm((P-mc)*A(.6,1,1),axis=1)>.8)&(np.linalg.norm((P-hh)*A(1,.4,1),axis=1)>.8);P,N=P[q],N[q];mm=len(P);cc=paint(P,N,0*P[:,0],0*P[:,0],0*P[:,0])*(1+R.normal(0,.08,(mm,1)));rf=np.interp(P[:,1],[0,8,18,24],[.8,1,.7,.4]);fl=plume(P-N*.03,N,grain(P)*R.choice([1,-1],mm)[:,None],R.uniform(.45,1.15,mm)*rf,R.uniform(.16,.34,mm)*rf,lambda t,e:cc*(.55+.5*min(1,t*1.6))*(1 if e else .9),R,lift=R.uniform(.02,.22,mm),rows=(0,.3,.72,1),wide=(.75,1,.85,.45),camber=.14,soft=.4,jit=.08,droop=0);fl['W']=np.repeat(W(P),12,0)
P,N=scatter(p,m,f,70000,lambda c:np.where(c[:,1]<14,1,.25),R);q=(fbm(P*.7,8)+.45*N[:,1]+.28*N[:,2]+.10*ss(6,1,P[:,1]))>.30;P,N=P[q][:17000],N[q][:17000];c_=mix(flat('#39441d',len(P)),flat('#838a45',len(P)),np.clip(.4+.8*noise(P*1.8,4)+R.normal(0,.2,len(P)),0,1));ms=coat(P,N,A(0,-.6,0)+R.normal(0,.7,(len(P),3)),R.uniform(.09,.26,len(P)),np.full(len(P),.075),c_*.4,c_,R,lift=.9,clump=.5,per=12,seg=1);ms['W']=np.repeat(W(P),3,0)
hg=[]
for q,s in(('R',1),('L',-1)): m_=150;t=R.uniform(0,1,m_);P=J['Arm'+q]+(J['Fore'+q]-J['Arm'+q])*t[:,None]+np.c_[R.normal(0,.25,m_),-.55-.0*t,R.normal(0,.3,m_)];cc_=mix(flat('#5a5f3a',m_),flat('#9a9a72',m_),R.rand(m_));hg.append(k.on('Moss'+q,fall(P,np.c_[R.normal(0,.3,m_),-np.ones(m_),R.normal(0,.3,m_)],R.uniform(.8,3.6,m_),R.uniform(.05,.13,m_),cc_*.6,cc_,R,seg=6,rise=.1,wave=.06)))
lay(fl,3.2) if 'u' not in fl else 0;k.add('plates','Feather',fl);k.add('moss','Feather',ms,*hg)
wd=[];lv=[]
def grow(b,p0,d_,L,r,dep,leaves=0,**q):
    o=[];t=[];twig(p0,d_,L,r,R,dep,o,t,**q);wd.extend(k.on(b,x) for x in limbs_(o,'#4d4438','#8d8371',R))
    if leaves and t: P=np.repeat(np.array([x[0] for x in t]),leaves,0);D=np.repeat(np.array([x[1] for x in t]),leaves,0)+R.normal(0,.9,(len(P),3));m=R.rand(len(P))<.6;P,D=P[m],D[m];lv.append(k.on(b,leaf(P,D,R.uniform(.35,.65,len(P)),R.uniform(.18,.32,len(P)),hexc('#5f4020'),hexc('#a5743a'),R)))
for i,(d_,L,r) in enumerate((((-1,.9,.3),4.2,.30),((.9,1.,-.4),3.6,.22),((-.5,1,-.6),2.8,.15),((1,.7,.6),4.6,.34),((.4,1,.4),2.2,.10))): b=f'Bough{i+1}';grow(b,J[b],d_,L,r,3,2 if i in(1,3) else 1,up=.3,spread=.75,nmin=2,nmax=3)
for q,s in(('R',1),('L',-1)): # the hands: long jointed twigs
    c_=J['Hand'+q];u=unit(J['Hand'+q]-J['Fore'+q])
    for j in range(5): d_=unit(u+A(s*(.55*(j-1.6)*.5),.1,(j-2)*.32-.15));L=R.uniform(1.6,2.5);pts=[c_-u*.2,c_+d_*L*.4,c_+d_*L*.72+A(s*.12,-.05,-.15),c_+d_*L+A(s*.1,-.35,-.35)];wd.append(k.on('Hand'+q,tube(pts,lambda t:.17*(1-.82*t)*(1+.28*np.exp(-((t-.4)/.05)**2)+.22*np.exp(-((t-.72)/.04)**2)),lambda u_,vv,p:mix(flat('#4d4438',len(u_)),flat('#8d8371',len(u_)),np.clip(.5+noise(np.c_[u_*5,p[:,1]*2,p[:,0]*2],j),0,1)),8,22)));grow('Hand'+q,pts[1],d_+R.normal(0,.6,3),.8,.04,1,1)
    grow('Fore'+q,(J['Fore'+q]+c_)/2,(s*.8,.6,.7),1.8,.10,2,1);grow('Arm'+q,(J['Arm'+q]+J['Fore'+q])/2,(s*.2,1,.6),2.4,.12,2,1)
for y,x,z,b in((12.8,1.2,.6,'Trunk2'),(7.2,-1.5,.6,'Trunk1'),(16.5,-.6,-1.0,'Trunk2')): grow(b,(x*.55+.15,y,z*.55),(x,.7,z),1.7,.08,2,1)
k.add('twigs','Bark',*wd);k.add('leaves','Feather',*lv)
br=[]
for y,a0,r,b in((4.6,.5,.95,'Trunk1'),(5.4,.62,.7,'Trunk1'),(6.0,.35,.5,'Trunk1'),(12.2,2.4,.75,'Trunk2'),(12.8,2.6,.5,'Trunk2')): # bracket fungus: shelves with growth bands
    c_=np.array([np.interp(y,[t[1] for t in TC],[t[i] for t in TC]) for i in range(3)]);dr=A(np.cos(a0),0,np.sin(a0));x_=A(-dr[2],0,dr[0]);p0=c_+dr*fr(y)*1.02
    def fs(u,vv,r=r): h=vv*2*np.pi;rr=r*(1+.07*np.sin(u*17));o=(np.cos((u-.5)*np.pi)*rr)*(.5+.5*np.cos(h))*1.;return p0+x_*(np.sin((u-.5)*np.pi)*rr*(.35+.65*(.5+.5*np.cos(h))))[:,None]+dr*o[:,None]+A(0,1,0)*(np.sin(h)*r*.17+.10*r*(vv<.5)*(1-(.5+.5*np.cos(h))))[:,None]
    br.append(k.on(b,outward(sheet(fs,18,20,lambda u,vv,p:np.where((vv<.5)[:,None],mix(flat('#5a3a22',len(u)),flat('#c7ac7c',len(u)),np.abs(np.sin(vv*22))*(vv<.2)+.25),flat('#cbbb98',len(u)))*(1+.2*noise(p*3,2))[:,None]),p0+dr*r*.4)))
k.add('fungus','Skin',*br)
# ── eyes deep in their knots, lids of bark (Anim/walking_tree slides them), the dark in the mouth
ey=[];ld=[]
for q,s in(('R',1),('L',-1)):
    o=EY[q]+A(0,0,.10);d_=unit(A(.35*(EY[q][0]-.35),0,-1));ey.append(k.on('Eye'+q,eye(o,d_,.27,('#e0a030','#6e3f10'),slit=(.16,.55))))
    for nm,sg in(('Lidup',1),('Lidlow',-1)):
        def fl_(u,vv,sg=sg,o=o): a=(u-.5)*2.7;b=vv*1.45;return o+np.c_[.37*np.sin(a)*np.cos(b*.5),sg*(.35*np.sin(b)*(.4+.6*np.cos(a*.8))-.01),-.10-.34*np.cos(b)*np.cos(a*.75)-.03*np.sin(b*14)]
        t=sheet(fl_,16,14,lambda u,vv,p:mix(flat('#2a221a',len(u)),flat('#7a6f5e',len(u)),np.clip(vv*1.6,0,1))*(.75+.35*np.abs(np.sin(vv*19)))[:,None]);ld.append(k.on(nm+q,outward(t,o)))
def mw(u,vv): x=(u-.5)*1.7;return mc+np.c_[x,-.48*x+.10*np.sin(x*5)+(vv-.5)*.95*np.sqrt(np.maximum(.02,1-(x/.86)**2)),.22-.04*np.cos((vv-.5)*3)]
t=sheet(mw,18,6,lambda u,vv,p:flat('#0c0806',len(u)));t=t if t['n'][:,2].mean()<0 else dict(t,i=t['i'][:,::-1],n=-t['n']);ld.append(k.on('Maw',t))
tt=[]
for i in range(13): x=(i-6)*.125;pz=mc+A(x,-.48*x+.10*np.sin(x*5)+(.30 if i%2 else -.30)*np.sqrt(max(.05,1-(x/.9)**2)),-.10);l=R.uniform(.22,.50)*(1 if i%2 else -1);tt.append(k.on('Trunk1',tube([pz+A(0,.10*np.sign(l),.05),pz-A(0,l*.6,0),pz-A(R.normal(0,.03),l,-.02)],lambda t:.075*(1-.9*t),lambda u,vv,p:flat('#8a7a5e',len(u)),5,5)))
k.add('eyes','Eyes',*ey);k.add('lids','Bark',*ld,*tt)
# ── the light in its grain: one long split from the root to the crown, seen only when it is awake
sm=[]
def seam(pts,w,b): P=curve(pts,46);P=P+R.normal(0,.035,P.shape);sm.append((P,w,b))
def on(y,ang): c_=np.array([np.interp(y,[t[1] for t in TC],[t[i] for t in TC]) for i in range(3)]);r=fr(y)*1.6;q=c_+A(np.sin(ang)*r,0,-np.cos(ang)*r);h=v[(np.abs(v[:,1]-y)<.35)&(np.hypot(v[:,0]-c_[0],v[:,2]-c_[2])<fr(y)*1.9)];return h[np.argmin(np.linalg.norm(h-q,axis=1))]*A(1,1,1)
for y0,y1,a0,a1,w,b in((1.2,3.2,-.35,-.25,.05,'Base'),(3.0,6.8,-.25,-.12,.075,'Trunk1'),(6.0,9.6,-.75,-.9,.05,'Trunk1'),(9.8,18.2,-.7,-.2,.05,'Trunk2'),(4.4,6.6,-.1,.55,.035,'Trunk1'),(18.3,25,-.2,.3,.035,'Trunk3')):
    ys=np.linspace(y0,y1,14);pts=np.array([on(y,a0+(a1-a0)*i/13+.10*np.sin(i*.9)) for i,y in enumerate(ys)]);P=curve(np.array([pts[max(0,i-1):i+2].mean(0) for i in range(14)])-A(0,0,.05),40);sm.append(k.on(b,tube(P,lambda t,w=w:w*np.sin(np.pi*np.clip(t,.03,.97))**.6*(.7+.3*np.sin(t*41)),lambda u,vv,p:np.ones((len(u),3)),5,60)))
def ht(u,vv): d_=np.c_[np.cos(u*6.283)*np.sin(vv*np.pi),np.cos(vv*np.pi),np.sin(u*6.283)*np.sin(vv*np.pi)];return hh+A(0,.4,.25)+d_*A(.16,.95,.14)*(1+.4*noise(d_*2.2,3))[:,None]
sm.append(k.on('Heart',outward(sheet(ht,14,16,lambda u,vv,p:np.ones((len(u),3))),hh+A(0,.4,.25))));k.add('seam-on_glow','Glow',*sm);k.save()
