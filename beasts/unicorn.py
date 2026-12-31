"""The unicorn: a white wild thing with a red deer's build, a horse's crest, a goat's beard and cloven feet, summer coat, short and white, a long mane (31 Dec, nights: she had come out a shaggy llama). python3 beasts/unicorn.py → assets/people/unicorn.glb  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
k=Kit('unicorn',31);J,R,BN=k.J,k.R,k.BN;sx=lambda p,s:A(p[0]*s,p[1],p[2]);a=lambda n,s=1:sx(J[n+'R'],s)
B=Body()
B.egg((0,5.02,-1.25),(.70,.98,1.15),flow=(0,-.12,1)).egg((0,5.08,.35),(.72,.80,1.45),.5,flow=(0,-.12,1)).egg((0,5.22,1.75),(.66,.74,.95),.45,flow=(0,-.25,1)).cone((0,5.72,-1.35),(0,5.72,1.7),.22,.26,.5,flow=(0,0,1)).egg((0,4.75,-2.05),(.42,.62,.42),.4,flow=(0,-1,.2))
B.cone((0,5.25,-1.65),(0,6.55,-2.36),.66,.42,.45,flow=(0,-1,.45)).cone((0,6.55,-2.36),(0,7.75,-2.74),.42,.31,.2,flow=(0,-1,.3)).cone((0,7.75,-2.74),(0,8.30,-2.98),.30,.29,.15,flow=(0,-1,.2)).cone((0,5.9,-1.45),(0,8.2,-2.62),.20,.15,.3,flow=(0,-1,.3))
def legs(s):
    q=lambda x,y,z:sx((x,y,z),s)
    B.cone(q(.34,5.35,-1.2),q(.46,4.4,-1.52),.36,.36,.35,flow=(0,-1,.2)).cone(q(.46,4.4,-1.5),q(.46,3.2,-1.42),.32,.185,.2,flow=(0,-1,.1)).cone(q(.46,3.2,-1.42),q(.44,2.38,-1.5),.18,.13,.1,flow=(0,-1,0)).egg(q(.44,2.28,-1.54),(.135,.20,.14),.07,flow=(0,-1,0)).cone(q(.44,2.1,-1.48),q(.44,.85,-1.44),.105,.082,.06,flow=(0,-1,0)).cone(q(.44,1.8,-1.36),q(.44,.8,-1.33),.045,.045,.05,flow=(0,-1,0)).egg(q(.44,.66,-1.42),(.115,.14,.14),.07,flow=(0,-1,0)).cone(q(.44,.62,-1.45),q(.44,.38,-1.56),.095,.12,.05,flow=(0,-1,-.3))
    B.egg(q(.40,4.75,1.62),(.36,.95,.72),.35,flow=(0,-1,.2),rot=(-.2,0,0)).cone(q(.46,4.6,1.4),q(.53,3.72,1.08),.50,.27,.3,flow=(0,-1,.1)).cone(q(.53,3.72,1.1),q(.47,2.6,2.12),.26,.12,.15,flow=(0,-1,.6)).cone(q(.47,2.75,2.2),q(.46,2.42,2.42),.06,.10,.1,flow=(0,-1,.4)).egg(q(.46,2.36,2.28),(.115,.17,.17),.07,flow=(0,-1,0)).cone(q(.46,2.25,2.27),q(.45,.8,2.04),.105,.085,.05,flow=(0,-1,0)).egg(q(.45,.66,2.03),(.115,.14,.14),.06,flow=(0,-1,0)).cone(q(.45,.62,2.0),q(.45,.38,1.90),.095,.12,.05,flow=(0,-1,-.3))
B.both(legs);B.cone((0,5.2,2.45),(0,4.95,3.15),.14,.085,.12,flow=(0,-1,.6)).cone((0,4.95,3.15),(0,4.3,3.47),.085,.06,.05,flow=(0,-1,.3))
hd=lambda x,y,z:A(x,8.35+(y*.96 if z<-.5 else y),-3.1+(-.5+(z+.5)*.83 if z<-.5 else z)) # the old head's own measure
H=Body();H.egg((0,8.40,-3.28),(.29,.29,.42),flow=(0,.1,1)).cone((0,8.42,-3.45),(0,7.80,-4.50),.235,.135,.12,flow=(0,.62,.8)).cone((0,8.52,-3.55),(0,8.02,-4.42),.12,.075,.12,flow=(0,.6,.8)).egg((0,7.72,-4.60),(.155,.15,.17),.08,flow=(0,.5,.8)).cone((0,8.35,-3.1),(0,7.9,-2.75),.27,.30,.2,flow=(0,-1,.3))
H.both(lambda s:H.egg((.155*s,8.05,-3.52),(.10,.27,.32),.12,flow=(0,.1,1),rot=(.5,0,0)).cone((.12*s,7.95,-3.75),(.055*s,7.60,-4.42),.085,.055,.08,flow=(0,.5,.8)).cone((.13*s,8.60,-3.62),(.235*s,8.50,-3.42),.05,.06,.07,flow=(0,.4,1)).egg((.085*s,7.76,-4.72),(.06,.05,.06),.03).egg((.095*s,7.765,-4.775),(.032,.045,.05),.02,cut=True).egg((.265*s,8.398,-3.64),(.12,.095,.115),.035,cut=True))
v,n,f=mesh(B,(-1.0,.3,-3.42),(1.0,8.6,3.7),.075,19000);hv,hn_,hf=mesh(H,(-.45,7.35,-4.95),(.45,8.85,-2.4),.026,14000)
sd=lambda s:(lambda p:ss(.02,.30,p[:,0]*s)*ss(5.6,4.6,p[:,1]));bk=lambda p:1+0*p[:,0]
g={'Barrel':((0,5.0,-.2),(0,5.1,.7),.75),'Chest':((0,5.0,-1.9),(0,5.0,-.95),.72),'Hips':((0,5.2,1.4),(0,5.2,2.3),.62),'Neck1':(J['Neck1'],J['Neck2']-A(0,.1,0),.40),'Neck2':(J['Neck2'],J['Neck3']-A(0,.1,0),.28),'Neck3':(J['Neck3'],J['Head'],.25),'Head':((0,8.35,-3.1),(0,8.2,-3.8),.3),'Tail1':((0,5.15,2.6),(0,4.98,3.1),.1),'Tail2':(J['Tail2'],J['Tail3'],.08)}
for s,q in((1,'R'),(-1,'L')):
    j=lambda nm:J[nm+q];m=sd(s);g.update({'FUp'+q:(j('FUp'),j('FLow')+A(0,.15,0),.24,m),'FLow'+q:(j('FLow')-A(0,.1,0),j('FHoof')+A(0,.15,0),.1,m),'FHoof'+q:(j('FHoof')-A(0,.08,0),j('FHoof')-A(0,.6,.15),.1,m),'HThigh'+q:(j('HThigh')-A(0,.2,0),j('HShin')+A(0,.2,.1),.42,m),'HShin'+q:(j('HShin')-A(0,.1,-.1),j('HCan')+A(0,.15,-.1),.17,m),'HCan'+q:(j('HCan')-A(0,.1,0),j('HHoof')+A(0,.15,0),.1,m),'HHoof'+q:(j('HHoof')-A(0,.08,0),j('HHoof')-A(0,.6,.15),.1,m)})
W=lambda p:weights(p,BN,g,3.,.003)
ax=unit(A(0,-.74,-1.05)) # along the face
def jawk(p): # what belongs to the lower jaw: under the line of the lips
    q=p-A(0,7.98,-3.72);t=q@ax;d=q@unit(np.cross(A(1,0,0),ax));d=d if True else d;up=np.cross(ax,A(1,0,0));up=up if up[1]>0 else -up;y=q@unit(up);return ss(-.150,-.185,y-.02*t)*ss(.12,.42,t),y-.02*t+.168,t
def WH(p): j,_,_=jawk(p);w=weights(p,BN,{'Neck3':((0,7.6,-2.70),(0,8.1,-2.85),.27),'Head':((0,8.35,-3.2),(0,7.75,-4.6),.26)},3.,.003);w*=(1-j)[:,None];w[:,BN.index('Jaw')]+=j;return w
WHT,IV,GRY,SKN,MUD=hexc('#f4f3f0'),hexc('#e8e6e4'),hexc('#a9a7b4'),hexc('#b09a98'),hexc('#8d8278')
def col(p,N):
    b=fbm(p*1.3,3)[:,None];y=p[:,1:2];c=mix(np.repeat(WHT[None],len(p),0),np.repeat(IV[None],len(p),0),np.clip(.35+1.1*b[:,0],0,1));lg=ss(2.6,1.2,y+.4*b)*.30;c=c*(1-lg)+GRY*lg;dap=ss(.12,.4,np.sin(p[:,2:3]*7+3*b)*np.sin(y*7+4*b)+.4*b)*.06*(y>4.3);c=c*(1-dap);md=np.clip(ss(1.9,.3,y+.9*fbm(p*2.5,6)[:,None])*.30,0,.4);return c*(1-md)+MUD*md*(1+.3*b)
def ln(p): y=p[:,1];z=p[:,2];L=np.full(len(p),.075);L=np.where(y<2.4,.05,L);L=np.where((z<-1.9)&(y>4.0)&(y<5.7),.12,L);return np.where(y>6.2,.07,L)
P,N=scatter(v,n,f,70000,lambda c:np.where((c[:,1]<.42)|((c[:,1]>8.25)&(c[:,2]<-2.9)),0,1)*np.where(c[:,1]<2.6,2.3,1),R);F=B.flow(P)+.30*np.stack([fbm(P*1.4,q) for q in(1,2,3)],1);L=ln(P)*(1+R.normal(0,.12,len(P)));c=col(P,N)*(1+R.normal(0,.05,(len(P),1)))*np.clip(.72+.28*ss(-.9,.2,N[:,1:2]),0,1);ct=coat(P,N,F,L,.020+.055*L,c*.86,c*1.05,R,lift=.13,clump=.18,per=12,seg=1);ct['W']=W(ct['src'])
eyh=lambda c:np.hypot(np.hypot((c[:,1]-8.398)/.95,(c[:,2]+3.635)/1.15),(np.abs(c[:,0])-.24)/2)<.095
nose=lambda c:np.linalg.norm((c-A(0,7.74,-4.72))*A(1,1,1.3),axis=1)
P,N=scatter(hv,hn_,hf,30000,lambda c:np.where(eyh(c)|(nose(c)<.13),0,1)*np.where(nose(c)<.26,.45,1),R);F=H.flow(P)+.12*np.stack([noise(P*4,q) for q in(1,2,3)],1);L=(.04+.03*ss(-4.3,-3.2,P[:,2]))*(1+R.normal(0,.12,len(P)));L=np.where((P[:,1]<8.1)&(P[:,2]>-3.5),.08,L);c=np.repeat(WHT[None],len(P),0)*(1+.10*fbm(P*4,3))[:,None];gm=ss(.36,.14,nose(P))[:,None]*.75+.35*ss(.16,.09,np.hypot(P[:,1]-8.398,P[:,2]+3.635))[:,None];c=(c*(1-gm)+SKN*.9*gm)*(1+R.normal(0,.05,(len(P),1)));_,ml,mt=jawk(P);lp=np.exp(-(ml/.012)**2)*ss(.35,.6,mt);c=c*(1-.8*lp)[:,None]
fc=coat(P,N,F,L,np.full(len(P),.011),c*.84,c*1.03,R,lift=.12,clump=.15,per=10,seg=1);fc['W']=WH(fc['src'])
def hskin(p): _,ml,mt=jawk(p);m=(np.exp(-(ml/.013)**2)*ss(.30,.55,mt))[:,None];nh=ss(.055,.03,np.minimum(np.linalg.norm(p-A(.098,7.765,-4.76),axis=1),np.linalg.norm(p-A(-.098,7.765,-4.76),axis=1)))[:,None];c=SKN*(1+.25*noise(p*14,2))[:,None]*.85;w=ss(.18,.34,nose(p))[:,None];c=c*(1-w)+WHT*.88*w;return c*(1-.85*np.maximum(m,nh))
k.add('skin','Hair',dict(v=v,n=n,c=col(v,n)*.90,i=f,src=v,W=W(v)));k.add('coat','Hair',ct);k.add('face','Hair',fc);k.add('muzzle','Skin',dict(v=hv,n=hn_,c=hskin(hv),i=hf,src=hv,W=WH(hv)))
# ── mane, forelock, beard, tail, feathers over the hooves: hair by the lock, some of it knotted
hair=[]
def locks(b,P,O,L,w=.045,dark=.0,**q): m=len(P);c=np.repeat(WHT[None],m,0)*(1+R.normal(0,.07,(m,1)))*(1-dark);c=np.where(R.rand(m,1)<.25,IV*.9,c);h=fall(P,O,L,w,c*.80,c*1.03,R,**q);hair.append(k.on(b,h))
for i,(t0,t1,m,l) in enumerate(((.05,.42,620,2.3),(.38,.72,680,2.5),(.68,1.0,600,2.1))):
    t=R.uniform(t0,t1,m);P=A(0,5.95,-1.62)+(A(0,8.42,-2.80)-A(0,5.95,-1.62))*t[:,None]+np.c_[R.normal(0,.05,m),.10+0*t,.10-.18*np.sin(t*3.1)*-1*.4+R.normal(0,.05,m)];s=np.where(R.rand(m)<.5,-1,1);locks(f'Mane{i+1}',P,np.c_[s*R.uniform(.5,1.1,m),R.uniform(.5,1.0,m),R.uniform(.0,.5,m)],R.uniform(.55,1.05,m)*l,w=R.uniform(.025,.07,m),rise=.26,wave=.075,seg=8)
for i,(t0,t1,m) in enumerate(((.02,.42,300),(.38,.72,300),(.68,1.02,280))): # the crest itself: short hair standing up out of the parting, and falling back over it
    t=R.uniform(t0,t1,m);P=A(0,5.95,-1.62)+(A(0,8.42,-2.80)-A(0,5.95,-1.62))*t[:,None]+np.c_[R.normal(0,.045,m),.08+0*t,.12+R.normal(0,.05,m)];locks(f'Mane{i+1}',P,np.c_[R.normal(0,.55,m),R.uniform(.5,1.0,m),R.uniform(.3,1.0,m)],R.uniform(.35,.8,m),w=R.uniform(.03,.06,m),rise=.5,wave=.04,seg=5)
m=190;P=A(0,8.66,-3.20)+R.normal(0,1,(m,3))*A(.07,.02,.06);locks('Lock',P,np.c_[R.normal(0,.35,m),np.full(m,.45),R.uniform(-1.1,-.5,m)],R.uniform(.5,1.15,m),w=R.uniform(.02,.045,m),rise=.4,seg=5)
m=46;P=A(0,7.66,-4.30)+R.normal(0,1,(m,3))*A(.05,.02,.10);locks('Beard',P,np.c_[R.normal(0,.2,m),np.full(m,-1.),R.uniform(-.2,.5,m)],R.uniform(.12,.34,m),w=R.uniform(.012,.026,m),rise=.3,seg=4)
m=640;t=R.rand(m);P=np.where(t[:,None]<.25,A(0,4.95,3.17),A(0,4.95,3.17)*(1-t[:,None])+A(0,4.18,3.52)*t[:,None])+R.normal(0,.035,(m,3));locks('Tail3',P,np.c_[R.normal(0,.5,m),R.uniform(-.6,.2,m),R.uniform(.2,1,m)],R.uniform(1.5,3.3,m),w=R.uniform(.03,.065,m),rise=.18,wave=.05,seg=6)
for s,q in((1,'R'),(-1,'L')):
    for b,x,z in(('FHoof',.44,-1.36),('HHoof',.45,2.10)): m=110;th=R.uniform(-1.9,1.9,m);P=np.c_[x*s+np.sin(th)*.10,R.uniform(.55,.85,m),z+np.cos(th)*.09];locks(b+q,P,np.c_[np.sin(th)*.6,0*th-.3,np.cos(th)],R.uniform(.22,.5,m),w=.026,dark=.10,rise=.35,seg=4)
k.add('hair','Hair',*hair)
bare=[];earh=[]
for s,q in((1,'R'),(-1,'L')):
    e_,h_=ear(J['Ear'+q]+A(0,-.05,0),(s*.62,.78,.12),(s*.45,.0,-1),.54,.135,WHT*.92,hexc('#8d7470')*.8,R,hairs=900,hl=.07);bare+=[k.on('Ear'+q,x) for x in e_];earh+=[k.on('Ear'+q,x) for x in h_]
k.add('ears','Hair',*earh)
# ── cloven hooves: two claws each, worn unevenly, with growth rings
def claw(b,x,z,s,o):
    c=A(x*s+o*.066,0,z)
    def fh(u,vv): t=u*2*np.pi;r=.062+.034*(1-vv);y=.42*vv;return c+np.c_[np.cos(t)*r*(1.0 if True else 1),y,np.sin(t)*(r*1.75)-.11*(1-vv)+.02]+A(o*.012,0,0)*(1-vv)[:,None]
    q=outward(sheet(fh,16,14,lambda u,vv,p:mix(flat('#4d433b',len(u)),flat('#1f1b1a',len(u)),np.clip(.4+.5*noise(np.c_[u*5,vv*9,0*u],int(3+o)),0,1))*(.75+.25*np.abs(np.sin(vv*17))[:,None])),c+A(0,.2,0));return k.on(b,q)
for s,q in((1,'R'),(-1,'L')):
    for b,x,z in(('FHoof',.44,-1.58),('HHoof',.45,1.88)):
        bare+=[claw(b+q,x,z,s,1),claw(b+q,x,z,s,-1)]
        for o in(1,-1): bare.append(k.on(b+q,tube([(x*s+o*.06,.58,z+.27),(x*s+o*.075,.50,z+.32),(x*s+o*.07,.42,z+.31)],lambda t:.035*(1-t)**.5+.004,lambda u,vv,p:flat('#2b2523',len(u)),6,5)))
# ── the horn: ivory grown in a twist, cracked and stained at the root, a chip out of it. A thread of light lies in the groove
hb=J['Horn']-A(0,.10,0);hdv=unit(A(0,.93,-.44));hx=A(1,0,0);hy=np.cross(hdv,hx);HL=3.12
def ho(u,vv,l=0,amp=.17): q=u*2*np.pi;r=.128*(1-vv**1.25*.96)*(1+amp*np.cos(2*q-vv*46)+.05*np.sin(vv*150))+l;r=r*(1-.25*np.exp(-((vv-.52)/.018)**2-((u-.3)/.14)**2));return hb+hdv*(vv*HL)[:,None]+hx*(np.cos(q)*r)[:,None]+hy*(np.sin(q)*r-.12*vv*vv)[:,None]
hq=outward(sheet(ho,20,150,lambda u,vv,p:mix(flat('#8a765a',len(u)),flat('#e6dcc6',len(u)),ss(-.02,.30,vv+.10*noise(np.c_[u*6,vv*14,0*u],2)))*(.62+.38*(.5+.5*np.cos(2*u*2*np.pi-vv*46)))[:,None]*(1+.10*noise(np.c_[u*3,vv*60,0*u],5))[:,None]),hb+hdv*1.5);k.add('horn','Horn',k.on('Horn',hq),*bare)
gr=[]
for o in(0,np.pi): vv=np.linspace(.02,.93,150);q=(vv*46+np.pi)/2+o;gr.append(k.on('Horn',tube(ho((q/(2*np.pi))%1,vv,.002),lambda t:.0085*(1-.6*t),lambda u,w,p:np.ones((len(u),3)),4,149)))
st=[];P,N=scatter(v,n,f,30,lambda c:np.where((c[:,1]>4.9)&(np.abs(c[:,0])>.25)&(c[:,2]>-1.7)&(c[:,2]<2.4),1,0),R)
for p,m_ in zip(P,N): c=p+m_*.03;q=sheet(lambda u,vv:c+(lambda x,y:x*np.cos(u*6.2832)[:,None]*vv[:,None]+y*np.sin(u*6.2832)[:,None]*vv[:,None])(*(lambda x:(x*.026,np.cross(m_,x)*.019))(unit(np.cross(m_,A(0,1,.1))))),7,1,lambda u,vv,p:np.ones((len(u),3)));q=q if (q['n']@m_).mean()>0 else dict(q,i=q['i'][:,::-1],n=-q['n']);q['W']=np.repeat(W(c[None]),len(q['v']),0);st.append(q)
k.add('glow','Glow',*gr,*st)
ey=[];ld=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q]-A(.066*s,0,-.012);d=A(s,.02,-.42);ey.append(k.on('Eye'+q,eye(o,d,.120,('#2a1a10','#4a2f1a'),slit=(.52,.24),bulge=.05)));L_=(np.cos(1.2),0,np.sin(1.2)*s);ld.append(k.on('Lid'+q,lid(o,d,.130,L_,-1.326,'#2a2220','#b7aea2',cover=(-.6,1.1),wide=1.3)));x=unit(np.cross(A(0,1,0),unit(d)));y=np.cross(unit(d),x);ld.append(k.on('Head',tube([o+unit(d)*.052+x*np.cos(t)*.122+y*np.sin(t)*.100 for t in np.linspace(0,2*np.pi,17)],lambda t:.014+0*t,lambda u,vv,p:flat('#241c1b',len(u)),6,32)))
    P=np.stack([o+unit(d)*.075+x*np.cos(t)*.115+y*np.sin(t)*.105 for t in np.linspace(.35,2.8,34)]);ld.append(k.on('Lid'+q if 0 else 'Head',coat(P,np.repeat(unit(d)[None],34,0),np.repeat((unit(d)+y*.55)[None],34,0),np.full(34,.13),np.full(34,.008),flat('#6b625c',34),flat('#c9c2b6',34),R,lift=.9,seg=2,bend=-.8,clump=.1)))
k.add('eyes','Eyes',*ey);k.add('lids','Skin',*ld)
# ── the snare: rusty wire round the near hind leg
sn=[k.on('HCanR',tube([A(.455,1.72-.06*i+.02*np.sin(t*3),2.19)+A(np.cos(t)*.125,0,np.sin(t)*.14) for t in np.linspace(0,2*np.pi,20)],lambda t:.012+0*t,lambda u,vv,p:flat('#6d5138',len(u))*(1+.4*noise(p*30,1))[:,None],5,38)) for i in(0,1)]+[k.on('HCanR',tube([(.46,1.7,2.33),(.5,1.2,2.75),(.62,.5,2.9),(.6,.05,3.4)],lambda t:.012+0*t,lambda u,vv,p:flat('#6d5138',len(u)),5,16)),k.on('HCanR',tube([A(.455,1.69,2.19)+A(np.cos(t)*.113,0,np.sin(t)*.128) for t in np.linspace(0,2*np.pi,16)],lambda t:.028+.01*np.sin(t*40),lambda u,vv,p:flat('#5a1613',len(u)),6,30))]
k.add('hurt-on','Horn',*sn);k.save()
