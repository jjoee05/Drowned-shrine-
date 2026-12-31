#!/usr/bin/env python3
"""strands(b), called by tools/folk_lean.py lean(): turns the picture on every lock of hair, beard and brow so that the strands of cloth_hair (tools/hair_bake.py) run along it. No corner moves: only where each corner lies on the sheet. Owner: characters."""
import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
TILE=.5 # studs of hair on one sheet: a strand is then about a hundredth of a stud
def strands(b):
    nk=b.B['Neck'][1];S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);S=S[S[:,1]>nk+.1];mid=(S.max(0)+S.min(0))/2;R=np.random.default_rng(3)
    for n,m in b.M.items():
        if not n.endswith('_Hair'): continue
        P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(3),axis=0,return_inverse=True);k=k.ravel();E=np.concatenate([k[T[:,[0,1]]],k[T[:,[1,2]]]]);c,L=connected_components(coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(u),len(u))),directed=False);L=L[k];UV=np.zeros((len(P),2));order=np.argsort(L,kind='stable');cut=np.flatnonzero(np.diff(L[order]))+1
        tile=TILE*(.62 if n.startswith(('brow','tash')) else .8 if n.startswith('beard') else 1)
        for q in np.split(order,cut):
            p=P[q];o=p.mean(0);d=p-o
            if len(q)<4: continue
            w,A=np.linalg.eigh(d.T@d/len(q));a=A[:,2]
            if w[2]>3.2*w[1] and w[2]<1.5: # one lock: along its own length, root above
                if a[1]>0: a=-a
                v=d@a;x=d@A[:,1]+.55*(d@A[:,0]);j=R.uniform(0,1,2)
            else: # a whole head of hair in one piece: from the crown downwards, round the head
                e=p-mid;t=np.arctan2(e[:,0],-e[:,2]);v=np.where(e[:,1]>.05,np.arctan2(np.hypot(e[:,0],e[:,2]),np.maximum(e[:,1],1e-3))*.45,np.pi/2*.45-e[:,1]+.02);h=np.hypot(e[:,0],e[:,2]);x=t*.42+np.where(e[:,1]>0,np.linalg.norm(e,axis=1),h)*1.15;j=(0,0) # and outwards: the side of a lock stands straight up from the head
            UV[q]=np.stack([x/tile+j[0],v/tile+j[1]],1)
        t=m['TEXCOORD_0'];m['TEXCOORD_0']=UV.astype(np.float32) if t.dtype!=np.float32 else UV.astype(np.float32)
