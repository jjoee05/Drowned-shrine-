# Wool: locks, each wound round itself, felted at the tips. By our own dice, nobody's photograph. Owner: nights.
# python3 tools/wool_bake.py → assets/textures/wild_wool_{c,n,r}.jpg, 512 square, seamless
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
N=512;r=np.random.default_rng(12);W=dict(mode='wrap')
def sm(s):q=gaussian_filter(r.standard_normal((N,N)),s,**W);return q/q.std()
G=19;c=N/G;P=np.array([((i+.5+r.uniform(-.42,.42))*c,(j+.5+r.uniform(-.42,.42))*c) for i in range(G) for j in range(G)]);n=len(P)
y,x=np.mgrid[0:N,0:N].astype(float);x=x+7*sm(11)+2.2*sm(4);y=y+7*sm(11)+2.2*sm(4)
D=np.full((N,N),1e9);E=np.full((N,N),1e9);I=np.zeros((N,N),int);DX=np.zeros((N,N));DY=np.zeros((N,N))
for k,(px,py) in enumerate(P):
    dx=(x-px+N/2)%N-N/2;dy=(y-py+N/2)%N-N/2;d=np.hypot(dx,dy);m=d<D;E=np.where(m,D,np.minimum(E,d));I=np.where(m,k,I);DX=np.where(m,dx,DX);DY=np.where(m,dy,DY);D=np.where(m,d,D)
hand=r.choice([-1,1],n);f=r.uniform(.62,.92,n);ph=r.uniform(0,6.28,n);hi=r.uniform(.55,1,n)
a=np.arctan2(DY,DX);curl=np.cos(D*f[I]+hand[I]*a*2+ph[I]);edge=np.clip((E-D)/9,0,1);edge=edge*edge*(3-2*edge)
fib=np.cos(D*f[I]*4.6+hand[I]*a*3+1.4*sm(2.2))
h=edge*(.75+.5*hi[I])+.26*curl*edge+.09*fib+.07*sm(1);h=gaussian_filter(h,.7,**W)
b=.53+.28*np.clip(h/1.25,0,1.15)+.035*sm(26);col=b[...,None]*np.array([1.06,1.0,.90])
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save('assets/textures/wild_wool_c.jpg',quality=91)
gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2;gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2;q=np.dstack([-gx*2.7,gy*2.7,np.ones((N,N))]);q/=np.linalg.norm(q,axis=2,keepdims=True)
Image.fromarray(((q*.5+.5)*255).astype(np.uint8)).save('assets/textures/wild_wool_n.jpg',quality=92)
Image.fromarray(np.full((N,N,3),226,np.uint8)).save('assets/textures/wild_wool_r.jpg',quality=88)
