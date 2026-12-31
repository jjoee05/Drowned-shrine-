# The clouds of the unicorn's night, baked once: real light walked through real vapour (our own sums, nobody's picture). Owner: nights.
# python3 tools/cloud_bake.py   → assets/images/night_clouds.png, 1024 square, eight pictures of 512 x 256:
#   rows 1-2: four clouds that float (flat underneath) · row 3: two banks, soft below, for the sea of cloud · row 4: a bank, and a rag of mist
# The moon stands ahead of the rider and above, so it is BEHIND them: bright rims, dark bellies.
import numpy as np
from scipy.ndimage import zoom,gaussian_filter,shift,label
from PIL import Image
W,H,D=512,256,150
def noise(r,sh,cell): # smooth noise, one axis after the other
    g=r.random([int(np.ceil(n/cell))+3 for n in sh]).astype(np.float32)
    for ax,n in enumerate(sh):
        p=np.arange(n)/cell+r.random();i=p.astype(int);f=(p-i).astype(np.float32);f=f*f*(3-2*f);f=f.reshape([-1 if k==ax else 1 for k in range(3)]);g=np.take(g,i,ax)*(1-f)+np.take(g,i+1,ax)*f
    return g
def fbm(r,sh,c0,o,p=.55,billow=True):
    a=0;n=0;k=1.
    for i in range(o):
        c=c0/2**i
        if c<1.6:break
        q=noise(r,sh,c);q=(q-.5)*2;q=np.abs(q)*2 if billow else q*.5+.5
        a=a+k*q;n+=k;k*=p
    return a/n
def turned(n,h,w): # the same again at a slant, so that no straight line of the grid shows
    y,x=np.mgrid[0:h,0:w];a=((y*.8+x*.6)%(h+w)).astype(int);b=((x*.8-y*.6)%(h+w)).astype(int);return n[:,a,b]
def bake(seed,kind):
    r=np.random.default_rng(seed);S=2;w,h,d=W//S,H//S,D//S*1
    z,y,x=np.mgrid[0:d,0:h,0:w].astype(np.float32);u=(x/w-.5)*2*(W/H);v=(1-y/h)*2;q=(z/d-.5)*1.5
    f=np.full((d,h,w),-9.,np.float32)
    if kind=='float':u=u*.76;v=v*.84
    lumps=[]
    if kind=='float':
        base=.42;n=40
        for i in range(n):
            px=np.clip(r.normal(0,.62),-1.3,1.3);s=(1-abs(px)/1.75);R=r.uniform(.17,.4)*s;lumps.append((px,base+R*.5+r.uniform(0,.62)*s**1.7,r.uniform(-.4,.4),R))
    elif kind=='bank':
        base=-.3
        for i in range(60):
            px=r.uniform(-1.9,1.9);R=r.uniform(.12,.34);lumps.append((px,.5+r.uniform(-.25,.5)*np.exp(-(px/1.3)**4),r.uniform(-.5,.5),R))
    else:
        base=-.5
        for i in range(12):px=r.uniform(-1.2,1.2);lumps.append((px,1+r.uniform(-.3,.3),r.uniform(-.3,.3),r.uniform(.3,.6)))
    for px,py,pz,R in lumps:f=np.maximum(f,1-np.sqrt((u-px)**2+((v-py)*(1.0))**2+(q-pz)**2)/R)
    n1=.5*(fbm(r,f.shape,30,5,.58)+turned(fbm(r,(d,h+w,h+w),34,5,.58),h,w));n2=fbm(r,f.shape,8,3,.6)
    if kind=='rag':den=np.clip(f*.5+.75*n1-.62,0,1)*.6
    else:den=np.clip((f+.95*(n1-.42)+.28*(n2-.45))*5.5,0,1)
    if kind=='float': # underneath it is ragged: lumps hang down, and it thins to nothing
        big=turned(noise(r,(d,h+w,h+w),26),h,w);mid=turned(noise(r,(d,h+w,h+w),9),h,w);hang=.42*(big[:,h//2:h//2+1,:]-.5)+.2*(mid-.5);den*=np.clip((v-base-.02+hang+.12*(n2-.5)+.10*(u/1.2)**2*-1)*4.6,0,1)
    if kind=='bank':den*=np.clip((v-.04)*4,0,1)
    den=gaussian_filter(den,.6)
    # light: from behind (far z) and above. Walk from the far side towards us
    dy=.62*(h/2)/(d/1.5)*1.0 ;K=.115*128/h if kind!='rag' else .05
    tau=np.zeros((h,w),np.float32);T=np.zeros_like(den);SK=np.zeros_like(den)
    for i in range(d-1,-1,-1):
        T[i]=tau+den[i]*.5*K*2.6;tau=shift(tau,(dy,0),order=1,mode='constant')*1.0+den[i]*K*2.6
    top=np.cumsum(den,axis=1)*K*1.5 # what the sky above still reaches
    sun=0
    for a,b in((1,1.),(.45,.42),(.18,.2)):sun=sun+a*np.exp(-T*b)*(1.0)
    pw=1-.75*np.exp(-gaussian_filter(den,1.2)*2.2) # darker creases
    sky=np.exp(-top*.6)
    moon=np.array([1.0,.97,.90]);blue=np.array([.33,.45,.80]);deep=np.array([.10,.135,.27])
    A=np.zeros((h,w));C=np.zeros((h,w,3))
    for i in range(d): # near to far
        a=1-np.exp(-den[i]*K*2.3);g=(1-A)*a
        L=(sun[i]*pw[i]*1.25)[...,None]*moon+(sky[i]*.62)[...,None]*blue+deep
        C+=g[...,None]*L;A+=g
    col=C/np.maximum(A,1e-4)[...,None];col=1-np.exp(-col*1.15)
    if kind=='bank':
        fade=np.clip((v[0]-.1)/.62,0,1);A=A*(fade*fade*(3-2*fade))
    if kind=='float': # no crumbs lying about by themselves
        lab,n=label(A>.12);big=np.bincount(lab.ravel())[1:].argmax()+1;A=A*gaussian_filter((gaussian_filter((lab==big).astype(float),3)>.08).astype(float),2)
    ex=np.clip((1-np.abs(x[0]/w-.5)*2)*6,0,1);A=A*ex*np.clip(y[0]/6,0,1)*np.clip((h-1-y[0])/4,0,1)
    im=np.dstack([np.clip(col,0,1),A]);im=np.clip(zoom(im,(S,S,1),order=1),0,1)
    return (im*255).astype(np.uint8)
if __name__=='__main__':
    O=np.zeros((1024,1024,4),np.uint8)
    for i,(s,k) in enumerate([(1,'float'),(2,'float'),(5,'float'),(9,'float'),(3,'bank'),(4,'bank'),(7,'bank'),(6,'rag')]):O[i//2*256:i//2*256+256,i%2*512:i%2*512+512]=bake(s,k)
    Image.fromarray(O).save('assets/images/night_clouds.png',optimize=True)
    b=Image.new('RGBA',(1024,1024),(38,50,88,255));b.alpha_composite(Image.fromarray(O));b.convert('RGB').save('build/shots/clouds.jpg',quality=90)
