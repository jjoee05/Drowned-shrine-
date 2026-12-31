#!/usr/bin/env python3
"""strands(b), called by tools/folk_lean.py lean(): turns the picture on every lock of hair, beard and brow so that the strands of cloth_hair (tools/hair_bake.py) run along it. No corner moves: only where each corner lies on the sheet. Owner: characters."""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
TILE=.5 # studs of hair on one sheet: a strand is then about a hundredth of a stud
def apart(m,mid): # what looks outward and what looks along the head are laid separately, so their corners must be too (one set of coordinates for both ran the strands across some locks, like rope)
    P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);e=P[T].mean(1)-mid;low=e[:,1]<0;r=e.copy();r[low,1]=0;r/=np.maximum(np.linalg.norm(r,axis=1,keepdims=True),1e-9)
    f=np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]);f/=np.maximum(np.linalg.norm(f,axis=1,keepdims=True),1e-12);side=np.abs((f*r).sum(1))<.6
    key=T*2+side[:,None];u,i=np.unique(key.ravel(),return_inverse=True);old=u//2
    for a in list(m):
        if isinstance(m[a],np.ndarray) and a!='I': m[a]=m[a][old]
    m['I']=i.ravel().astype(np.uint32);m['_side']=(u%2).astype(bool)
GRAIN=.5 # studs of the fine grain (cloth_grain) on one sheet
def grain(b): # faces and hands: each corner lies on the sheet as seen from the side it looks to; what looks to another side has corners of its own
    for n,m in b.M.items():
        if not n.endswith('_Skin'): continue
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);f=np.abs(np.cross(P[T[:,1]]-P[T[:,0]],P[T[:,2]]-P[T[:,0]]))*[1,.9,1.15];a=f.argmax(1);u,i=np.unique((T*3+a[:,None]).ravel(),return_inverse=True);old,ax=u//3,u%3
        for k in list(m):
            if isinstance(m[k],np.ndarray) and k!='I': m[k]=m[k][old]
        m['I']=i.ravel().astype(np.uint32);p=m['POSITION'].astype(float);m['TEXCOORD_0']=(np.stack([np.where(ax==0,p[:,2],p[:,0]),np.where(ax==1,p[:,2],-p[:,1])],1)/GRAIN).astype(np.float32)
def strands(b):
    nk=b.B['Neck'][1];S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);S=S[S[:,1]>nk+.1];mid=(S.max(0)+S.min(0))/2;R=np.random.default_rng(3)
    for n,m in b.M.items():
        if not n.endswith('_Hair'): continue
        apart(m,mid)
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(3),axis=0,return_inverse=True);k=k.ravel();E=np.concatenate([k[T[:,[0,1]]],k[T[:,[1,2]]]]);c,L=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(u),len(u))),directed=False);L=L[k];UV=np.zeros((len(P),2));order=np.argsort(L,kind='stable');cut=np.flatnonzero(np.diff(L[order]))+1
        tile=TILE*(.62 if n.startswith(('brow','tash')) else .8 if n.startswith('beard') else 1)
        for q in np.split(order,cut):
            p=P[q];o=p.mean(0);d=p-o
            if len(q)<4: continue
            w,A=np.linalg.eigh(d.T@d/len(q));a=A[:,2]
            if w[2]>3.2*w[1] and w[2]<.03: # one lock: along its own length, root above
                if a[1]>0: a=-a
                v=d@a;x=d@A[:,1]+.55*(d@A[:,0]);j=R.uniform(0,1,2)
            else: # a whole head of hair in one piece: from the crown downwards, round the head
                e=p-mid;t=np.arctan2(e[:,0],-e[:,2]);v=np.where(e[:,1]>.05,np.arctan2(np.hypot(e[:,0],e[:,2]),np.maximum(e[:,1],1e-3))*.45,np.pi/2*.45-e[:,1]+.02);h=np.hypot(e[:,0],e[:,2]);side=m['_side'][q];x=np.where(side,np.where(e[:,1]>0,np.linalg.norm(e,axis=1),h),t*.42);j=(0,0) # and outwards: the side of a lock stands straight up from the head
            UV[q]=np.stack([x/tile+j[0],v/tile+j[1]],1)
        m.pop('_side',None);t=m['TEXCOORD_0'];m['TEXCOORD_0']=UV.astype(np.float32) if t.dtype!=np.float32 else UV.astype(np.float32)
