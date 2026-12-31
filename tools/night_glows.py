#!/usr/bin/env python3
# The nights' own two soft pictures, made here from numbers alone: assets/images/fx_ring.png (a glowing ring, uneven as heat is; its bright line stands at .8 of the half width) and fx_bar.png (a glow drawn out long: even along its middle, gone at both ends). White, all shape in the alpha. Owner: nights.
import numpy as np
from PIL import Image
def save(a,n):
    h,w=a.shape;o=np.full((h,w,4),255,np.uint8);o[...,3]=(np.clip(a,0,1)*255).astype(np.uint8);Image.fromarray(o).save(f'assets/images/{n}.png',optimize=True)
N=512;y,x=np.mgrid[0:N,0:N];x=(x+.5)/N*2-1;y=(y+.5)/N*2-1;r=np.hypot(x,y);t=np.arctan2(y,x)
un=1+.10*np.sin(3*t+.7)+.07*np.sin(7*t+2)+.05*np.sin(13*t+4);d=r-.8-.012*np.sin(5*t)-.008*np.sin(11*t+1)
core=np.exp(-(d/.022)**2);soft=np.where(d<0,np.exp(-(np.abs(d)/.13)**1.3),np.exp(-(np.abs(d)/.065)**1.5));fill=.10*np.clip(r/.8,0,1)**2*(d<0)
edge=np.clip((1-r)/.1,0,1);save((.62*core+.55*soft*un+fill)*edge,'fx_ring')
W,H=256,64;y,x=np.mgrid[0:H,0:W];x=(x+.5)/W*2-1;y=(y+.5)/H*2-1
s=lambda v:v*v*(3-2*v);end=s(np.clip((1-np.abs(x))/.42,0,1));v=.6*np.exp(-(y/.12)**2)+.5*np.exp(-(np.abs(y)/.36)**1.6);save(v*end*np.clip((1-np.abs(y))/.15,0,1),'fx_bar')
