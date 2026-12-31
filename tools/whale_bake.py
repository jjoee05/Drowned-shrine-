# A whale's wet skin: slate, cloudy under the surface, creased along the body, scratched, with the pale rings old barnacles leave. By our own dice, nobody's photograph. Owner: nights.
# python3 tools/whale_bake.py → assets/textures/wild_whale_{c,n,r}.jpg, 512 square, seamless; the body runs along V
import numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates
from PIL import Image
N=512;r=np.random.default_rng(9);wrap=dict(mode='wrap')
def sm(s):q=gaussian_filter(r.standard_normal((N,N)),s,**wrap);return q/q.std()
def st(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
cloud=.6*sm(34)+.4*sm(13)+.25*sm(5)
pore=sm(.9)
yy,xx=np.mgrid[0:N,0:N].astype(float);wx,wy=9*sm(24),9*sm(24)
cr=sm((3,16));cr=map_coordinates(cr,[yy+wy,xx+wx],order=1,mode='grid-wrap');crease=np.exp(-(cr/.14)**2) # fine folds across the body
h=-.9*crease+.22*pore+.3*cloud;pale=np.zeros((N,N));cut=np.zeros((N,N))
def dist(px,py):
    dx=(xx-px+N/2)%N-N/2;dy=(yy-py+N/2)%N-N/2;return dx,dy
for i in range(46): # single long scratches, a little bent
    dx,dy=dist(r.uniform(0,N),r.uniform(0,N));a=r.normal(0,.7);L=r.uniform(25,120);u=dx*np.sin(a)+dy*np.cos(a);v=dx*np.cos(a)-dy*np.sin(a)+r.uniform(-.0018,.0018)*u*u
    m=np.exp(-(v/r.uniform(.7,1.5))**2)*st(1,.7,abs(u)/L)*r.uniform(.35,.9);pale=np.maximum(pale,m);cut=np.maximum(cut,m)
for i in range(4): # rakes: five teeth at once
    dx0,dy0=dist(r.uniform(0,N),r.uniform(0,N));a=r.normal(0,.9);L=r.uniform(50,95)
    for j in range(5):
        u=dx0*np.sin(a)+dy0*np.cos(a);v=dx0*np.cos(a)-dy0*np.sin(a)+(j-2)*11+.0016*u*u;m=np.exp(-(v/1.9)**2)*st(1,.6,abs(u+7*(j%3))/L)*.95;pale=np.maximum(pale,m);cut=np.maximum(cut,m)
for i in range(17): # rings
    dx,dy=dist(r.uniform(0,N),r.uniform(0,N));R=r.uniform(4,12);d=np.hypot(dx,dy*r.uniform(.85,1.15))+1.2*sm(4);pale=np.maximum(pale,(.75*np.exp(-((d-R)/1.7)**2)+.28*st(R,R*.6,d))*r.uniform(.5,1));h-=.5*np.exp(-((d-R*.7)/2.5)**2)
h-=.8*cut
speck=st(2.1,2.9,sm(1.5))*st(.1,1.2,sm(22))
b=.40+.075*cloud-.10*crease+.018*pore+.10*st(.6,1.6,cloud);b=np.clip(b,.16,.75);p=np.clip(pale*.75+speck*.5,0,1)[...,None]
col=b[...,None]*np.array([1.12,1.08,1.02]);col=col*(1-p)+np.array([.95,.93,.88])*p
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save('assets/textures/wild_whale_c.jpg',quality=91)
g=gaussian_filter(h,.8,**wrap);dy=(np.roll(g,-1,0)-np.roll(g,1,0))/2;dx=(np.roll(g,-1,1)-np.roll(g,1,1))/2;n=np.dstack([-dx*1.5,dy*1.5,np.ones((N,N))]);n/=np.linalg.norm(n,axis=2,keepdims=True)
Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save('assets/textures/wild_whale_n.jpg',quality=92)
ro=np.clip(.30+.05*cloud+.12*crease+.25*pale,.18,.8);Image.fromarray((np.dstack([ro]*3)*255).astype(np.uint8)).save('assets/textures/wild_whale_r.jpg',quality=88)
