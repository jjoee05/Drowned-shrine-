#!/usr/bin/env python3
"""python3 tools/scans/leafmask.py : assets/textures/wild_sprays_c.jpg -> wild_sprays_a.jpg, white where there is leaf, black where the sheet only holds the shade between leaves. client/RealSurfaces puts it into the picture's alpha near the eye, so needles have needles' edges.
The shade was laid by tools/scans/sprays.py as three tenths of a wide blur of the leaves: it has no detail and is dark; leaves have both. Owner: characters (for ground)."""
import cv2,numpy as np,os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../..'))
c=cv2.imread('assets/textures/wild_sprays_c.jpg').astype(np.float32)/255
B=lambda a,s:cv2.GaussianBlur(a,(0,0),s)
m=(c.max(2)>.17).astype(np.float32)
for _ in range(6):
    w=B(1-m,5)+1e-3;bg=B(c*(1-m)[...,None],5)/w[...,None];near=(B(1-m,5)>.02)  # what the shade is here, read off where there is surely no leaf
    est=np.where(near[...,None],bg,.3*B(c*m[...,None],9)/(B(m,9)[...,None]+.02))
    d=np.abs(c-est).max(2);g=c@np.float32([.11,.59,.30]);det=B(np.abs(g-B(g,1.6)),1.2)
    up=c.max(2)-est.max(2)  # the rim in shadow round a leaf is not leaf
    m=((up>.05)|((det>.016)&(up>.022))).astype(np.float32)
m=m.astype(np.uint8)
K=np.uint8([[0,1,0],[1,1,1],[0,1,0]]);m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,K)
for x,y,w,h in [(i%4*256,i//4*256,256,256) for i in range(8)]+[(0,512,256,256),(256,512,256,256),(512,512,128,256),(640,512,128,256),(768,512,256,256),(0,768,512,256),(512,768,512,256)]: cv2.rectangle(m,(x,y),(x+w-1,y+h-1),0,3) # the seams between the pictures
for i in range(7): # the twig the leaves sit on is as dark as the shade: laid again where sprays.py laid it (seed i + 1)
    P=[(i%4*256+256*(.5+.05*np.sin(t*5+i+1)),i//4*256+256*(.97-.62*t)) for t in np.linspace(0,1,12)]
    for a_,b_ in zip(P,P[1:]): cv2.line(m,tuple(int(v) for v in a_),tuple(int(v) for v in b_),1,2)
n,lab,st,_=cv2.connectedComponentsWithStats(m)
for i in range(1,n):
    if st[i,4]<30:m[lab==i]=0
a=B(m.astype(np.float32),.7);a=np.clip((a-.25)*2,0,1)
cv2.imwrite('assets/textures/wild_sprays_a.jpg',(a*255).astype(np.uint8),[cv2.IMWRITE_JPEG_QUALITY,90])
print('leaf %.0f %% of the sheet'%(a.mean()*100),os.path.getsize('assets/textures/wild_sprays_a.jpg')//1024,'KB')
v=c*a[...,None]+np.float32([.55,.42,.36])*(1-a[...,None]);cv2.imwrite('/tmp/folk/mask.jpg',(v*255).astype(np.uint8))
