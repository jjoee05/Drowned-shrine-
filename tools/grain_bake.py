#!/usr/bin/env python3
"""python3 tools/grain_bake.py : assets/textures/cloth_grain_c|n|r.jpg, a very fine leathery grain thrown by dice: dots, and lines that join them. A grey surface like kid glove; no picture of anything or anybody. Tiles both ways. client/PeopleCloth lays it over faces and hands so that they are not porcelain. Owner: characters."""
import numpy as np,cv2,os
from scipy.spatial import cKDTree
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));N=1024;R=np.random.default_rng(31)
def net(n,sx=1.): # distance to the nearest dot, and to the line half way to the second
    p=R.uniform(0,N,(n,2));q=np.concatenate([p+[i*N,j*N] for i in(-1,0,1) for j in(-1,0,1)]);t=cKDTree(q*[1,sx]);g=np.stack(np.meshgrid(np.arange(N),np.arange(N),indexing='ij'),-1).reshape(-1,2)*[1,sx];d,_=t.query(g,k=2,workers=-1);return d[:,0].reshape(N,N),(d[:,1]-d[:,0]).reshape(N,N)
def cloud(s): a=R.normal(size=(N,N));b=cv2.GaussianBlur(np.tile(a,(3,3)),(0,0),s)[N:2*N,N:2*N];return b/b.std()
d1,e1=net(5200);d2,e2=net(1500,1.25);H=np.zeros((N,N))
H-=.55*np.exp(-(d1/2.1)**2)*np.clip(.75+.35*cloud(60),0,1.4) # the dots
H-=.30*np.exp(-(e1/1.6)**2);H-=.34*np.exp(-(e2/2.0)**2);H+=.10*cloud(3.0)+.12*cloud(9)
s=lambda a,n:cv2.resize(a,(n,n),interpolation=cv2.INTER_AREA)
c=np.clip(1+.16*np.minimum(H,0)+.022*cloud(34)+.02*cloud(8),0,1);c=s(c/np.percentile(c,72),512).clip(0,1)*236
h=s(H,512);dx=(np.roll(h,-1,1)-np.roll(h,1,1))*.46;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*.46;n=np.dstack([-dx,dy,np.ones_like(dx)]);n/=np.linalg.norm(n,axis=2,keepdims=True)
r=s(np.clip(.56+.05*cloud(40)-.10*np.minimum(H,0),.40,.85),256)*255
w=lambda k,a:cv2.imwrite(f'assets/textures/cloth_grain_{k}.jpg',a.astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,93])
w('c',np.repeat(c[...,None],3,2));w('n',(n[...,::-1]*.5+.5)*255);w('r',np.repeat(r[...,None],3,2));print('grey %.0f, dark tenth %.0f'%(c.mean(),np.percentile(c,10)))
