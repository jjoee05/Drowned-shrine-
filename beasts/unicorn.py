"""The unicorn: a white horse with a horn. Built from a horse's own measures (31 Dec, nights: twice she had come out a llama): as long as she is tall, chest half her height, neck arched and carried forward,
head two fifths of her height, eye on the SIDE a third of the way down the face, heavy quarters, one round hoof a foot. The names of the bones are the old ones, so every movement holds; their places are new.
python3 beasts/unicorn.py → assets/people/unicorn.glb  Owner: creatures chat (nights while it sleeps)."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
k=Kit('unicorn',31);J,R,BN=k.J,k.R,k.BN;sx=lambda p,s:A(p[0]*s,p[1],p[2])
# ── the head has a measure of its own: a = down the face from the poll, n = out of the front of the face, x = to the side
PO=A(0,7.62,-3.42);AX=unit(A(0,-.80,-.62));NX=unit(A(0,.62,-.80))
def h(x,a,n): return PO+A(1,0,0)*x+AX*a+NX*n
def inv(p): q=p-PO;return p[:,0],q@AX,q@NX
CR=curve([(0,5.98,-1.15),(0,6.55,-1.75),(0,7.22,-2.42),(0,7.70,-3.02),(0,7.84,-3.38)],80);crest=lambda t:np.stack([np.interp(np.clip(t,0,1),np.linspace(0,1,80),CR[:,i]) for i in range(3)],1)
new={'Neck1':(0,5.25,-1.75),'Neck2':(0,6.15,-2.32),'Neck3':(0,6.90,-2.88),'Head':PO+A(0,-.10,.02),'Jaw':h(0,.72,-.40),'Beard':h(0,2.05,-.36),'Horn':h(0,.50,.27),'Lock':h(0,.10,.26),'Tail1':(0,5.55,2.72),'Tail2':(0,5.25,3.22),'Tail3':(0,4.45,3.52),
 'Mane1':crest(A(.2))[0],'Mane2':crest(A(.52))[0],'Mane3':crest(A(.83))[0]}
for s,q in((1,'R'),(-1,'L')): new.update({'Eye'+q:h(.285*s,.70,.10),'Lid'+q:h(.285*s,.70,.10),'Ear'+q:h(.155*s,.02,.20),'FUp'+q:sx((.53,3.95,-1.45),s),'FLow'+q:sx((.52,2.22,-1.62),s),'FHoof'+q:sx((.52,.66,-1.60),s),'HThigh'+q:sx((.50,4.85,1.75),s),'HShin'+q:sx((.62,3.70,1.35),s),'HCan'+q:sx((.54,2.36,2.62),s),'HHoof'+q:sx((.53,.66,2.42),s)})
for b,p in new.items():
    assert b in J,b
    J[b]=A(*p)
B=Body()
# trunk: chest, ribs, belly drawn up, croup
# (1 Jan, the PM beside Jamie's picture: "built like a deer". A heavy horse: barrel as deep as the leg under it is long, broad breast, big round quarters, a neck like a wall)
B.egg((0,4.56,-1.00),(1.02,1.55,1.18),flow=(0,-.15,1)).egg((0,4.58,.10),(1.08,1.38,1.42),.5,flow=(0,-.1,1)).egg((0,4.76,1.15),(1.00,1.20,1.10),.5,flow=(0,-.15,1)).egg((0,5.02,1.95),(.95,1.02,1.00),.45,flow=(0,-.35,1))
B.cone((0,5.78,-1.05),(0,5.74,.6),.26,.28,.5,flow=(0,0,1)).cone((0,5.74,.6),(0,5.80,1.6),.30,.38,.5,flow=(0,0,1)).egg((0,4.45,-1.95),(.80,1.00,.62),.4,flow=(0,-1,.2))
B.both(lambda s:B.egg((.40*s,4.30,-2.14),(.48,.66,.46),.2,flow=(0,-1,.2)).egg((.56*s,4.90,-1.30),(.46,1.05,.66),.35,flow=(0,-1,.3),rot=(.45,0,0)))
# neck: deep at the root, laid back over the shoulder, arched along the top
B.cone((0,4.95,-1.60),(0,6.00,-2.26),1.12,.86,.4,flow=(0,-.8,.6),sq=((1,0,0),.70)).cone((0,6.00,-2.26),(0,6.88,-2.90),.76,.56,.25,flow=(0,-.8,.6),sq=((1,0,0),.66)).cone((0,6.88,-2.90),(0,7.36,-3.22),.54,.40,.2,flow=(0,-.8,.5),sq=((1,0,0),.68))
for i in range(0,72,12): B.cone(CR[i]+A(0,-.17,.0),CR[min(79,i+12)]+A(0,-.17,.0),.19-.0008*i,.19-.0008*(i+12),.22,flow=(0,-.8,.6))
def legs(s):
    q=lambda x,y,z:sx((x,y,z),s);D=(0,-1,0)
    # fore: forearm with its muscle, a flat broad knee, cannon with the tendon behind it, fetlock, sloping pastern
    B.cone(q(.56,4.55,-1.42),q(.55,3.70,-1.50),.56,.47,.35,flow=(0,-1,.2)).cone(q(.55,3.75,-1.50),q(.52,2.45,-1.60),.44,.235,.2,flow=D).egg(q(.56,3.25,-1.68),(.24,.55,.19),.14,flow=D).egg(q(.52,2.24,-1.65),(.250,.33,.255),.08,flow=D).cone(q(.52,2.05,-1.63),q(.52,.88,-1.61),.188,.168,.07,flow=D).cone(q(.52,2.02,-1.45),q(.52,.86,-1.43),.095,.095,.06,flow=D).egg(q(.52,.72,-1.57),(.215,.22,.24),.07,flow=D).cone(q(.52,.66,-1.62),q(.52,.36,-1.80),.180,.205,.05,flow=(0,-1,-.4))
    # hind: the quarter, stifle, gaskin, the hock's point, cannon
    B.egg(q(.48,4.72,1.95),(.56,1.22,1.08),.5,flow=(0,-1,.25),rot=(-.15,0,0)).egg(q(.52,4.10,2.20),(.46,.98,.62),.5,flow=(0,-1,.1)).cone(q(.53,4.50,1.55),q(.62,3.66,1.48),.64,.53,.45,flow=(0,-1,.1)).cone(q(.61,3.65,1.58),q(.55,2.62,2.42),.54,.225,.3,flow=(0,-1,.6)).cone(q(.55,3.35,2.30),q(.54,2.62,2.80),.18,.115,.15,flow=(0,-1,.4)).egg(q(.54,2.40,2.58),(.205,.31,.27),.08,flow=D).egg(q(.54,2.58,2.84),(.11,.15,.12),.08,flow=D)
    B.cone(q(.54,2.22,2.56),q(.53,.88,2.42),.196,.172,.06,flow=D).cone(q(.54,2.25,2.76),q(.53,.86,2.60),.10,.095,.06,flow=D).egg(q(.53,.72,2.45),(.215,.22,.24),.07,flow=D).cone(q(.53,.66,2.40),q(.53,.36,2.22),.180,.205,.05,flow=(0,-1,-.4))
B.both(legs);B.cone((0,5.50,2.55),(0,5.25,3.20),.17,.10,.15,flow=(0,-1,.6)).cone((0,5.25,3.20),(0,4.55,3.48),.10,.06,.06,flow=(0,-1,.3))
# head: long straight face, wide between the eyes, deep round cheek, fine muzzle, soft nostrils
H=Body();dn=tuple(AX);up_=tuple(AX*-1)
H.egg(h(0,.25,-.02),(.30,.36,.37),flow=dn).cone(h(0,.40,.04),h(0,1.45,.055),.265,.165,.14,flow=up_).cone(h(0,1.45,.055),h(0,2.14,.0),.165,.150,.10,flow=up_).cone(h(0,.55,-.12),h(0,1.95,-.13),.24,.120,.14,flow=up_).egg(h(0,2.22,-.01),(.170,.165,.150),.09,flow=up_)
H.cone(PO+A(0,-.12,.05),PO+A(0,-.55,.45),.31,.36,.2,flow=(0,-.8,.6)).cone(h(0,2.05,-.215),h(0,2.20,-.20),.085,.085,.06,flow=up_)
H.both(lambda s:H.egg(h(.125*s,.72,-.27),(.135,.40,.40),.10,flow=(0,-.6,.6)).cone(h(.11*s,.95,-.36),h(.05*s,1.95,-.20),.090,.060,.08,flow=up_).cone(h(.225*s,.50,.155),h(.245*s,.82,.13),.075,.055,.06,flow=up_).cone(h(.235*s,.86,-.03),h(.135*s,1.50,-.04),.050,.03,.05,flow=up_).egg(h(.105*s,2.17,.045),(.075,.085,.085),.05,flow=up_).egg(h(.165*s,2.20,.045),(.045,.075,.045),.025,cut=True).egg(h(.300*s,.70,.085),(.085,.105,.120),.035,cut=True))
v,n,f=mesh(B,(-1.45,.28,-3.75),(1.45,8.2,3.8),.075,19000);hv,hn_,hf=mesh(H,(-.55,5.35,-5.4),(.55,8.15,-2.5),.028,9000)
sd=lambda s:(lambda p:ss(.02,.30,p[:,0]*s)*ss(5.3,4.3,p[:,1]))
g={'Barrel':((0,4.9,-.2),(0,4.95,.7),.85),'Chest':((0,4.8,-1.6),(0,4.8,-.95),.82),'Hips':((0,5.0,1.4),(0,5.1,2.3),.72),'Neck1':(J['Neck1'],J['Neck2']-A(0,.1,-.06),.48),'Neck2':(J['Neck2'],J['Neck3']-A(0,.1,-.06),.36),'Neck3':(J['Neck3'],J['Head']-A(0,.12,-.08),.30),'Head':(h(0,.1,0),h(0,.9,0),.3),'Tail1':(J['Tail1'],J['Tail2'],.12),'Tail2':(J['Tail2'],J['Tail3'],.08)}
for s,q in((1,'R'),(-1,'L')):
    j=lambda nm:J[nm+q];m=sd(s);g.update({'FUp'+q:(j('FUp'),j('FLow')+A(0,.18,0),.27,m),'FLow'+q:(j('FLow')-A(0,.12,0),j('FHoof')+A(0,.15,0),.12,m),'FHoof'+q:(j('FHoof')-A(0,.08,0),j('FHoof')-A(0,.6,.2),.12,m),'HThigh'+q:(j('HThigh')-A(0,.2,-.1),j('HShin')+A(0,.2,.15),.48,m),'HShin'+q:(j('HShin')-A(0,.1,-.12),j('HCan')+A(0,.18,-.12),.20,m),'HCan'+q:(j('HCan')-A(0,.12,0),j('HHoof')+A(0,.15,0),.12,m),'HHoof'+q:(j('HHoof')-A(0,.08,0),j('HHoof')-A(0,.6,.2),.12,m)})
W=lambda p:weights(p,BN,g,3.,.003)
def jawk(p): # the lower jaw: under the line of the lips. The line runs from the lips up toward the cheek
    x,a,q=inv(p);y=q+.125+.05*ss(1.5,2.3,a)*0;return ss(-.012,-.045,y)*ss(.95,1.55,a),y,a
def WH(p): j,_,_=jawk(p);w=weights(p,BN,{'Neck3':(J['Neck3'],J['Head']-A(0,.22,-.16),.30),'Head':(h(0,.15,0),h(0,2.2,0),.28)},3.,.003);w*=(1-j)[:,None];w[:,BN.index('Jaw')]+=j;return w
AO=lambda bd,p,N,e=.34: np.clip(.56+.44*np.clip(bd.d(p+N*e)/e,0,1)**1.5,0,1)[:,None] # hollows are darker: the throat, behind the elbow, between the muscles
WHT,IV,GRY,SKN,MUD=hexc('#e4e3e0'),hexc('#d6d1c6'),hexc('#9b9b9a'),hexc('#67656a'),hexc('#8d8278')
def col(p,N):
    b=fbm(p*1.3,3)[:,None];y=p[:,1:2];c=mix(np.repeat(WHT[None],len(p),0),np.repeat(IV[None],len(p),0),np.clip(.35+1.1*b[:,0],0,1))
    lg=ss(3.0,1.0,y+.4*b)*.42;c=c*(1-lg)+GRY*lg # grey knees and cannons, as on a white horse
    dap=(ss(.10,.55,np.sin(p[:,2:3]*6.3+3*b)*np.sin(y*6.3+4*b)+.4*b)*.0+ss(.05,-.35,np.cos(p[:,2:3]*7.5+2.5*b)*np.cos(y*7.5+3*b)))*.13*ss(3.4,4.2,y)*ss(6.4,5.6,y);c=c*(1-dap)+GRY*dap*.9 # dapples over the ribs and quarters
    md=np.clip(ss(1.3,.3,y+.7*fbm(p*2.5,6)[:,None])*.25,0,.3);return c*(1-md)+MUD*md*(1+.3*b)
P,N=scatter(v,n,f,17000,lambda c:np.where((c[:,1]<.42)|((c[:,1]>7.2)&(c[:,2]<-3.2)),0,1)*np.where(c[:,1]<2.6,2.0,1),R);F=B.flow(P)+.22*np.stack([fbm(P*1.4,q) for q in(1,2,3)],1);y=P[:,1];L=np.where(y<2.6,.065,.105)*(1+R.normal(0,.12,len(P)));c=col(P,N)*(1+R.normal(0,.035,(len(P),1)))*np.clip(.90+.10*ss(-.9,.2,N[:,1:2]),0,1)*AO(B,P,N)**.5*.95
ct=coat(P,N,F,L,.034+.06*L,c*.92,c*1.04,R,lift=.05,clump=.10,per=12,seg=1,soft=1.);ct['W']=W(ct['src'])
ey0=lambda c:(lambda q:np.hypot((q[1]-.70)/1.0,(q[2]-.09)/.9))(inv(c))
nose=lambda c:np.linalg.norm(c-h(0,2.26,-.03),axis=1)
P,N=scatter(hv,hn_,hf,13000,lambda c:np.where((ey0(c)<.095)&(np.abs(c[:,0])>.15)|(nose(c)<.20),0,1)*np.where(nose(c)<.34,.6,1),R);F=H.flow(P)+.10*np.stack([noise(P*4,q) for q in(1,2,3)],1);_,ha,_=inv(P);L=(.045+.03*ss(.6,-.1,ha))*(1+R.normal(0,.12,len(P)))
gm=ss(.62,.20,nose(P))[:,None]*.62+.45*ss(.17,.09,ey0(P))[:,None]*(np.abs(P[:,0:1])>.12);c=np.repeat(WHT[None],len(P),0)*(1+.07*fbm(P*4,3))[:,None];c=(c*(1-gm)+SKN*gm)*(1+R.normal(0,.035,(len(P),1)))*AO(H,P,N,.12)*.95
fc=coat(P,N,F,L,np.full(len(P),.016),c*.90,c*1.03,R,lift=.05,clump=.10,per=10,seg=1);fc['W']=WH(fc['src'])
def hskin(p):
    _,ml,mt=jawk(p);m=(np.exp(-(ml/.011)**2)*ss(1.60,1.78,mt))[:,None];nh=ss(.080,.040,np.minimum(*[np.linalg.norm(p-h(.150*s,2.20,.045),axis=1) for s in(1,-1)]))[:,None];c=SKN*(1+.20*noise(p*14,2))[:,None]
    w=np.maximum(ss(.24,.58,nose(p))[:,None]*.95,0)*(1-.55*(ss(.17,.09,ey0(p))*(np.abs(p[:,0])>.12))[:,None]);c=c*(1-w)+WHT*.93*w;return c*(1-.82*np.maximum(m,nh))
k.add('skin','Hair',dict(v=v,n=n,c=col(v,n)*AO(B,v,n)**.5*.93,i=f,src=v,W=W(v)));k.add('coat','Hair',ct);k.add('face','Hair',fc);k.add('muzzle','Skin',dict(v=hv,n=hn_,c=hskin(hv)*AO(H,hv,hn_,.12)*.95,i=hf,src=hv,W=WH(hv)))
# ── mane, forelock, tail, feathers over the hooves: hair by the lock. It falls to HER RIGHT, as a horse's does, a third to the left
hair=[]
def over(p,gap=.05): # hair lies ON a horse, and nothing goes under the ground
    p=p.copy()
    for _ in range(3):
        d=B.d(p);m=np.where(d<gap)[0]
        if not len(m): break
        q=p[m];e=.05;g=unit(np.stack([B.d(q+np.eye(3)[i]*e)-B.d(q-np.eye(3)[i]*e) for i in range(3)],1));p[m]=q+g*(gap-d[m]+.15*R.rand(len(m))**2)[:,None]
    p[:,1]=np.maximum(p[:,1],.05+.05*np.abs(noise(p*3,2)));return p
def swing(b,hl,P,m,q): # the root belongs to the neck and stays there; only what hangs swings
    if b[:4]!='Mane' and b!='Lock': return hl
    g_=q.get('seg',6)+1;x=np.tile(np.repeat(np.linspace(0,1,g_),2),m);a_=ss(.12,.75,x)[:,None];hl['W']=hl['W']*a_+(W(P) if b!='Lock' else WH(P))[np.repeat(np.arange(m),2*g_)]*(1-a_);return hl
def locks(b,P,O,L,w=.045,dark=.0,**q): m=len(P);c=np.repeat(WHT[None],m,0)*(1+R.normal(-.02,.06,(m,1))-.08*np.clip(noise(P*7,4),0,1)[:,None])*(1-dark);c=np.where(R.rand(m,1)<.25,IV*.92,c);hl=fall(P,O,L,w,c*.80,c*1.06,R,over=over,**q);hair.append(swing(b,k.on(b,hl),P,m,q))
def tress(b,Pc,O,L,n=6,w=(.13,.23),wave=(.030,.050),freq=(8,13),rise=.24,seg=16,out=.055,dark=0.): # a LOCK: a handful of hair that waves as one and comes to a point (Jamie's picture, 31 Dec)
    m=len(Pc);j=np.repeat(np.arange(m),n);k_=len(j);P=Pc[j]+R.normal(0,out,(k_,3))*A(1,.5,1);L_=np.asarray(L)[j]*R.uniform(.88,1.04,k_)*np.where(np.arange(k_)%n>=n-2,.84,1);tone=(1+R.normal(-.04,.07,(m,1)))[j]*(1+R.normal(0,.05,(k_,1)))*(1-dark);warm=(R.rand(m,1)<.22)[j];c=np.where(warm,IV,WHT)*tone;inner=(np.arange(k_)%n==0)[:,None];c=c*np.where(inner,.88,1)
    q=dict(seg=seg,rise=rise,wave=R.uniform(*wave,m)[j],ph=(R.rand(m)*6.28)[j]+R.normal(0,.18,k_),freq=R.uniform(*freq,m)[j]*(1+R.normal(0,.02,k_)),to=Pc[j],full=2.2,fine=.72,tip=(.88,5.))
    thin=(np.arange(k_)%n>=n-2);q['ph']=q['ph']+thin*R.normal(0,.9,k_);q['wave']=q['wave']*(1+thin*R.uniform(.1,.9,k_))
    hl=fall(P,O[j]+R.normal(0,.06,(k_,3)),L_,R.uniform(*w,k_)*np.where(thin,.28,1),c*.82,c*1.05,R,over=over,**q);hair.append(swing(b,k.on(b,hl),P,k_,q))
for i,(t0,t1,m,l) in enumerate(((.0,.40,80,3.9),(.34,.70,95,4.4),(.64,1.0,85,3.6))):
    t=R.uniform(t0,t1,m);P=crest(t)+np.c_[R.normal(0,.045,m),-.03+0*t,R.normal(0,.03,m)];s=np.where(R.rand(m)<.42,-1,1);tress(f'Mane{i+1}',P,np.c_[s*R.uniform(.9,1.1,m),R.uniform(.03,.16,m),R.uniform(.10,.40,m)],R.uniform(.62,1.05,m)*l,rise=.17,out=.045);m=170;t=R.uniform(t0,t1,m);P=crest(t);s=np.where(R.rand(m)<.42,-1,1);locks(f'Mane{i+1}',P,np.c_[s*R.uniform(.7,1.2,m),R.uniform(.04,.24,m),R.uniform(.0,.35,m)],R.uniform(.40,.80,m)*l,w=R.uniform(.03,.06,m),rise=.20,wave=R.uniform(.05,.10,m),freq=R.uniform(8,15,m),ph=R.rand(m)*6.28,full=2.,fine=.6,tip=(.95,1.3),seg=11)
# the mane's own root: a thick short layer that belongs to the neck and never lifts, so there is hair, not hide, under the flying locks when you look down from her back
m=1500;t=R.uniform(-.02,1.0,m);sd_=R.normal(0,1,m);P=crest(t)+np.c_[sd_*.085,-.015-.05*sd_**2*.35,R.normal(0,.03,m)];c=np.repeat(WHT[None],m,0)*(1+R.normal(0,.06,(m,1)));c=np.where(R.rand(m,1)<.25,IV*.9,c)
hl=fall(P,np.c_[np.sign(sd_)*(.55+.4*np.abs(sd_))+R.normal(0,.10,m),R.uniform(.05,.2,m),R.uniform(.25,.6,m)],R.uniform(.55,1.15,m),R.uniform(.03,.06,m),c*.90,c*1.04,R,rise=.40,fine=.5,wave=.05,seg=4);hl['W']=W(hl['src']);hair.append(hl)
m=24;P=h(0,.04,.25)+R.normal(0,1,(m,3))*A(.11,.03,.06);tress('Lock',P,np.c_[R.normal(0,.26,m),np.full(m,.30),R.uniform(-1.1,-.5,m)],R.uniform(.8,1.5,m),n=6,w=(.05,.095),rise=.4,seg=10,out=.03)
m=14;P=h(0,2.12,-.29)+R.normal(0,1,(m,3))*A(.04,.02,.04);locks('Beard',P,np.c_[R.normal(0,.2,m),np.full(m,-1.),R.uniform(-.2,.5,m)],R.uniform(.05,.12,m),w=.010,rise=.3,seg=3) # a few whiskers under the chin
m=165;t=R.rand(m);P=np.where(t[:,None]<.35,J['Tail1']+(J['Tail2']-J['Tail1'])*(t/.35)[:,None],J['Tail2']+(J['Tail3']-J['Tail2'])*((t-.35)/.65)[:,None])+R.normal(0,.075,(m,3))+A(0,.08,0);tb=t<.35
for b,mk in(('Tail1',tb),('Tail3',~tb)): q=P[mk];mm=len(q);tress(b,q,np.c_[R.normal(0,.35,mm),R.uniform(-.2,.4,mm),R.uniform(.4,1,mm)],R.uniform(3.7,5.3,mm)*(1 if b=='Tail3' else 1.04),w=(.11,.20),wave=(.04,.07),freq=(8,13),rise=.27,out=.075)
for s,q in((1,'R'),(-1,'L')):
    for b,x,z in(('FHoof',.52,-1.55),('HHoof',.53,2.47)): m=130;th=R.uniform(-2.3,2.3,m);P=np.c_[x*s+np.sin(th)*.18,R.uniform(.50,.95,m),z+np.cos(th)*.17];locks(b+q,P,np.c_[np.sin(th)*.6,0*th-.3,np.cos(th)],R.uniform(.28,.58,m),w=.05,dark=.06,rise=.3,seg=4)
k.add('hair','Hair',*hair)
bare=[];earh=[]
for s,q in((1,'R'),(-1,'L')):
    e_,h_=ear(J['Ear'+q],(s*.34,1.0,-.22),(s*.45,.0,-1),.46,.135,WHT*.90,hexc('#b9a6a4')*.8,R,hairs=420,hl=.06);bare+=[k.on('Ear'+q,x) for x in e_];earh+=[k.on('Ear'+q,x) for x in h_]
k.add('ears','Hair',*earh)
# ── hooves: one to a foot, sloping as the pastern slopes, flared, ringed by the years
def hoof(b,x,z,s,o):
    c=A(x*s,0,z)
    def fh(u,vv): t=u*2*np.pi;r=.186+.085*(1-vv);return c+np.c_[np.cos(t)*r,.40*vv,np.sin(t)*r*1.12-.17*(1-vv)]
    q=outward(sheet(fh,22,14,lambda u,vv,p:mix(flat('#5a5048',len(u)),flat('#2a2423',len(u)),np.clip(.35+.5*noise(np.c_[np.cos(u*6.2832)*3,vv*7,np.sin(u*6.2832)*3],int(o)),0,1))*(.80+.20*np.abs(np.sin(vv*15))[:,None])),c+A(0,.2,-.08));return k.on(b,q)
for s,q in((1,'R'),(-1,'L')):
    for b,x,z,o in(('FHoof',.52,-1.80,3),('HHoof',.53,2.22,5)): bare.append(hoof(b+q,x,z,s,o))
# ── the horn: ivory grown in a twist, cracked and stained at the root, a chip out of it. A thread of light lies in the groove
hb=J['Horn']-NX*.10;hdv=unit(NX*.99-AX*.06);hx=A(1,0,0);hy=np.cross(hdv,hx);HL=2.75
def ho(u,vv,l=0,amp=.17): q=u*2*np.pi;r=.120*(1-vv**1.25*.96)*(1+amp*np.cos(2*q-vv*46)+.05*np.sin(vv*150))+l;r=r*(1-.25*np.exp(-((vv-.52)/.018)**2-((u-.3)/.14)**2));return hb+hdv*(vv*HL)[:,None]+hx*(np.cos(q)*r)[:,None]+hy*(np.sin(q)*r-.12*vv*vv)[:,None]
hq=outward(sheet(ho,20,130,lambda u,vv,p:mix(flat('#8a765a',len(u)),flat('#e6dcc6',len(u)),ss(-.02,.30,vv+.10*noise(np.c_[u*6,vv*14,0*u],2)))*(.62+.38*(.5+.5*np.cos(2*u*2*np.pi-vv*46)))[:,None]*(1+.10*noise(np.c_[u*3,vv*60,0*u],5))[:,None]),hb+hdv*1.4);k.add('horn','Horn',k.on('Horn',hq),*bare)
gr=[]
for o in(0,np.pi): vv=np.linspace(.02,.93,150);q=(vv*46+np.pi)/2+o;gr.append(k.on('Horn',tube(ho((q/(2*np.pi))%1,vv,.002),lambda t:.0085*(1-.6*t),lambda u,w,p:np.ones((len(u),3)),4,149)))
st=[];P,N=scatter(v,n,f,30,lambda c:np.where((c[:,1]>4.9)&(np.abs(c[:,0])>.25)&(c[:,2]>-1.7)&(c[:,2]<2.4),1,0),R)
for p,m_ in zip(P,N): c=p+m_*.03;q=sheet(lambda u,vv:c+(lambda x,y:x*np.cos(u*6.2832)[:,None]*vv[:,None]+y*np.sin(u*6.2832)[:,None]*vv[:,None])(*(lambda x:(x*.026,np.cross(m_,x)*.019))(unit(np.cross(m_,A(0,1,.1))))),7,1,lambda u,vv,p:np.ones((len(u),3)));q=q if (q['n']@m_).mean()>0 else dict(q,i=q['i'][:,::-1],n=-q['n']);q['W']=np.repeat(W(c[None]),len(q['v']),0);st.append(q)
k.add('glow','Glow',*gr,*st)
# ── the eye: big, dark, long pupil lying level, set in the SIDE of the head under a bone brow. White lashes
ey=[];ld=[]
for s,q in((1,'R'),(-1,'L')):
    d=unit(A(s,0,0)*.93+NX*.28-AX*.10);o=J['Eye'+q]-d*.040;ey.append(k.on('Eye'+q,eye(o,d,.100,('#140c08','#2c1b0f'),slit=(.62,.30),bulge=.04)))
    L_=tuple(unit(AX*-s*1.));y=unit(np.cross(d,AX))*s;y=y if y@NX>0 else -y;x=AX
    ld.append(k.on('Lid'+q,lid(o,d,.108,L_,-1.0,'#4a4144','#b9b2b0',cover=(-.6,1.1),wide=1.3)))
    ld.append(k.on('Head',tube([o+d*.046+x*np.cos(t)*.106+y*np.sin(t)*.078 for t in np.linspace(0,2*np.pi,17)],lambda t:.016+0*t,lambda u,vv,p:flat('#2b2426',len(u)),6,32)))
    P=np.stack([o+d*.070+x*np.cos(t)*.105+y*np.sin(t)*.085 for t in np.linspace(.35,2.8,30)]);ld.append(k.on('Head',coat(P,np.repeat(d[None],30,0),np.repeat((d+y*.45)[None],30,0),np.full(30,.10),np.full(30,.007),flat('#8b847f',30),flat('#d9d3c8',30),R,lift=.9,seg=2,bend=-.8,clump=.1)))
k.add('eyes','Eyes',*ey);k.add('lids','Skin',*ld)
# ── the snare: rusty wire round the near hind leg
sn=[k.on('HCanR',tube([A(.525,1.72-.06*i+.02*np.sin(t*3),2.52)+A(np.cos(t)*.125,0,np.sin(t)*.14) for t in np.linspace(0,2*np.pi,20)],lambda t:.012+0*t,lambda u,vv,p:flat('#6d5138',len(u))*(1+.4*noise(p*30,1))[:,None],5,38)) for i in(0,1)]+[k.on('HCanR',tube([(.46,1.7,2.33),(.5,1.2,2.75),(.62,.5,2.9),(.6,.05,3.4)],lambda t:.012+0*t,lambda u,vv,p:flat('#6d5138',len(u)),5,16)),k.on('HCanR',tube([A(.525,1.69,2.52)+A(np.cos(t)*.113,0,np.sin(t)*.128) for t in np.linspace(0,2*np.pi,16)],lambda t:.028+.01*np.sin(t*40),lambda u,vv,p:flat('#5a1613',len(u)),6,30))]
k.add('hurt-on','Horn',*sn);k.save()
