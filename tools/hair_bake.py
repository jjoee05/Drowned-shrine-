#!/usr/bin/env python3
"""python3 tools/hair_bake.py : assets/textures/cloth_hair_c|n|r.jpg, a sheet of strands running up and down, thrown by dice: no photograph in it. Tiles both ways.
client/PeopleCloth lays it over the painted hair as it lays the weave over clothes: pale = the painted colour, dark = the gap between two strands. tools/folk_hairlay.py turns every lock so that the strands run along it. Owner: characters."""
import numpy as np,cv2,os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));N=1024;R=np.random.default_rng(12);H=np.zeros((N,N));T=np.ones((N,N))*.5;y=np.arange(N)/N*2*np.pi;X=np.arange(N)
for lay,(n,w0,w1,amp) in enumerate(((230,7,13,9),(260,5,9,14),(210,3.0,6,20),(60,2.0,3.2,40))): # broad ones underneath, fine and loose ones on top
    for _ in range(n):
        x=R.uniform(0,N)+amp*(R.normal()*np.sin(y+R.uniform(0,6.3))+.5*R.normal()*np.sin(2*y+R.uniform(0,6.3))+.2*R.normal()*np.sin(5*y+R.uniform(0,6.3)));w=R.uniform(w0,w1)*(1+.25*np.sin(y*R.integers(1,4)+R.uniform(0,6.3)));z=.18+.22*lay+R.uniform(-.10,.10);tone=R.normal(0,1)
        d=(X[None]-x[:,None]+N/2)%N-N/2;k=np.clip(1-(d/w[:,None])**2,0,1);h=z+.26*np.sqrt(k);on=(k>0)&(h>H);H=np.where(on,h,H);T=np.where(on,.5+.17*tone,T)
b=lambda a,s:cv2.GaussianBlur(np.tile(a,(1,3)),(0,0),s)[:,N:2*N]
deep=np.clip((b(H,9)-H)*2.6,0,1) # how far down between its neighbours
g=np.clip(1.02-.95*deep-.55*np.clip(.5-T,-.4,1),.22,1)
c=cv2.resize(g,(512,512),interpolation=cv2.INTER_AREA);c=c/np.percentile(c,86);c=np.clip(c,0,1)*238
h=cv2.resize(H,(512,512),interpolation=cv2.INTER_AREA);dx=(np.roll(h,-1,1)-np.roll(h,1,1))*3.0;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*3.0;n=np.dstack([-dx,dy,np.ones_like(dx)]);n/=np.linalg.norm(n,axis=2,keepdims=True)
r=np.clip(.50+.30*cv2.resize(deep,(256,256),interpolation=cv2.INTER_AREA)+.10*(.5-cv2.resize(T,(256,256),interpolation=cv2.INTER_AREA)),.34,.9)*255
w=lambda k,a:cv2.imwrite(f'assets/textures/cloth_hair_{k}.jpg',a.astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,93])
w('c',np.repeat(c[...,None],3,2));w('n',((n[...,::-1]*.5+.5)*255));w('r',np.repeat(r[...,None],3,2));print('grey %.0f, dark tenth %.0f'%(c.mean(),np.percentile(c,10)))
