"""The shop cat: a brown mackerel tabby with white on her, nine years old, a nick out of the left ear. python3 beasts/cat.py → assets/people/cat.glb   Owner: creatures chat.
Centimetres of a real cat: 25 at the shoulder, 46 nose to tail root, tail 29. S turns them into studs (a person of 1.75 m is 5.7), a tenth over life so that she can be seen."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from core import *
S=.0326*1.12;R=np.random.RandomState(11);OUT='assets/people/cat.glb'
# ── bones
J={'Root':(0,0,0),'Hips':(0,21.6,12.5),'Spine':(0,22.6,4),'Chest':(0,21.6,-5.5),'Neck':(0,23.2,-13),'Head':(0,27.6,-18.2),'Jaw':(0,26.3,-20.2),'EarR':(2.7,31.0,-19.2),'EarL':(-2.7,31.0,-19.2)}
PAR={'Root':None,'Hips':'Root','Spine':'Hips','Chest':'Spine','Neck':'Chest','Head':'Neck','Jaw':'Head','EarR':'Head','EarL':'Head'}
for s,q in((1,'R'),(-1,'L')):
    J.update({'Eye'+q:(1.62*s,28.45,-21.98),'LidU'+q:(1.62*s,28.45,-21.98),'LidD'+q:(1.62*s,28.45,-21.98),'Scap'+q:(2.0*s,24.0,-9.0),'UpArm'+q:(3.5*s,18.4,-13.6),'LoArm'+q:(3.9*s,13.0,-9.2),'Wrist'+q:(3.5*s,4.7,-10.6),'ToesF'+q:(3.5*s,1.3,-12.0),'Thigh'+q:(3.0*s,20.2,13.6),'Shin'+q:(4.1*s,14.0,9.6),'Hock'+q:(3.4*s,6.9,17.2),'ToesB'+q:(3.4*s,1.3,14.6)})
    PAR.update({'Eye'+q:'Head','LidU'+q:'Head','LidD'+q:'Head','Scap'+q:'Chest','UpArm'+q:'Scap'+q,'LoArm'+q:'UpArm'+q,'Wrist'+q:'LoArm'+q,'ToesF'+q:'Wrist'+q,'Thigh'+q:'Hips','Shin'+q:'Thigh'+q,'Hock'+q:'Shin'+q,'ToesB'+q:'Hock'+q})
TL=[(0,22.2,17.0),(0,20.4,21.2),(0,17.0,24.4),(0,13.2,27.3),(0,10.3,31.0),(0,9.2,35.5),(0,10.4,39.9)]
for i in range(6): J[f'Tail{i+1}']=TL[i];PAR[f'Tail{i+1}']=f'Tail{i}' if i else 'Hips'
J={k:A(*v) for k,v in J.items()}
# ── flesh: what lies under the coat
def body():
    B=Body()
    B.egg((0,18.0,-6.0),(4.3,5.6,9.6),flow=(0,-.25,1)).egg((0,18.4,4.5),(4.2,4.7,9.0),2.5,flow=(0,-.3,1)).egg((0,20.0,12.0),(3.9,4.0,6.0),2.5,flow=(0,-.3,1))
    B.cone((0,24.0,-9.5),(0,23.4,13),1.5,1.9,2.2,flow=(0,0,1)) # the back
    B.egg((0,15.9,-11.6),(3.0,4.2,4.0),2.2,flow=(0,-1,.4))                     # breast bone
    B.cone((0,20.6,-11.5),(0,26.6,-17.6),4.3,3.3,2.4,flow=(0,-.75,1)).cone((0,25.6,-16.6),(0,26.6,-17.8),3.0,2.7,1.5,flow=(0,-.5,1))
    def leg(s):
        a=lambda k:J[k+('R' if s>0 else 'L')]
        B.cone((1.9*s,24.6,-8.2),a('UpArm')+A(0,.2,.4),1.5,2.5,1.6,flow=(0,-1,.5)).cone(a('UpArm'),a('LoArm'),2.5,2.0,1.3,flow=(0,-1,.35)).egg((3.6*s,16.0,-9.4),(1.8,3.4,2.4),1.3,flow=(0,-1,.3))
        B.cone(a('LoArm'),a('LoArm')*.45+a('Wrist')*.55,1.95,1.3,.9).cone(a('LoArm')*.45+a('Wrist')*.55,a('Wrist'),1.3,1.12,.7).cone(a('Wrist'),a('ToesF')+A(0,.3,0),1.05,1.25,.5,flow=(0,-1,-.4))
        B.egg((3.6*s,17.4,12.0),(2.3,5.6,5.0),1.6,flow=(0,-1,.35),rot=(-.25,0,0)).cone(a('Thigh'),a('Shin')+A(0,.2,.3),3.2,2.1,1.6,flow=(0,-1,.25)).cone(a('Shin')+A(0,0,.7),a('Hock')*.7+a('Shin')*.3,2.0,1.05,1.0)
        B.cone(a('Hock')*.7+a('Shin')*.3,a('Hock'),1.0,.95,.6).cone(a('Hock'),a('ToesB')+A(0,.3,0),1.0,1.2,.5,flow=(0,-1,-.3))
        for f,z0 in(('ToesF',0),('ToesB',0)): # four toes, the two in the middle in front
            c=a(f)
            for i,(x,z) in enumerate(((-1.15,-.5),(-.42,-1.45),(.42,-1.45),(1.15,-.5))): B.cone(c+A(x*.7,.5,z*.45),c+A(x,-.28,z),.72,.72,.32,flow=(0,-.35,-1))
            B.egg(c+A(0,-.35,.35),(1.25,.75,1.0),.4,flow=(0,0,-1))
    B.both(leg)
    for i in range(6): B.cone(TL[i],TL[i+1],1.35-.09*i,1.27-.09*i,.8)
    return B
def head(): # fine work: its own skin, its edge is lost under the ruff
    H=Body();H.egg((0,29.0,-18.9),(3.45,3.1,3.7),flow=(0,.25,1)).egg((0,28.0,-20.4),(3.3,2.75,2.7),1.0,flow=(0,.3,1))
    H.cone((0,29.6,-20.9),(0,27.7,-24.35),1.5,.74,.9,flow=(0,.6,1),sq=((1,0,0),.92))                      # brow to nose
    H.egg((0,26.9,-22.2),(2.15,1.55,1.9),.8,flow=(0,0,1)).both(lambda s:H.egg((.84*s,26.62,-23.45),(1.06,.86,1.0),.42,flow=(s*.9,.05,.8))) # the whisker pads
    H.egg((0,25.5,-22.85),(.95,.66,1.0),.4,flow=(0,-.7,.8)).both(lambda s:H.cone((1.0*s,25.5,-22.4),(2.5*s,26.7,-19.0),.62,1.0,.7,flow=(s*.5,-.3,1))) # chin and jaw bones
    H.both(lambda s:H.egg((2.65*s,27.1,-20.0),(1.6,1.75,2.0),1.0,flow=(s*.6,-.1,1)).cone((1.0*s,30.35,-22.0),(2.9*s,29.35,-20.9),.55,.5,.7,flow=(s*.4,.8,.7))) # cheeks and the ridge over the eye
    H.cone((0,27.6,-18.6),(0,26.0,-16.4),2.9,2.3,1.2,flow=(0,-.5,1))
    H.both(lambda s:H.egg((1.66*s,28.45,-23.2),(.86,.66,1.5),.16,rot=(0,-s*.25,s*.30),cut=True))                                 # sockets
    H.both(lambda s:H.cone((0,26.32,-23.75),(.62*s,25.98,-23.6),.07,.07,.10,cut=True).cone((.62*s,25.98,-23.6),(1.62*s,26.28,-22.6),.07,.07,.10,cut=True)).cone((0,26.1,-24.75),(0,26.75,-24.6),.09,.09,.14,cut=True) # the mouth and the split under the nose
    return H
LY=lambda hx:np.where(hx<.62,26.32-.34*hx/.62,25.98+.30*(hx-.62)) # the line of the lips
B,H=body(),head()
print('body');bv,bn,bf=mesh(B,(-7.5,.0,-19),(7.5,28.5,42),.42,5200)
print('head');hv,hn,hf=mesh(H,(-5,22.5,-26.5),(5,33,-14),.17,8000)
Bh=(mesh(B,(-7.5,.0,-19),(7.5,28.5,42),.42),mesh(H,(-5,22.5,-26.5),(5,33,-14),.17))
# ── which bone moves what
side=lambda s:(lambda p:ss(.2,2.4,p[:,0]*s))
def segs():
    g={'Hips':((0,20.5,10),(0,20.8,16.5),3.4),'Spine':((0,20,1),(0,20.5,7),3.6),'Chest':((0,19,-13),(0,19.5,-3),3.8),'Neck':((0,22.6,-13.2),(0,26,-17),2.8),'Head':[((0,28.5,-19),(0,28.5,-22),2.8),((0,27.2,-22),(0,27,-25),1.0)],'Jaw':((0,25.45,-20.8),(0,25.45,-23.6),.45,lambda p:ss(.03,-.03,p[:,1]-LY(np.abs(p[:,0]))-.55*ss(-22.4,-20.6,p[:,2]))*ss(-18.6,-21.6,p[:,2]))}
    for s,q in((1,'R'),(-1,'L')):
        a=lambda k:J[k+q];m=side(s);lo=lambda p,m=m:m(p)
        g.update({'Scap'+q:((2.6*s,23.6,-8.6),(3.4*s,19.6,-12.4),1.2,m),'UpArm'+q:(a('UpArm'),a('LoArm'),1.7,m),'LoArm'+q:(a('LoArm'),a('Wrist')+A(0,.8,0),1.1,m),'Wrist'+q:(a('Wrist')-A(0,.4,.2),a('ToesF')+A(0,1.1,.4),.9,m),'ToesF'+q:(a('ToesF'),a('ToesF')+A(0,-.6,-1.6),1.0,m),
          'Thigh'+q:((3.4*s,18.6,13.4),a('Shin')+A(0,1.2,.8),2.3,m),'Shin'+q:(a('Shin')+A(0,-1,1),a('Hock')+A(0,1,-.6),1.2,m),'Hock'+q:(a('Hock')-A(0,.6,0),a('ToesB')+A(0,1.2,.4),.9,m),'ToesB'+q:(a('ToesB'),a('ToesB')+A(0,-.6,-1.6),1.0,m)})
    for i in range(6): g[f'Tail{i+1}']=(A(*TL[i])+(.6 if i==0 else 0)*A(0,0,1),TL[i+1],.8)
    return g
BN=list(J);SG=segs()
def W(p,head=False):
    if not head: return weights(p,BN,SG,3.,.3)
    w=weights(p,BN,{k:SG[k] for k in('Neck','Head')},3.,.3);j=SG['Jaw'][3](p)*ss(2.4,1.7,np.abs(p[:,0])*ss(-25,-19,p[:,2]));w*=(1-j)[:,None];w[:,BN.index('Jaw')]+=j;return w
# ── the coat's colours. Ticked hair: grey at the root, a buff band, a dark tip; where a stripe runs the band is missing
DK,TIP,BUFF,GR,RED,WH=hexc('#1f1915'),hexc('#4b3d2e'),hexc('#ab9a7d'),hexc('#5d564c'),hexc('#96785a'),hexc('#d2cbbd')
def white(p): # bib, chin, a blaze that leans, socks of four different heights, the belly a little
    x,y,z=p.T;n=fbm(p*.45,3);b=ss(.35,-.1,np.abs(x+.35*np.sin(y*.5))/(1.9+1.1*n)-1)*ss(-9.5,-11.5,z+.6*n)*ss(23.6,21.2,y+z*.12+n)
    c=ss(.45,-.05,np.abs(x)/(1.35)-1+.3*n)*ss(26.55,26.2,y)*ss(-21.4,-22.6,z);pad=ss(1.75,1.35,np.abs(x))*ss(27.15,26.85,y+.25*np.abs(x))*ss(-23.2,-23.8,z)
    s=0
    for sx,fz,h in((1,-11,6.8),(-1,-11,3.4),(1,15,4.6),(-1,15,7.4)): s=np.maximum(s,ss(h+.7,h-.7,y+1.1*n)*(x*sx>0)*(np.abs(z-fz)<5.5))
    bl=ss(.32,.12,np.abs(x-.12*(y-27)))*ss(27.4,28.0,y)*ss(30.4,29.0,y)*ss(-22.5,-23.5,z)*.0
    return np.clip(np.maximum.reduce([b,c,pad,s+0*x,bl,.55*ss(14.6,13.4,y)*ss(-8,-3,z)*ss(11,7,z)*(np.abs(x)<4)]),0,1)
def stripe(p):
    x,y,z=p.T;w=fbm(p*A(.22,.16,.22),1);w2=fbm(p*.9,2);s=np.zeros(len(p))
    fl=np.sin((z+.32*(24-y)*np.sign(z+2)*.5+3.2*w+(x>0)*1.4)*2*np.pi/3.5);s=np.maximum(s,ss(.0,.6,fl+.35*w2)*ss(12.6,15.5,y)*ss(-11.5,-9,z)*ss(17.5,15,z))
    s=np.maximum(s,ss(1.15,.55,np.abs(x+.4*w))*ss(22.4,23.6,y+0*z)*ss(-15,-11,z)*ss(17.5,16,z)*(y>21)) # the line down the back
    leg=((z<-6)&(y<15.5)&(np.abs(x)>1.8))|((z>6.5)&(z<19.5)&(y<16.5)&(np.abs(x)>1.8));s=np.maximum(s,leg*ss(.2,.8,np.sin(y*2*np.pi/2.5+2.2*w+(x>0)*1.1)+.3*w2)*.9)
    t=z>17.2;L=np.where(t,np.maximum(z-17,0)*.62+np.maximum(22-y,0)*.75,0);s=np.maximum(s,t*np.maximum(ss(.0,.5,np.sin(L*2*np.pi/3.6+.4*w)),ss(20.5,22.5,L)))
    h=z<-14.5;hx=np.abs(x);m=np.sin(hx*5.2+.6*np.sin(y))*ss(29.2,30.2,y)*ss(-15.5,-17.5,z);ch=np.maximum(ss(.35,.1,np.abs(y-(28.0-.35*(hx-2.4)))),ss(.32,.1,np.abs(y-(26.55-.3*(hx-2.2)))))*ss(2.3,2.8,hx)*ss(-15.5,-17,z)
    s=np.where(h,np.maximum(ss(.35,.8,m),ch)*.95,s);return np.clip(s,0,1)
def paint(p,base=None):
    q=p if base is None else base;n=fbm(p*1.6,4)[:,None];s=stripe(q)[:,None];w=white(q)[:,None];y=q[:,1:2]
    warm=ss(19,12,y)*.45*(q[:,2:3]>-14)+.35*ss(-17,-22,q[:,2:3]);tip=TIP*(1-s)+DK*s;band=(BUFF*(1-warm)+RED*1.1*warm)*(1+.22*n);band=band*(1-s*.86)+DK*1.5*s*.86;root=GR*(1-.35*s)*(1+.1*n)
    dirt=np.clip(ss(3.0,.2,y)*.55+.18*fbm(p*.6,8)[:,None],0,.7);wt=WH*(1+.07*n)*(1-dirt*.55)*np.array([1,1-.06,1-.14])**(dirt*2)
    root=root*(1-w)+wt*.62*w;band=band*(1-w)+wt*w;tip=tip*(1-w)+wt*1.06*w;return root,band,tip
def hair(P,N,F,n,L,Wd,lift,**k):
    r,b,t=paint(P);oc=np.clip(.68+.32*ss(-.9,.3,N[:,1:2]),0,1)*np.clip(.62+.38*ss(1.6,3.4,np.abs(P[:,0:1])+(P[:,1:2]>15.5)*9),0,1);v=1+R.normal(0,.1,(len(P),1));z=R.rand(len(P),1)<.55 # half the hairs stop at the band
    m=lambda q:np.clip(q*oc*v,0,1);return coat(P,N,F,L,Wd,None,lambda T:m(r*.6+b*.12) if T==0 else m(np.where(z,b*1.10,t*.7+b*.3)),R,lift=lift,seg=1,**k)
def lips(p): # how far from the line of the mouth
    x,y,z=p.T;hx=np.abs(x);yy=LY(hx);return np.where((z<-22.3)&(hx<1.7),np.abs(y-yy),9.)
# length of hair by place
def lens(p):
    x,y,z=p.T;hx=np.abs(x);L=np.full(len(p),1.75);L=np.where(y<16.5,np.minimum(L,1.0+.75*ss(9,15.5,y)),L);L=np.where(y<8,.62+.35*ss(3,8,y),L);L=np.where(y<2.6,.42,L)
    b=(np.abs(x)<4.2)&(y<16.5)&(z>-10)&(z<9.5)&(y>11);L=np.where(b,2.3,L);L=np.where((z<-9)&(z>-17)&(y>12.5)&(hx<4.4)&(y<25),2.35,L);L=np.where((z>9.5)&(z<18)&(y>12)&(y<18.5),L*1.15,L);return np.where(z>17.8,2.0-.25*ss(35,42,z),L)
def hlens(p):
    x,y,z=p.T;hx=np.abs(x);L=.36+.95*ss(-22.0,-17.5,z);L=L+.75*ss(2.0,3.3,hx)*ss(28.6,27,y)*ss(-22.3,-19.5,z)+.7*ss(1.4,2.4,hx)*ss(30.2,31.2,y)*ss(-20.5,-19.3,z);L=np.where(z<-22.9,.27,L);return np.where((y<26.3)&(z>-21.8),np.maximum(L,1.75),L)
v,n,f=Bh[0];P,N=scatter(v,n,f,66000,lambda c:np.where(c[:,2]>17.5,1.35,1.)*np.where(c[:,1]<8,1.8,1)*np.where((c[:,1]>27.4)&(c[:,2]<-17),.3,np.where((c[:,1]>20)&(c[:,2]<-13.5)&(np.abs(c[:,0])<3.2),3.2,1)),R)
F=B.flow(P)+.35*np.stack([noise(P*.3,k) for k in(1,2,3)],1);L=lens(P)*(1+R.normal(0,.13,len(P)));lift=np.where(P[:,1]<8,.28,.38)+.1*(noise(P*.35,6)>0.2);lift=np.where((P[:,1]>23)&(np.abs(P[:,2]+9)<4),.2,lift);lift=np.where((P[:,1]<16)&(np.abs(P[:,0])<4)&(P[:,2]>-10)&(P[:,2]<10),.55,lift)
P0=P;c1=hair(P,N,F,0,L,.075+.05*ss(.5,2,L),lift,clump=.42,per=14)
v,n,f=Bh[1];keep=lambda c:np.where((c[:,2]>-15.0),.1,1.)*np.where((c[:,1]<26.3)&(c[:,2]>-21.5),3.2,1.)*np.where(c[:,2]<-20.5,2.4,1.)*np.where((((np.abs(c[:,0])-1.64)/.82)**2+((c[:,1]-28.45)/.62)**2<1)&(c[:,2]<-21.0),0,1)*np.where(lips(c)<.10,0,1)*np.where(((c[:,0]/.50)**2+((c[:,1]-27.25)/.36)**2<1)&(c[:,2]<-24.2),0,1)
P,N=scatter(v,n,f,30000,keep,R);F=H.flow(P);e=(np.abs(np.abs(P[:,0])-1.75)<1.7)&(np.abs(P[:,1]-28.5)<1.5)&(P[:,2]<-21);F=F+.12*np.stack([noise(P*.7,k) for k in(4,5,6)],1);L=hlens(P)*(1+R.normal(0,.12,len(P)))
c2=hair(P,N,F,0,L,.048+.055*ss(.4,1.6,L),np.where(P[:,2]<-21,.19,.28),clump=.25,per=10,soft=.8)
r0,b0,t0=paint(bv);r1,b1,t1=paint(hv);dk=lambda q:q*(.5-.22*ss(.35,.6,q.mean(1)))[:,None]
def skinc(p,q):
    x,y,z=p.T;hx=np.abs(x);m=ss(.26,.10,lips(p))[:,None];return q*(1-m)+hexc('#160e0c')*m
_t=hv[hf];_l=LY(np.abs(_t[:,:,0]));_c=((_t[:,:,1]>_l).any(1)&(_t[:,:,1]<=_l).any(1))&(_t[:,:,2].max(1)<-22.0);_i=np.unique(hf[_c]);_y=LY(np.abs(hv[_i,0]));_d=hv[_i,1]-_y;_n=np.abs(_d)<.32
hv[_i[_n],1]=(_y+np.where(_d>0,.02,-.02))[_n] # the skin parts exactly along the lips
cr=((hv[hf][:,:,1]>LY(np.abs(hv[hf][:,:,0]))).any(1)&(hv[hf][:,:,1]<=LY(np.abs(hv[hf][:,:,0]))).any(1))&(hv[hf][:,:,2].max(1)<-22.25);hf=hf[~cr]
skin=[dict(v=bv,n=bn,c=dk(b0),i=bf,src=bv,W=W(bv)),dict(v=hv,n=hn,c=skinc(hv,b1*.62),i=hf,src=hv,W=W(hv,True))]
# ── ears: a shell with its own inside, a folded pocket at the outer edge, a nick in the left one, long pale hairs across the opening
parts=[];hb={k:i for i,k in enumerate(BN)}
def only(b,q): w=np.zeros((len(q['v']),len(BN)));w[:,hb[b]]=1;q['W']=w;return q
ears=[];earh=[]
for s,q in((1,'R'),(-1,'L')):
    M=euler(-.10,-s*.50,-s*.40);o=A(2.45*s,29.75,-18.9)
    def ear(k,s=s,M=M,o=o):
        def f(u,t):
            a=(u-.5)*2*1.95;h=4.3*t;wd=2.35*(1-t**1.12)**.82+.05;nick=0
            if s<0: nick=.55*np.exp(-((t-.60)/.05)**2)*ss(.5,.95,(u-.5)*2)
            x=np.sin(a)*(wd-nick)*1.0;z=.35+np.cos(a)*(-.95+.35*t)*(wd/2.15)*-1.25*(1)+.35*t;z=z-(.62 if k else 0)*(1-t)*.35;return A(0,-.7,0)*0+np.c_[x*s,h-.5*(1-np.cos(a))*(1-t)*.3-.4,z]@M.T+o
        return f
    # back of the ear (dark, short hair), front of the ear (bare skin, pink-grey)
    bk=sheet(ear(0),16,12,lambda u,v,p:np.outer(.8+.2*v,1*A(1,1,1))*hexc('#4a382a')*(1-.55*ss(.72,1,v))[:,None],flip=s<0);ip=lambda u,v,p:mix(hexc('#a08474')*np.ones((len(u),3)),hexc('#75594a')*np.ones((len(u),3)),np.clip(np.abs(u-.5)*1.7+.25*v,0,1))*(.45+.55*v)[:,None]
    fr=sheet(ear(1),16,12,ip,flip=s>0);ears+=[only('Ear'+q,bk),only('Ear'+q,fr)]
    idx=bk['i'];cv=bk['v'];cn=bk['n'];P,N=scatter(cv,cn,idx,1500,lambda c:1+0*c[:,0],R);up=M@A(0,1,0);t=((P-o)@up)/5;C=mix(hexc('#75674f')*np.ones((len(P),3)),DK*1.1*np.ones((len(P),3)),ss(.55,.95,t))*(1+R.normal(0,.1,(len(P),1)))
    earh.append(only('Ear'+q,coat(P,N,np.repeat(up[None],len(P),0),np.full(len(P),.62),np.full(len(P),.11),C*.5,C*1.1,R,lift=.22,seg=1,per=8)))
    # the long hairs inside, rooted along the inner edge, lying across
    m=420;u=.14+.2*R.rand(m);t=R.rand(m)**1.4*.75+.02;P=ear(1)(u,t);d=np.c_[np.full(m,s*.8),.7+R.rand(m)*.6,-.35+.2*R.rand(m)]@M.T;N=np.repeat((M@A(0,.1,-1))[None],m,0);C=mix(hexc('#8d7a62')*np.ones((m,3)),hexc('#b8a88c')*np.ones((m,3)),R.rand(m))
    earh.append(only('Ear'+q,coat(P,N,d,(1.3+R.rand(m)*1.3)*(1-.65*t),np.full(m,.055),C*.55,C,R,lift=.25,bend=.8,per=6)))
# ── eyes: a wet ball, an iris with threads in it, a pupil wide open for the dusk; lids with black rims
eyes=[];lids=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q];r=.96;G=euler(-.05,-s*.24,0)
    def ball(u,v,o=o,G=G): a=v*np.pi*.62;t=u*2*np.pi;bulge=1+.075*np.exp(-(a/.62)**4);return np.c_[np.sin(a)*np.cos(t)*r,np.sin(a)*np.sin(t)*r,-np.cos(a)*r*bulge]@G.T+o
    def iris(u,v,p):
        a=v*np.pi*.62;t=u*2*np.pi;x,y=np.sin(a)*np.cos(t),np.sin(a)*np.sin(t);pup=np.sqrt((x/.34)**2+(y/.60)**2);rr=np.sin(a);th=.5+.5*noise(np.c_[np.cos(t)*7,np.sin(t)*7,rr*3],5);c=mix(hexc('#a87f2e')*np.ones((len(u),3)),hexc('#8d8a45')*np.ones((len(u),3)),ss(.38,.72,rr));c=c*(.62+.6*th)[:,None];c=c*(1-.88*ss(.74,.84,rr))[:,None];c=c*(.72+.28*ss(.55,-.3,y))[:,None];return mix(c,hexc('#040303')*np.ones((len(u),3)),1-ss(.94,1.08,pup))
    eyes.append(only('Eye'+q,sheet(ball,44,26,iris)))
    for b,sg,op in(('LidU',1,.50),('LidD',-1,-.60)): # an edge that slants down to the nose; from the rim back into the head
        def lid(u,v,sg=sg,op=op,o=o,s=s,G=G):
            a=(u-.5)*2.5;edge=-.03*np.sin(a)*-s+(op*np.cos(a*.92)**.75 if sg>0 else op*np.cos(a*.9)**.85)-.05*np.sin(a)*-s*(1 if sg>0 else 1);b=edge+sg*v*1.15;rr=1.02+.05*np.sin(np.pi*np.clip(v*1.6,0,1))-.03*(v<.02);return np.c_[np.sin(a)*np.cos(b)*rr*1.03,np.sin(b)*rr,-np.cos(a)*np.cos(b)*rr]@G.T+o
        lc=lambda u,v,p:mix(hexc('#120c0a')*np.ones((len(u),3)),(hexc('#7d6448') if sg>0 else hexc('#94795a'))*np.ones((len(u),3))*.8,ss(.13,.30,v))
        l=sheet(lid,22,9,lc,flip=sg>0);lids.append(only(b+q,l))
        P,N=scatter(l['v'],l['n'],l['i'],200,lambda c:1+0*c[:,0],R);g=np.linalg.norm((P-o)@G*A(1,1,0),axis=1);k=np.abs(((P-o)@G)[:,1])>.72;P,N=P[k],N[k];C=(hexc('#8d7352') if sg>0 else hexc('#a78c68'))*(1+R.normal(0,.1,(len(P),1)));lids.append(only(b+q,coat(P,N,np.repeat(A(s*.5,sg*.8,.5)[None],len(P),0),np.full(len(P),.17),np.full(len(P),.05),C*.55,C,R,lift=.2,seg=1,per=6)))
# ── nose leather, whiskers, pads, claws, teeth, tongue
def nose(u,v):
    a=u*2*np.pi;x=np.cos(a)*(.50*np.where(np.sin(a)>0,1,.42+.58*(1+np.sin(a))));y=np.sin(a)*.35;return np.c_[x*v,27.28+y*v+.05*(1-v),-25.02-.22*np.sqrt(np.maximum(0,1-v*v))+.10*v*v]
nz=only('Head',sheet(nose,26,8,lambda u,v,p:mix(hexc('#86564b')*np.ones((len(u),3)),hexc('#3a201c')*np.ones((len(u),3)),np.maximum(ss(.72,1,v),np.exp(-(((np.abs(p[:,0])-.27)/.10)**2+((p[:,1]-27.18)/.09)**2))))))
wh=[]
for s in(1,-1):
    for i in range(13):
        r,c=i%4,i//4;p=A(s*(1.05+.22*c),26.95-.27*r+.05*c,-23.85+.38*c);l=(6.2-.55*c)*R.uniform(.8,1.12);d=unit(A(s*1.0,.16-.17*r+R.normal(0,.05),-.10+.24*c));e=p+d*l+A(0,-.09*l,.10*l);wh.append(only('Head',tube([p,p+d*l*.5+A(0,.05*l,0),e],lambda t:.034*(1-.85*t),lambda u,v,q:hexc('#c8bfae')*np.ones((len(u),3))*(.75+.25*v)[:,None],3,5)))
    for i in range(4): p=A(s*(1.5+.25*i),30.05,-22.3+.2*i);l=R.uniform(2.6,3.6);d=unit(A(s*.35+.12*i*s,1,-.45));wh.append(only('Head',tube([p,p+d*l*.55,p+d*l+A(0,-.2,.5)],lambda t:.026*(1-.8*t),lambda u,v,q:hexc('#c8bfae')*np.ones((len(u),3)),3,4)))
sk=[]
for q in('R','L'):
    for t in('ToesF','ToesB'):
        c=J[t+q]
        for x,z in((-1.15,-.5),(-.42,-1.45),(.42,-1.45),(1.15,-.5)): sk.append(only(t+q,tube([c+A(x,-.30,z-.52),c+A(x,-.36,z-.80),c+A(x,-.62,z-.98)],lambda t:.10*(1-.8*t),lambda u,v,p:hexc('#6d5f50')*np.ones((len(u),3)),5,4)))
for s in(1,-1): sk.append(only('Head',tube([(.52*s,26.35,-23.5),(.53*s,26.1,-23.55),(.50*s,25.86,-23.4)],lambda t:.13*(1-.9*t),lambda u,v,p:hexc('#c9bd9f')*np.ones((len(u),3)),6,5)));sk.append(only('Jaw',tube([(.40*s,25.85,-23.4),(.42*s,26.1,-23.5),(.42*s,26.35,-23.45)],lambda t:.10*(1-.9*t),lambda u,v,p:hexc('#c9bd9f')*np.ones((len(u),3)),6,4)))
def bag(up): # inside of the mouth: a ridged palate that belongs to the skull, a floor that goes with the jaw
    def f(u,v): a=(u-.5)*2;x=a*(1.45-.35*v);y=LY(np.abs(x))+(1 if up else -1)*(.05+.50*(1-a**4)*np.minimum(1,v*3.2))+(.05*np.sin(v*34) if up else 0);return np.c_[x,y,-23.62+.55*a**2*(1-v)+3.6*v]
    return sheet(f,14,14,lambda u,v,p:mix(hexc('#8a4a47')*np.ones((len(u),3)),hexc('#120707')*np.ones((len(u),3)),np.clip(ss(.35,1,v)+ss(.10,.0,v),0,1)),flip=not up)
sk+=[only('Head',bag(True)),only('Jaw',bag(False))]
sk.append(only('Jaw',sheet(lambda u,v:np.c_[(u-.5)*1.25*np.sqrt(np.maximum(.04,1-(1-v)**5)),25.95+.10*np.cos((u-.5)*3)-.16*np.exp(-((u-.5)/.05)**2)+.15*np.sin(v*3),-23.05+2.6*v],10,10,lambda u,v,p:hexc('#a4605c')*np.ones((len(u),3))*(1-.55*v)[:,None],flip=False)))
for i in range(6): x=(i-2.5)*.115;sk.append(only('Head',tube([(x,26.35,-23.62),(x,26.18,-23.66)],lambda t:.045*(1-.4*t),lambda u,v,p:hexc('#c9bd9f')*np.ones((len(u),3)),5,2)));sk.append(only('Jaw',tube([(x*.8,25.98,-23.5),(x*.8,26.14,-23.52)],lambda t:.04*(1-.4*t),lambda u,v,p:hexc('#c9bd9f')*np.ones((len(u),3)),5,2)))
def fin(q,m=None): q['W']=q.get('W') if m is None else m;return q
c1['W']=W(c1['src']);c2['W']=W(c2['src'],True)
def J_(*q): r=join(*q);r['W']=np.concatenate([x['W'] for x in q]);return r
parts=split(J_(*skin),'skin','Hair')+split(c1,'coat','Hair')+split(c2,'face','Hair')+split(J_(*earh,*wh),'whisker','Hair')+split(J_(*ears,*lids,nz,*sk),'bare','Skin')+split(J_(*eyes),'eyes','Eyes')
save(OUT,parts,J,PAR,S)
json.dump({k:[PAR[k] or '',*[round(float(x)*S,5) for x in J[k]]] for k in J},open('build/cat_skel.json','w'))

