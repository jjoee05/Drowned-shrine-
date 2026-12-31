"""The drowned serpent: a conger's body, a python's hide, a ribbon fish's fin, a moray's teeth; barnacles, weed, scars of old ropes. python3 beasts/serpent.py → assets/people/serpent.glb. 66 studs. Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
k=Kit('serpent',41);J,R,BN=k.J,k.R,k.BN;Y,Z,L=2.4,-18.,2.35;LEN=26*L
_t=np.array([0,.05,.14,.28,.5,.7,.86,1.]);_w=np.array([1.12,1.2,1.62,1.95,1.8,1.3,.75,.16]);from scipy.interpolate import PchipInterpolator
wd=PchipInterpolator(_t,_w)
def skinp(u,t,l=0): # u round (0 = right side, .25 = top), t along
    w=wd(np.clip(t,0,1));q=u*2*np.pi;x=np.cos(q);y=np.sin(q);xx=x*w*.88;yy=np.where(y>0,y*w*1.10,y*w*.92);z=Z+t*LEN;n=np.stack(np.broadcast_arrays(x/.88,y/1.05,-.0*t),-1);return np.stack(np.broadcast_arrays(xx,Y+yy,z),-1)+unit(n)*np.asarray(l)[...,None],unit(n)
def Wb(p): # the bone a point hangs on: smooth between neighbours
    f=np.clip((p[:,2]-Z)/L,0,25.999);i=f.astype(int);r=f-i;w=np.zeros((len(p),len(BN)));a=np.arange(len(p));j=np.clip(np.where(r>.5,i+1,i-1),0,25);b=np.abs(r-.5)
    ix=np.array([BN.index(f'S{q+1}') for q in range(26)]);w[a,ix[i]]+=1-b;w[a,ix[j]]+=b;return w
DK,BR,GN,GD,BL=hexc('#1d211c'),hexc('#3d3a2a'),hexc('#3f5447'),hexc('#8a7644'),hexc('#8d8567')
def hide(p,u): # olive and bronze, blotched like a python, pale under
    a=fbm(p*A(.5,.5,.22),3);b=fbm(p*A(1.6,1.6,.9),5);c=mix(np.repeat(GN[None],len(p),0),np.repeat(BR[None],len(p),0),np.clip(.5+1.2*a,0,1));bl=ss(.0,.35,np.sin(p[:,2]*1.25+2.4*a+(p[:,0]>0)*1.1)+.7*b)*(p[:,1]>Y-.6);c=mix(c,np.repeat(DK[None],len(p),0),bl*.8);rim=np.exp(-((np.sin(p[:,2]*1.25+2.4*a+(p[:,0]>0)*1.1)+.7*b+.12)/.13)**2)*(p[:,1]>Y-.5);c=mix(c,np.repeat(GD[None],len(p),0),rim*.6);be=ss(Y-.55,Y-1.15,p[:,1]+.25*b);return mix(c,np.repeat(BL[None],len(p),0),be*.85)
nu,nv=26,240;U,T=np.meshgrid(np.arange(nu)/nu,np.linspace(0,1,nv+1));p,nn=skinp(U.ravel(),T.ravel(),0*U.ravel()-.03);i=np.array([(j*nu+a,j*nu+(a+1)%nu,(j+1)*nu+(a+1)%nu,(j+1)*nu+a) for j in range(nv) for a in range(nu)]);tr=np.concatenate([i[:,[0,2,1]],i[:,[0,3,2]]]);g=np.cross(p[tr[:,1]]-p[tr[:,0]],p[tr[:,2]]-p[tr[:,0]]);tr=tr if (g*nn[tr[:,0]]).sum()>0 else tr[:,::-1]
k.add('skin','Skin',dict(v=p,n=nn,c=hide(p,U.ravel())*.40,i=tr,src=p,W=Wb(p)))
# scales in true rows, brick fashion, each lapping the next; wide plates beneath
rows=int(LEN/.36);SC=[];na=34
u=[];t=[];sz=[]
tt=0.;r_=0
while tt<.992:
    w=wd(tt);step=max(.10,.215*w);
    a=(np.arange(na)+.5*(r_%2))/na;u.append(a);t.append(np.full(na,tt));sz.append(np.full(na,step));tt+=step/LEN;r_+=1
u,t,sz=map(np.concatenate,(u,t,sz));y=np.sin(u*2*np.pi);keep=(y>-.34)&(R.rand(len(u))>.012);u,t,sz=u[keep],t[keep],sz[keep];o=np.argsort(-t);u,t,sz=u[o],t[o],sz[o]
P,N=skinp(u,t);c=hide(P,u)*(1+R.normal(0,.10,(len(P),1)));wr=R.rand(len(P),1)**3
def scol(t_,e): q=c*(.42+.58*min(1,t_*1.9));return q*(1.0 if e else .72)+(GD*.35+.10)*(.30*wr)*(1 if t_>.6 or e else 0)
W_=2*np.pi*wd(t)*.97/na*1.55;s=horny(P,N,np.repeat(A(0,0,1)[None],len(P),0),sz*2.05,W_,c*1.12,R,lift=.09,rim=c*1.5+GD*.35,keel=.15,jit=.02,rows=(0,.58,1),wide=(.76,1,.40),turn=.85,rock=.10);lay(s,2.);s['W']=Wb(s['src']);k.add('scales','Scale',s)
bt=[];tt=.03
while tt<.985:
    st=.30*wd(tt)**.6;t0,t1=tt,tt+st*1.35/LEN
    def f(a,b,t0=t0,t1=t1): q=.75+(a-.5)*.42;sn=np.sin(np.pi*np.clip(a,.02,.98))**.3;p,_=skinp(q,t0+(t1-t0)*np.minimum(b/.86,1)*(1-.10*np.abs(2*a-1)**3),.02+(.03+.075*np.minimum(b/.86,1)**1.5)*sn*np.where(b>.9,.25,1));return p
    q=sheet(f,6,4,lambda a,b,p:mix(np.repeat(BL[None],len(a),0),np.repeat((GN*.9)[None],len(a),0),np.clip(np.abs(2*a-1)**2.2*.75+.55*ss(.05,.45,noise(p*A(1.6,1.6,.8),8))+.25*ss(.2,.4,noise(p*4,9)),0,1))*np.where(b>.9,.20,.42+.62*np.minimum(b,.8))[:,None]*(1+.22*noise(p*1.3,3)+.10*np.sin(a*40+4*noise(p*2,1))-.34*np.exp(-(np.abs(noise(p*A(2.2,2.2,.7),14))/.05)**2)-.22*np.exp(-((a-.5)/.02)**2)+.16*(np.abs(b-.8)<.1))[:,None]);
    if q['n'][:,1].mean()>0: q['i']=q['i'][:,::-1];q['n']=-q['n']
    q['W']=Wb(q['v']);bt.append(q);tt+=st/LEN
[box(q_,3.) for q_ in bt];k.add('belly','Scale',*bt)
# ── the fin along the back: soft rays, skin between them, torn
hf_=lambda t:(1.75*np.exp(-(((t-.075)/.09)**2))+.58+1.05*np.exp(-(((t-.90)/.075)**2)))*np.where(t>.985,.5,1)
FN0,FN1=hexc('#1d3330'),hexc('#6c7a4e');web=[];sp=[]
def fin(ts,up,hk=1.):
    rt=[];tp=[]
    for t in ts:
        a=skinp(np.array([.25 if up else .75]),np.array([t]),np.array([-.08]))[0][0];h=float(hf_(t))*hk*R.uniform(.80,1.12);rt.append(a);tp.append(a+A(R.normal(0,.08),h*(1 if up else -1),h*.80))
    for a,b in zip(rt,tp): q=tube([a,(a+b)/2+A(0,.07*(1 if up else -1),-.10),b],lambda t:.055*(1-.85*t)+.004,lambda u,v,p:mix(flat('#8c7d55',len(u)),flat('#3d3a2c',len(u)),v)*(.8+.2*np.abs(np.sin(v*30)))[:,None],5,8);q['W']=np.repeat(Wb(a[None]),len(q['v']),0);sp.append(q)
    for i in range(len(rt)-1):
        a,b,c_,d=rt[i],tp[i],rt[i+1],tp[i+1];sg=R.uniform(.18,.55)
        def f(u,v): u_,v_=u[:,None],v[:,None]*.95;return (a+(b-a)*v_)*(1-u_)+(c_+(d-c_)*v_)*u_-((b-a)*(1-u_)+(d-c_)*u_)*(sg*np.sin(np.pi*u)*v*v)[:,None]+A(.10,0,0)*(np.sin(np.pi*u)*np.sin(v*5+i))[:,None]
        q=sheet(f,4,5,lambda u,v,p:mix(np.repeat(FN1[None],len(u),0),np.repeat(FN0[None],len(u),0),np.clip(v*1.2+.5*noise(p*1.5,2),0,1))*(.65+.35*np.abs(np.sin(u*np.pi)))[:,None]);w0,w1=Wb(a[None]),Wb(c_[None]);uu=np.meshgrid(np.linspace(0,1,5),np.linspace(0,1,6))[0].ravel()[:,None];q['W']=w0*(1-uu)+w1*uu;web.append(q)
fin(np.linspace(.012,.992,92),True);fin(np.linspace(.80,.992,20),False,.8)
# breast fins
for s,q in((1,'R'),(-1,'L')):
    r=J['Fin'+q];ry=[]
    for j in range(8): a=.18+1.15*j/7;l=np.interp(j,[0,2,4,7],[3.2,3.8,3.1,1.5]);ry.append((r+A(-.12*s,0,j*.11),r+A(s*np.cos(a)*l,-.45-.10*j,np.sin(a)*l+.2)))
    for a,b in ry: sp.append(k.on('Fin'+q,tube([a,(a+b)/2+A(0,.18,0),b],lambda t:.07*(1-.85*t)+.004,lambda u,v,p:mix(flat('#8c7d55',len(u)),flat('#3d3a2c',len(u)),v),5,8)))
    for i in range(7):
        a,b=ry[i];c_,d=ry[i+1]
        def f(u,v): u_,v_=u[:,None],v[:,None]*.96;return (a+(b-a)*v_)*(1-u_)+(c_+(d-c_)*v_)*u_+A(0,.18,0)*(4*v*(1-v))[:,None]-((b-a)*(1-u_)+(d-c_)*u_)*(.16*np.sin(np.pi*u)*v*v)[:,None]
        web.append(k.on('Fin'+q,sheet(f,4,8,lambda u,v,p:mix(np.repeat(FN1[None],len(u),0),np.repeat(FN0[None],len(u),0),np.clip(v+.5*noise(p*1.5,2),0,1)))))
# ── head: long flat eel's skull, slack lips, needle teeth that show; gill slits
h=lambda x,y,z:A(x,Y+y,Z+z)
H=Body();H.cone(h(0,.02,1.2),h(0,.10,-1.2),1.10,1.12,.5,flow=(0,0,1)).egg(h(0,.32,-1.4),(1.16,.82,1.5),.5,flow=(0,.1,1)).cone(h(0,.30,-2.2),h(0,.16,-4.7),.80,.42,.5,flow=(0,.12,1),sq=((0,1,0),.86)).egg(h(0,.10,-4.85),(.60,.34,.62),.3,flow=(0,0,1))
H.both(lambda s:H.cone(h(.55*s,.88,-3.0),h(1.02*s,.98,-1.7),.17,.27,.3,flow=(0,.2,1)).cone(h(1.02*s,.98,-1.7),h(1.12*s,.65,-.6),.27,.2,.3,flow=(0,0,1)).cone(h(.50*s,.0,-4.7),h(1.0*s,-.02,-1.9),.20,.30,.25,flow=(0,0,1)).egg(h(1.06*s,-.05,-1.0),(.42,.75,.95),.4,flow=(0,0,1)).cone(h(.24*s,.36,-4.9),h(.28*s,.42,-5.22),.12,.10,.15).egg(h(.29*s,.45,-5.36),(.05,.06,.10),.03,cut=True).egg(h(1.0*s,.5,-2.2),(.42,.30,.40),.12,cut=True))
JW=Body();JW.both(lambda s:JW.cone(h(1.0*s,-.62,-.6),h(.42*s,-.58,-4.55),.40,.20,.3,flow=(0,0,1))).egg(h(0,-.78,-2.4),(.72,.36,2.3),.4,flow=(0,0,1)).egg(h(0,-.60,-4.6),(.50,.24,.42),.2,flow=(0,0,1)).cone(h(0,-.75,-.8),h(0,-.55,.9),.85,.85,.5,flow=(0,0,1))
hv,hn,hf=mesh(H,h(-1.8,-1.6,-5.9),h(1.8,1.7,2.0),.095,13000);jv,jn,jf=mesh(JW,h(-1.7,-1.8,-5.4),h(1.7,.4,1.6),.095,8000)
one=lambda b:(lambda p:np.eye(len(BN))[[BN.index(b)]*len(p)]);inr=lambda c:(c[:,1]<Y-.08)&(c[:,2]<Z-1.2)&(np.abs(c[:,0])<.95);jt=lambda c:(c[:,1]>Y-.47)&(c[:,2]<Z-.9)
def mth(p,N,c,m): r=mix(flat('#8b5a55',len(p)),flat('#3a1a1c',len(p)),np.clip(.35+noise(p*A(2,1,1.2),4)+ss(Z-3,Z-1.2,p[:,2]),0,1));return np.where(m[:,None],r*(1+.16*np.sin(p[:,2]*9))[:,None],c)
k.add('head','Skin',dict(v=hv,n=hn,c=mth(hv,hn,hide(hv,0)*(.55+.25*noise(hv*3,2))[:,None],inr(hv)&(hn[:,1]<-.2)),i=hf,src=hv,W=one('Head')(hv)),dict(v=jv,n=jn,c=mth(jv,jn,mix(hide(jv,0),np.repeat(BL[None],len(jv),0),.5+0*jv[:,0])*(.55+.25*noise(jv*3,2))[:,None],jt(jv)&(jn[:,1]>.2)),i=jf,src=jv,W=one('Jaw')(jv)))
hs=lambda p:np.clip(.17+.055*(p[:,2]-Z+5.2),.15,.42)
def hc(v,n,f,Bd,num,bad,b,dk=1.): P,N=scatter(v,n,f,num,lambda c:np.where(bad(c),0,1/hs(c)**2),R);o=np.argsort(-P[:,2]);P,N=spaced(P[o],N[o],lambda p:hs(p)*.60,R);c=hide(P,0);c=mix(c,np.repeat(BL[None],len(P),0),dk+0*P[:,0])*(1+R.normal(0,.10,(len(P),1)));q=horny(P,N,Bd.flow(P),hs(P)*1.08,hs(P)*1.02,c*1.1,R,lift=.09,rim=c*1.5+GD*.3,keel=.13);q['W']=one(b)(q['src']);return q
eyh=lambda c:np.hypot(c[:,1]-Y-.5,(c[:,2]-Z+2.2)/1.2)<.27
k.add('face','Scale',hc(hv,hn,hf,H,16000,lambda c:inr(c)|(eyh(c)&(np.abs(c[:,0])>.5)),'Head',0.),hc(jv,jn,jf,JW,10000,jt,'Jaw',.45))
bn=[];th=[]
for s in(1,-1):
    for i in range(17):
        z=-5.25+.24*i;x=np.interp(z,[-5.4,-5,-4.4,-2.6,-1.4],[.22,.46,.55,.70,.92]);l=(.20+.42*(np.sin(i*2.1+s)**2)*(1 if i<12 else .5))*R.uniform(.8,1.2)*(1.7 if i in(1,2,6) else 1);tr_=.085*(1.35 if i in(1,2,6) else 1);p=h(x*s,-.02,z)
        if R.rand()>.08: th.append(k.on('Head',tube([p,p+A(.05*s,-l*.5,-.03),p+A(-.03*s,-l,.12)],lambda t,tr_=tr_:tr_*(1-t)**.75+.004,lambda u,v,q:mix(flat('#8a7f5c',len(u)),flat('#d9d3bd',len(u)),ss(.05,.5,v)),6,6)))
        z+=.12;x=np.interp(z,[-5.1,-4.7,-4,-2,-1],[.18,.40,.48,.72,.9]);p=h(x*s,-.52,z)
        if i>0 and R.rand()>.08: th.append(k.on('Jaw',tube([p,p+A(.05*s,l*.45,-.02),p+A(0,l*.9,.10)],lambda t:.078*(1-t)**.75+.004,lambda u,v,q:mix(flat('#8a7f5c',len(u)),flat('#d9d3bd',len(u)),ss(.05,.5,v)),6,6)))
    for x,y,z,a,b,c_,r in((.88,.95,-1.55,1.35,1.75,.25,.20),(1.12,.62,-1.0,1.95,1.0,.65,.14),(.42,1.02,-.9,.6,1.6,.55,.13)): bn.append(k.on('Head',horn([h(s*x,y,z),h(s*(x+(a-x)*.45),y+(b-y)*.62,z+(c_-z)*.42),h(s*a,b*(1 if s>0 or r<.2 else .8),c_)],r,'#5a513c','#b5a883',rings=9,nv=24)))
    q='R' if s>0 else 'L';w=[h(s*.42,.06,-5.15),h(s*.95,-.05,-5.2),h(s*1.35,-.3,-4.7),h(s*1.9,-1,-3.7),h(s*2.05,-1.7,-2.4)]
    bn.append(k.on('Whisk'+q,tube(w[:3],lambda t:.085-.03*t,lambda u,v,p:flat('#6d6547',len(u)),6,8)));bn.append(k.on('Whisk2'+q,tube(w[2:],lambda t:.055*(1-.85*t)+.004,lambda u,v,p:flat('#6d6547',len(u)),6,14)))
    r=J['Frill'+q];ry=[]
    for j in range(8): t=j/7;a=1.15-2.1*t;l=np.interp(t,[0,.35,.7,1],[1.9,2.9,2.4,1.5]);ry.append((r+A(-.1*s,.5-1.1*t,.1),r+A(s*(.55+.4*np.cos(a))*l*.55,np.sin(a)*l,np.cos(a)*l*.72+.3)))
    for a,b in ry: sp.append(k.on('Frill'+q,tube([a,(a+b)/2+A(s*.10,0,0),b],lambda t:.055*(1-.85*t)+.004,lambda u,v,p:mix(flat('#8c7d55',len(u)),flat('#4a3a2a',len(u)),v),5,7)))
    for i in range(7):
        a,b=ry[i];c_,d=ry[i+1]
        def f(u,v): u_,v_=u[:,None],v[:,None]*.95;return (a+(b-a)*v_)*(1-u_)+(c_+(d-c_)*v_)*u_+A(s*.10,0,0)*(4*v*(1-v))[:,None]-((b-a)*(1-u_)+(d-c_)*u_)*(.24*np.sin(np.pi*u)*v*v)[:,None]
        web.append(k.on('Frill'+q,sheet(f,4,6,lambda u,v,p:mix(flat('#6a4a34',len(u)),np.repeat(FN0[None],len(u),0),np.clip(v+.6*noise(p*2,2),0,1)))))
    for g_ in range(3): # gill slits
        bn.append(k.on('S1',tube([h(s*1.03,.55-.05*g_,.55+.30*g_),h(s*1.12,.0,.42+.30*g_),h(s*.92,-.5,.55+.30*g_)],lambda t:.05*np.sin(np.pi*np.clip(t,.03,.97)),lambda u,v,p:flat('#3a1d1b',len(u)),6,10)))
k.add('web','Web',*web);k.add('rays','Horn',*sp)
# ── barnacles in crowds, mussels, weed, a rope scar
bc=[]
for z0,u0,m,r0 in((3,.10,16,.20),(3.5,.44,9,.15),(6,.38,18,.24),(10,.07,14,.2),(13,.36,10,.18),(17,.14,8,.15),(1.4,.30,7,.12)):
    for i in range(m):
        t=(z0+R.normal(0,.35))/26;u_=u0+R.normal(0,.035);r=r0*R.uniform(.35,1.);p,nn=skinp(np.array([u_]),np.array([t]),np.array([.06]));p,nn=p[0],nn[0];x=unit(np.cross(nn,A(0,0,1)));y=np.cross(nn,x)
        def f(u,v): a=u*2*np.pi;rr=r*np.interp(v,[0,.55,.62,1],[1,.52,.40,.30])*(1+.13*np.cos(a*6));hh=r*np.interp(v,[0,.55,.62,1],[0,1,1.0,.45]);return p+x*(np.cos(a)*rr)[:,None]+y*(np.sin(a)*rr)[:,None]+nn*hh[:,None]
        q=sheet(f,12,5,lambda u,v,p:mix(flat('#8f8875',len(u)),flat('#cfc8b6',len(u)),.5+.5*np.cos(u*2*np.pi*6))*np.where(v>.8,.25,1)[:,None]);
        if (q['n'][:13]@nn).mean()<-.1 or (q['n'][:13]*(q['v'][:13]-p)).sum()<0: q['i']=q['i'][:,::-1];q['n']=-q['n']
        q['W']=np.repeat(Wb(p[None]),len(q['v']),0);bc.append(q)
k.add('barnacle','Horn',*bn,*th,*bc)
wd_=[]
for b,u0 in(('Weed4',.45),('Weed8',.06)):
    i=int(b[4:]);m=70;t=(i-1+R.uniform(.0,1,m))/26;p,nn=skinp(u0+R.normal(0,.05,m),t,np.full(m,.05));c=mix(flat('#3c4a22',m),flat('#6b6a34',m),R.rand(m));wd_.append(k.on(b,fall(p,nn+A(0,0,.6),R.uniform(.7,2.4,m),R.uniform(.05,.16,m),c*.6,c,R,seg=6,rise=.4,wave=.09)))
m=60;P=h(0,-.98,-3.2)+R.normal(0,1,(m,3))*A(.35,.05,.5);c=mix(flat('#3c4a22',m),flat('#6b6a34',m),R.rand(m));wd_.append(k.on('Beard',fall(P,np.c_[R.normal(0,.3,m),-np.ones(m),R.uniform(0,.8,m)],R.uniform(.4,1.5,m),R.uniform(.04,.1,m),c*.6,c,R,seg=5,rise=.3)))
k.add('weed','Feather',*wd_)
ey=[];ld=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q]-A(.10*s,0,0);d=A(s,.12,-.5);ey.append(k.on('Eye'+q,eye(o,d,.30,('#c7b45a','#6e7a3e'),slit=(.13,.60))));ld.append(k.on('Lid'+q,lid(o,d,.325,(np.cos(1.05),0,np.sin(1.05)*s),-1.361,'#15160f','#3d3a2a',cover=(-.65,1.1),wide=1.3)));e=unit(d);x=unit(np.cross(A(0,1,0),e));y=np.cross(e,x);ld.append(k.on('Head',tube([o+e*.10+x*np.cos(t)*.315+y*np.sin(t)*.285 for t in np.linspace(0,2*np.pi,17)],lambda t:.055+.012*np.sin(t*50),lambda u,v,p:flat('#23241a',len(u))*(1+.4*noise(p*8,1))[:,None],7,34)))
tg=sheet(lambda u,v:h(0,-.44,-4.3)+np.c_[(u-.5)*.75*np.sqrt(np.maximum(.03,1-(1-v)**3)),.12*np.cos((u-.5)*3),3.2*v],8,10,lambda u,v,p:flat('#8b5550',len(u))*(1-.4*v)[:,None])
if tg['n'][:,1].mean()<0: tg['i']=tg['i'][:,::-1];tg['n']=-tg['n']
k.add('eyes','Eyes',*ey);k.add('lids','Skin',*ld,k.on('Jaw',tg));k.save()
