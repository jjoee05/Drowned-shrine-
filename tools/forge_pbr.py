#!/usr/bin/env python3
# python3 tools/forge_pbr.py  -> build/pbr/<name>_{c,n,r}.jpg : tileable surface maps made from maths (colour, normal, roughness+metal). No photographs, nothing downloaded. Owner: forge.
import os,numpy as np,cv2
N=1024;out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','build','pbr');os.makedirs(out,exist_ok=True)
fy,fx=np.meshgrid(np.fft.fftfreq(N)*N,np.fft.rfftfreq(N)*N,indexing='ij')
def no(seed,lo,hi,beta=1.,ax=1.,ay=1.): # band-limited tileable noise, 0..1; ax/ay stretch it
    r=np.random.default_rng(seed);k=np.hypot(fx*ax,fy*ay);a=np.where((k>=lo)&(k<=hi),1/np.maximum(k,1)**beta,0);z=np.fft.irfft2(np.fft.rfft2(r.standard_normal((N,N)))*a,s=(N,N));z=(z-z.mean())/z.std();return np.clip(z*.18+.5,0,1).astype(np.float32)
def ss(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def cells(seed,n,ax=1.,ay=1.): # tileable worley: distance to nearest, gap to second, id
    r=np.random.default_rng(seed);from scipy.spatial import cKDTree
    p=r.random((n,2));q=np.concatenate([p+[i,j] for i in(-1,0,1) for j in(-1,0,1)]);g=np.stack(np.meshgrid(np.arange(N)/N,np.arange(N)/N),-1).reshape(-1,2);s=[ax,ay];d,i=cKDTree(q*s).query(g*s,k=2,workers=-1);return (d[:,0].reshape(N,N)*np.sqrt(n)).astype(np.float32),((d[:,1]-d[:,0]).reshape(N,N)*np.sqrt(n)).astype(np.float32),r.random(n)[i[:,0]%n].reshape(N,N).astype(np.float32)
def warp(h,seed,amt,f=6):
    u,v=np.meshgrid(np.arange(N,dtype=np.float32),np.arange(N,dtype=np.float32));return cv2.remap(h,(u+(no(seed,1,f)-.5)*amt)%N,(v+(no(seed+1,1,f)-.5)*amt)%N,cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)
def mixc(a,b,t):return np.array(a)*(1-t[...,None])+np.array(b)*t[...,None]
def save(name,col,h,rough,metal,strength,glow=None):
    gx=(np.roll(h,-1,1)-np.roll(h,1,1))*strength;gy=(np.roll(h,-1,0)-np.roll(h,1,0))*strength;n=np.stack([-gx,gy,np.ones_like(h)],-1);n/=np.linalg.norm(n,axis=-1,keepdims=True)
    # crevices are darker: a little cavity baked into the colour
    cav=np.clip(1+(h-cv2.GaussianBlur(np.tile(h,(3,3)),(0,0),7)[N:2*N,N:2*N])*2.2,.45,1.25);col=np.clip(col*cav[...,None],0,1)
    w=lambda f,a:cv2.imwrite(f'{out}/{name}_{f}.jpg',cv2.cvtColor((np.clip(a,0,1)*255).astype(np.uint8),cv2.COLOR_RGB2BGR),[cv2.IMWRITE_JPEG_QUALITY,93])
    if glow is not None: w('e',np.repeat(np.clip(glow,0,1)[...,None],3,-1))
    w('c',col);w('n',n*.5+.5);w('r',np.stack([np.ones_like(h),np.clip(rough,.05,1),np.clip(metal*np.ones_like(h),0,1)],-1))
one=np.ones((N,N),np.float32)
# clay: grog specks, blow holes, drag lines from the mould, hair cracks. Colours are multipliers round 1 (the piece keeps its own hue)
g=no(1,40,512,.55);b=no(2,2,20,1.1);d1,e1,i1=cells(3,3000);r0=.05+.16*i1**3;hole=ss(r0,r0*.45,warp(d1,7,5,60))*(i1>.55);d2,e2,i2=cells(4,5200);grog=ss(.34,.22,warp(d2,8,6,60))*(i2>.86);drag=no(5,30,260,.7,1,12);cr=ss(.012,.0,warp(cells(6,30)[1],7,90,30))*ss(.56,.7,no(9,2,8))
h=.5+.22*(g-.5)+.16*(b-.5)-.30*hole+.05*grog+.10*(drag-.5)-.3*cr;c=mixc([.80,.74,.69],[1.,.94,.88],ss(.2,.8,b*.55+g*.45));c=c*(1-.38*hole[...,None])*(1-.5*cr[...,None]);c*=1+.10*(grog*(i2-.8)*5)[...,None];c*=(.86+.28*no(12,1,7,1.1))[...,None]
save('clay',c,h,.86+.12*g,0,5.)
# mortar / ash: sharp sand
d,e,i=cells(21,16000);s=no(22,80,500,.1);h=.5+.35*(.5-d)*(i>.3)+.35*(s-.5);save('sand',mixc([.62,.6,.58],[1,.97,.92],np.clip(i*.6+s*.5,0,1)),h,.96*one,0,4.5)
# cast iron: sand-cast skin, pits, rust that creeps out of the pits, bare metal where hands go
p=no(31,50,420,.55);d,e,i=cells(32,2600);pit=ss(.26,.08,d)*(i>.8);ru=ss(.60,.86,.62*no(33,1,7,1.)+.38*no(39,8,200,.6)+.10*pit+.10*ss(.55,.7,no(33,1,7,1.)));sc=no(35,8,500,.4,1,60);h=.5+.16*(p-.5)-.22*pit+.10*ru*(no(36,60,400,.2)-.2)+.02*sc
c=mixc([.66,.66,.68],[.92,.92,.94],p*.6+.4*no(38,2,30));c=c*(1-.8*ru[...,None])+.8*ru[...,None]*mixc([.42,.27,.18],[.80,.50,.30],no(37,12,300,.6));save('iron',c,h,.46+.16*p+.36*ru,1-.85*ru,4.)
# wrought / hammered steel: planished facets, scale, long scratches
d,e,i=cells(41,420);f=ss(0,.9,1-d);sc=no(42,6,512,.5,1,80);sl=ss(.54,.66,no(43,4,90,.7));h=.5+.18*f+.14*sl*no(44,60,300,.2)+.10*(sc-.5);save('steel',mixc([.72,.72,.75],[1,1,1],f*.6+sc*.4)*(1-.45*sl[...,None]),h,.30+.2*sc+.4*sl,1-.6*sl,3.2)
# copper and brass: brown bloom, bright rubs, fine scratches every way, verdigris in the pits
bl=ss(.35,.68,no(51,2,24,.9));s1=no(52,8,512,.4,1,70);s2=no(53,8,512,.4,70,1);d,e,i=cells(54,700);v=ss(.35,.1,d)*(i>.85)*bl;h=.5+.07*(s1-.5)+.07*(s2-.5)+.10*(no(55,6,40)-.5)-.2*v
c=mixc([1.,1.,1.],[.42,.33,.30],bl*.85);c=c*(1-v[...,None])+v[...,None]*np.array([.35,.75,.62]);save('copper',c,h,.24+.34*bl+.12*s1+.3*v,1-.8*v,2.4)
# oak: rays, pores, year rings wandering along the board (grain runs along u)
u,vv=np.meshgrid(np.arange(N)/N,np.arange(N)/N);w=(no(61,1,5,1.2,2.5,.8)-.5)*3.2;ring=.5+.5*np.sin(2*np.pi*(vv*11+w));ring=ss(.15,.95,ring);po=ss(.60,.76,no(62,30,512,.2,1,26) if 0 else no(62,20,512,.25,26,1));fb=no(63,20,512,.35,40,1);kn=ss(.72,.9,no(64,1,4));h=.5+.22*(fb-.5)-.34*po*(.4+.6*ring)+.12*ring
c=mixc([.52,.42,.35],[1.02,.92,.80],ring*.62+fb*.38);c*=1-.5*(po*(.3+.7*ring))[...,None];c*=(.78+.44*no(65,1,8))[...,None];save('oak',c,h,.62+.2*fb+.1*po,0,5.)
# leather: pebbled grain, deep creases, polish on the high ground
d,e,i=cells(71,5200);peb=ss(0,.32,warp(e,72,10,30));cz=ss(.05,0,warp(cells(73,60)[1],74,50,16));h=.5+.34*peb-.4*cz+.12*(no(75,2,20)-.5);save('leather',mixc([.45,.40,.38],[1.,.95,.9],peb*.7+.3*no(76,2,30))*(1-.45*cz[...,None]),h,.72-.28*peb+.2*cz,0,3.6)
# stone: bedding, chisel, lichen-dull patches, cracks
b1=warp(no(81,3,120,1.0,1,3),82,50);b2=no(83,40,500,.4);d,e,i=cells(84,14);cr=ss(.02,0,warp(e,85,120,24));lay=np.floor(b1*7)/7*.5+b1*.5;h=.5+.75*(lay-.5)+.25*(b2-.5)-.5*cr;save('stone',mixc([.55,.55,.57],[1.,.96,.9],np.clip(b1*.7+b2*.35,0,1))*(1-.6*cr[...,None])*(.8+.4*no(86,1,6))[...,None],h,.74+.22*b2,0,5.5)
# charcoal: burnt wood still shows its rings and splits across them
r1=no(91,20,512,.3,30,1);sp=ss(.05,0,warp(cells(92,130,1,2.4)[1],93,14,30));h=.5+.35*(r1-.5)-.45*sp;ash=ss(.5,.72,no(94,6,200,.6));save('coal',mixc([.5,.5,.53],[1.,.98,.96],r1*.6+ash*.4)*.62*(1-.6*sp[...,None]),h,.45+.45*ash+.1*r1,0,4.5)
# heat: how unevenly a glowing thing glows (colour multiplier): dark flakes of scale, bright splits
fl=ss(.50,.74,warp(no(101,10,220,.8),102,14,40));sp=ss(.03,0,warp(cells(103,500)[1],104,14,40));f=np.clip(.95-.42*fl+.12*sp+.75*(no(105,2,40,.9)-.5),.22,1.25)/1.25;save('heat',np.stack([f**.6,f**1.15,f**1.5],-1),.5-.12*fl,.9*one,0,3.)
# ember: ash skin over burning wood. The glow lives in the splits and dies out toward the middle of each plate
d,g1,i1=cells(111,150,1,1.7);g1=warp(g1,112,26,24);g2=warp(cells(113,900,1,1.5)[1],114,16,40);fb=no(115,20,512,.3,24,1);pat=no(116,2,16,.9);wide=.05+.30*ss(.35,.75,pat)
gl=ss(wide,wide*.12,g1)*.95+.55*ss(.09,.0,g2)*ss(.3,.7,pat);gl=np.clip(gl*(.75+.5*fb)+.10*ss(.55,.8,pat),0,1);ash=ss(.45,.7,no(117,10,220,.7)+.12*(g1-.3));h=.5+.5*ss(0,.3,g1)-.2+.2*(fb-.5)+.10*ash*(no(118,80,500,.2)-.3)
save('ember',mixc([.16,.15,.15],[.78,.74,.70],ash*(.55+.45*fb)),h,.92-.2*(1-ash),0,4.5,gl)
# mica: thin flakes, smoke stains creeping in, hair crazing
f1=warp(np.floor(no(121,1,14,1.)*9)/9,122,20,30);st=ss(.42,.8,no(123,1,10,1.1));cz=ss(.02,0,warp(cells(124,120)[1],125,20,30));save('mica',mixc([1.,.93,.84],[.40,.22,.12],np.clip(st*.8+cz*.6,0,1)),.5+.12*f1-.1*cz,.16+.35*st,0,2.5,np.clip((.35+.9*f1)*(1-.75*st)*(1-.6*cz),0,1))
print(len(os.listdir(out)),'maps')
