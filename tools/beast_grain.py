#!/usr/bin/env python3
"""tools/beast_grain.py <body> <sheet.jpg> x,y,z  tx,ty,tz  width out.jpg [darkness]: one picture of a body as client/PeopleCloth dresses it: painted colours darkened by the sheet, laid by the body's own corners. Rest pose, one light. Owner: nights."""
import sys,json,struct,numpy as np
from PIL import Image
n,sheet,eye,to,wide,out=sys.argv[1:7];deep=float(sys.argv[7]) if len(sys.argv)>7 else 1.15
b=open(f'assets/people/{n}.glb','rb').read();l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);B=b[28+l:];T={5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8};K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def get(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];return np.frombuffer(B,T[a['componentType']],a['count']*K[a['type']],v['byteOffset']).reshape(a['count'],-1).astype(float)
S=np.asarray(Image.open(sheet).convert('L')).astype(float);S=1-np.clip((1-S/230)*deep,0,.85);h=S.shape[0]
e,t=[np.array([float(x) for x in q.split(',')]) for q in(eye,to)];f=(t-e)/np.linalg.norm(t-e);r=np.cross(f,[0,1,0]);r/=np.linalg.norm(r);u=np.cross(r,f);W=700;k=W/float(wide);im=np.zeros((W,W,3));im[:]=(.10,.12,.2);Z=np.full((W,W),1e9);L=np.array([-.4,.75,-.5]);L/=np.linalg.norm(L)
for m in j['meshes']:
    if 'dying' in m['name'] or '-on' in m['name'] or 'open' in m['name']: continue
    q=m['primitives'][0];at=q['attributes'];P=get(at['POSITION']);N=get(at['NORMAL']);C=get(at['COLOR_0'])[:,:3]/255;U=get(at['TEXCOORD_0']) if 'TEXCOORD_0' in at else None;I=get(q['indices']).astype(int).reshape(-1,3)
    d=P-e;X=np.c_[d@r*k+W/2,W/2-d@u*k,d@f];sh=.35+.65*np.abs(N@L)
    for a,b_,c in I:
        p=X[[a,b_,c]];x0,y0=np.maximum(0,np.floor(p[:,:2].min(0))).astype(int);x1,y1=np.minimum(W-1,np.ceil(p[:,:2].max(0))).astype(int)
        if x1<x0 or y1<y0 or p[:,2].min()<=0: continue
        gx,gy=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));D=(p[1,1]-p[2,1])*(p[0,0]-p[2,0])+(p[2,0]-p[1,0])*(p[0,1]-p[2,1])
        if abs(D)<1e-9: continue
        w0=((p[1,1]-p[2,1])*(gx-p[2,0])+(p[2,0]-p[1,0])*(gy-p[2,1]))/D;w1=((p[2,1]-p[0,1])*(gx-p[2,0])+(p[0,0]-p[2,0])*(gy-p[2,1]))/D;w2=1-w0-w1;z=w0*p[0,2]+w1*p[1,2]+w2*p[2,2];ok=(w0>=0)&(w1>=0)&(w2>=0)&(z<Z[y0:y1+1,x0:x1+1])
        if not ok.any(): continue
        w=np.stack([w0[ok],w1[ok],w2[ok]],1);col=(w@C[[a,b_,c]])*(w@sh[[a,b_,c]])[:,None]
        if U is not None: uv=(w@U[[a,b_,c]])%1;col=col*S[((1-uv[:,1])*h).astype(int)%h,(uv[:,0]*h).astype(int)%h][:,None]
        yy,xx=gy[ok],gx[ok];Z[yy,xx]=z[ok];im[yy,xx]=col
Image.fromarray((np.clip(im,0,1)*255).astype(np.uint8)).save(out,quality=92)
