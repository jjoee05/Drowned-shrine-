# The short coat of a horse or a deer: a hundred thousand hairs lying one way, laid by our own dice. Nobody's photograph. Owner: nights.
# python3 tools/coat_bake.py → assets/textures/wild_coat_{c,n,r}.jpg, 512 square, seamless; the hair lies along V
import numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates
from PIL import Image
N=512;r=np.random.default_rng(4);wrap=dict(mode='wrap')
def smooth(s):q=gaussian_filter(r.standard_normal((N,N)),s,**wrap);return q/q.std()
ang=.16*smooth(38)+.09*smooth(14) # which way it lies: nearly straight, with the small cowlicks of a living thing
y,x=np.mgrid[0:N,0:N].astype(float)
def lay(noise,L):
    a=np.zeros((N,N));w=0
    for sgn in(1,-1):
        px,py=x.copy(),y.copy()
        for i in range(L):
            t=map_coordinates(ang,[py,px],order=1,mode='grid-wrap');px+=sgn*np.sin(t);py+=sgn*np.cos(t);k=np.cos(i/L*np.pi/2)
            a+=k*map_coordinates(noise,[py,px],order=1,mode='grid-wrap');w+=k
    a/=w;return a/a.std()
fine=lay(r.standard_normal((N,N)),13);tuft=lay(gaussian_filter(r.standard_normal((N,N)),(0,1.6),**wrap),22);step=lay(gaussian_filter(r.standard_normal((N,N)),(2,4),**wrap),30)
h=.62*fine+.7*tuft+.35*step;h/=h.std()
c=.80+.075*np.clip(h,-2.6,2.2)+.022*smooth(30)
col=np.dstack([c*1.0,c*.992,c*.975]);Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save('assets/textures/wild_coat_c.jpg',quality=90)
g=gaussian_filter(h,.6,**wrap);dy=(np.roll(g,-1,0)-np.roll(g,1,0))/2;dx=(np.roll(g,-1,1)-np.roll(g,1,1))/2;n=np.dstack([-dx*.55,dy*.55,np.ones((N,N))]);n/=np.linalg.norm(n,axis=2,keepdims=True)
Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save('assets/textures/wild_coat_n.jpg',quality=92)
ro=np.clip(.60-.05*h,.35,.8);Image.fromarray((np.dstack([ro]*3)*255).astype(np.uint8)).save('assets/textures/wild_coat_r.jpg',quality=88)
