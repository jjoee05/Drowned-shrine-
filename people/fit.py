"""Clothes, hair, eyes and brows from the MakeHuman community (CC0 items only) put on a body from body.py: each .mhclo vertex hangs from three body vertices, before the body is posed, and takes their
bone weights with it. fit(b, folder) -> dict(v, f, uv, fuv, W (n x bones), hide). Owner: people."""
import numpy as np, os, glob
WARD=os.environ.get('WARD','/tmp/mh/makehuman-threejs/data/wardrobe')
def pose(b,v,Wm,names):
    """linear blend with the same turns body() gave the limbs. v in posed-space axes (x and z flipped), before scale"""
    out=np.zeros_like(v);acc=np.zeros(len(v))
    for i,k in enumerate(names):
        w=Wm[:,i]
        if k in b['T']: R,o,p=b['T'][k];q=(v-o)@R.T+p
        else: q=v
        out+=q*w[:,None];acc+=w
    acc[acc==0]=1;return (out/acc[:,None]-b['o'])*b['scale']
def obj(path):
    v=[];vt=[];f=[];ft=[]
    for l in open(path):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': vt.append([float(x) for x in p[1:3]])
        elif p[0]=='f':
            a=[q.split('/') for q in p[1:]];f.append([int(q[0])-1 for q in a]);ft.append([int(q[1])-1 for q in a])
    return np.array(v),np.array(vt),f,ft
def fit(b,item,offset=0):
    d=f'{WARD}/{item}';mh=glob.glob(d+'/*.mhclo')[0];txt=open(mh).read()
    assert 'AGPL' not in txt, item+' is not CC0'
    raw=b['raw'];sc=np.ones(3);rows=[];hide=[];mode='';ob=None
    for l in txt.split('\n'):
        p=l.split()
        if not p or p[0][0]=='#': continue
        if p[0] in('x_scale','y_scale','z_scale'): i='xyz'.index(p[0][0]);sc[i]=abs(raw[int(p[1])][i]-raw[int(p[2])][i])/float(p[3])
        elif p[0]=='obj_file': ob=p[1]
        elif p[0] in('verts','weights','delete_verts'): mode=p[0]
        elif mode=='verts' and (p[0].isdigit()): rows.append([float(x) for x in p]) if len(p)==9 else rows.append([float(p[0])]*3+[1,0,0,0,0,0])
        elif mode=='delete_verts':
            q=l.replace('-',' - ').split();i=0
            while i<len(q):
                if i+2<len(q) and q[i+1]=='-': hide+=list(range(int(q[i]),int(q[i+2])+1));i+=3
                else: hide.append(int(q[i]));i+=1
    r=np.array(rows);ix=r[:,:3].astype(int);w=r[:,3:6];v=(raw[ix]*w[...,None]).sum(1)+r[:,6:9]*sc
    names=sorted(b['W']);Wb=np.stack([b['W'][k] for k in names],1);wn=np.clip(w,0,None);wn/=np.maximum(wn.sum(1,keepdims=True),1e-6);W=(Wb[ix]*wn[...,None]).sum(1);W/=np.maximum(W.sum(1,keepdims=True),1e-6)
    v=v*np.array([-1,1,-1]);_,uv,f,ft=obj(f'{d}/{ob}')
    return dict(v=pose(b,v,W,names),f=[q[::1] for q in f],uv=uv,fuv=ft,W=W,names=names,hide=hide,item=item)
