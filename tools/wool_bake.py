# Wool: fine crimped hair that turns on itself every inch, soft all over; the clumps are in the shape (art/models/night_sheep.mjs). By our own dice, nobody's photograph. Owner: nights.
# python3 tools/wool_bake.py → assets/textures/wild_wool_{c,n,r}.jpg, 512 square, seamless
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
N=512;r=np.random.default_rng(12);W=dict(mode='wrap')
def sm(s):q=gaussian_filter(r.standard_normal((N,N)),s,**W);return q/q.std()
from scipy.ndimage import map_coordinates
y,x=np.mgrid[0:N,0:N].astype(float);ang=1.5*sm(30)+1.1*sm(12)+.35*sm(5) # wool never lies one way: it turns on itself every inch
def lay(noise,L):
    a=np.zeros((N,N));w=0
    for sgn in(1,-1):
        px,py=x.copy(),y.copy()
        for i in range(L):
            t=map_coordinates(ang,[py,px],order=1,mode='grid-wrap');px+=sgn*np.sin(t);py+=sgn*np.cos(t);k=np.cos(i/L*np.pi/2);a+=k*map_coordinates(noise,[py,px],order=1,mode='grid-wrap');w+=k
    a/=w;return a/a.std()
fine=lay(r.standard_normal((N,N)),9);lock=lay(gaussian_filter(r.standard_normal((N,N)),2.2,**W),16);soft=sm(13)
h=.36*fine+.62*lock+.55*soft
b=.80+.045*np.clip(h,-2.4,2)+.02*sm(30);col=b[...,None]*np.array([1.04,1.0,.92])
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save('assets/textures/wild_wool_c.jpg',quality=91)
h=gaussian_filter(h,.8,**W);gx=(np.roll(h,-1,1)-np.roll(h,1,1))/2;gy=(np.roll(h,-1,0)-np.roll(h,1,0))/2;q=np.dstack([-gx*.8,gy*.8,np.ones((N,N))]);q/=np.linalg.norm(q,axis=2,keepdims=True)
Image.fromarray(((q*.5+.5)*255).astype(np.uint8)).save('assets/textures/wild_wool_n.jpg',quality=92)
Image.fromarray(np.full((N,N,3),226,np.uint8)).save('assets/textures/wild_wool_r.jpg',quality=88)
