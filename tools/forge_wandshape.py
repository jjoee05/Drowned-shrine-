#!/usr/bin/env python3
"""python3 tools/forge_wandshape.py  -> assets/images/ui_wand_<x>_wood.png and _fit.png (the wand itself, lit from above; wood in greys, to be tinted) and src/client/UI/WandShapes.luau : the side view of every wand model as a few dozen slices, for Draw.wand (book, workbench, labels, notebook). Owner: furnace chat.
Run `node art/build.mjs` first. A slice = x0, x1, y0, y1 (in wand lengths; x from pommel to tip, y down, 0 = axis), what it is made of, how it catches the light."""
import json,glob,os,numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));W=900;out={}
from PIL import Image
def paint(n,d,z1,L,a,y0,y1):
    """a proper picture: twice the size, smooth normals, the shade the model carries, then halved"""
    c,s=np.cos(np.radians(a)),np.sin(np.radians(a));w=2048;y0-=.004;y1+=.004;h=int(round((y1-y0)*w/2))*2;l=np.array([-.25,-.8,.55]);l/=np.linalg.norm(l);res={k:np.zeros((h,w,4)) for k in('wood','fit')};zb=np.full((h,w),-9.);who=np.zeros((h,w),int);col=np.zeros((h,w,3))
    for p in d['pieces']:
        t=np.array(p['p'],float).reshape(-1,3,3)+np.array(p['pos']);nn=np.array(p['n'],float).reshape(-1,3,3);cc=np.array(p['c'],float).reshape(-1,3);k=1 if p.get('slot')=='wood' else 3 if p.get('slot')=='core' else 2;base=np.array([int(p['color'][i:i+2],16)/255 for i in(1,3,5)]) if k==2 else np.ones(3);met=p['mat'] in('Metal','Foil')
        X=(z1-t[...,2])/L*w;Y=(-(t[...,0]*s+t[...,1]*c)/L-y0)*w;D=t[...,0]*c-t[...,1]*s;NN=np.stack([-nn[...,2],-(nn[...,0]*s+nn[...,1]*c),nn[...,0]*c-nn[...,1]*s],-1)
        for i in range(len(t)):
            x,y=X[i],Y[i];gx,gy=np.meshgrid(np.arange(max(0,int(x.min())),min(w-1,int(np.ceil(x.max())))+1),np.arange(max(0,int(y.min())),min(h-1,int(np.ceil(y.max())))+1))
            A=(y[1]-y[2])*(x[0]-x[2])+(x[2]-x[1])*(y[0]-y[2])
            if gx.size==0 or abs(A)<1e-9:continue
            u=((y[1]-y[2])*(gx+.5-x[2])+(x[2]-x[1])*(gy+.5-y[2]))/A;v=((y[2]-y[0])*(gx+.5-x[2])+(x[0]-x[2])*(gy+.5-y[2]))/A;o=1-u-v;ins=(u>=-.001)&(v>=-.001)&(o>=-.001)
            if not ins.any():continue
            u,v,o,r,q=u[ins],v[ins],o[ins],gy[ins],gx[ins];dep=u*D[i][0]+v*D[i][1]+o*D[i][2];ok=dep>zb[r,q]
            if not ok.any():continue
            u,v,o,r,q=u[ok],v[ok],o[ok],r[ok],q[ok];zb[r,q]=dep[ok];who[r,q]=k;N=u[:,None]*NN[i][0]+v[:,None]*NN[i][1]+o[:,None]*NN[i][2];N/=np.linalg.norm(N,axis=1)[:,None]+1e-9;N*=np.where(N[:,2:]<0,-1,1)
            df=np.clip(N@l,0,1);rf=np.clip(2*(N@l)*N[:,2]-l[2],0,1);sh=u*cc[i][0]+v*cc[i][1]+o*cc[i][2];lum=(.34+.14*np.clip(-N[:,1],-1,1)+.62*df)*(.35+.65*np.clip(sh,0,1.1));sp=(rf**(26 if met else 14))*(.7 if met else .05)
            col[r,q]=np.clip(base*lum[:,None]*(1.15 if k==2 else 1)+sp[:,None],0,1)
    # grain: long wandering streaks and a few pores, in the wood only
    g=np.random.default_rng(sum(map(ord,n)));yy,xx=np.mgrid[0:h,0:w];up=lambda a,b:np.asarray(Image.fromarray(g.random((max(2,a),max(2,b))).astype(np.float32)).resize((w,h),Image.BICUBIC));ln=.6*up(h//5,w//150)+.4*up(h//3,w//60);wv=(yy+14*up(3,9)).astype(int)%h;ln=np.take_along_axis(ln,wv,0);gr=1-.34*np.clip((ln-.52)/.2,0,1)-.3*(up(h//3,w//22)>.86);m=who==1;col[m]*=gr[m][:,None]
    res['core']=np.zeros((h,w,4));big=(who==3).mean()>.004
    for k,ids in(('wood',(1,)),('fit',(2,)))+((('core',(3,)),) if big else ()):
        im=res[k];m=np.isin(who,ids);im[m,:3]=col[m];im[m,3]=1;pm=im.copy();pm[...,:3]*=pm[...,3:];pm=pm.reshape(h//2,2,w//2,2,4).mean((1,3));pm[...,:3]/=np.maximum(pm[...,3:],1e-6)
        if k!='fit':g=pm[...,:3].mean(-1);v=np.percentile(g[pm[...,3]>.5],96);pm[...,:3]=np.clip(g/v,0,1)[...,None]
        Image.fromarray((np.clip(pm,0,1)*255+.5).astype(np.uint8),'RGBA').save(f'assets/images/ui_{n}_{k}.png',compress_level=9)
    return y0,y1,big
for f in sorted(glob.glob('build/geo/wand_?.json')+glob.glob('build/geo/wand_[a-z][a-z].json')):
    n=os.path.basename(f)[:-5];fine=f.replace('.json','_fine.json');d=json.load(open(fine if os.path.exists(fine) else f));V=[];K=[];kinds=[]
    for p in d['pieces']:
        k=p.get('slot') if p.get('slot') in('wood','core') and p['id'] not in('buds',) else p['color']
        if p.get('slot')=='metal':k=p['color']
        if k not in kinds:kinds.append(k)
        t=np.array(p['p'],float).reshape(-1,3,3)+np.array(p['pos']);V.append(t);K.append(np.full(len(t),kinds.index(k)))
    V=np.concatenate(V);K=np.concatenate(K);z1,z0=V[...,2].max(),V[...,2].min();L=z1-z0;best=None
    for a in np.arange(0,180,15): # the side that shows the most of it
        c,s=np.cos(np.radians(a)),np.sin(np.radians(a));y=V[...,0]*s+V[...,1]*c;h=np.histogram2d(((z1-V[...,2])/L*60).ravel(),y.ravel(),bins=[60,np.linspace(-.6,.6,90)])[0];sc=(h>0).sum()
        if best is None or sc>best[0]:best=(sc,a)
    a=best[1];c,s=np.cos(np.radians(a)),np.sin(np.radians(a));X=(z1-V[...,2])/L*W;Y=-(V[...,0]*s+V[...,1]*c)/L*W;D=V[...,0]*c-V[...,1]*s;H=400
    zb=np.full((H,W+1),-9.);kb=np.full((H,W+1),-1)
    for i in range(len(V)): # small triangles: plain rasteriser
        x,y,q=X[i],Y[i]+H/2,D[i];x0,x1,y0,y1=int(x.min()),int(np.ceil(x.max())),int(y.min()),int(np.ceil(y.max()));gx,gy=np.meshgrid(np.arange(max(0,x0),min(W,x1)+1),np.arange(max(0,y0),min(H-1,y1)+1))
        if gx.size==0:continue
        A=(y[1]-y[2])*(x[0]-x[2])+(x[2]-x[1])*(y[0]-y[2])
        if abs(A)<1e-9:continue
        l=((y[1]-y[2])*(gx-x[2])+(x[2]-x[1])*(gy-y[2]))/A;m=((y[2]-y[0])*(gx-x[2])+(x[0]-x[2])*(gy-y[2]))/A;o=1-l-m;e=-.02-.35/max(1,min(x1-x0,y1-y0));ins=(l>=e)&(m>=e)&(o>=e);dep=l*q[0]+m*q[1]+o*q[2]
        r,cx=gy[ins],gx[ins];dd=dep[ins];ok=dd>zb[r,cx];zb[r[ok],cx[ok]]=dd[ok];kb[r[ok],cx[ok]]=K[i]
    cols=[]
    N=100
    for j in range(N): # each column: runs of one material from top to bottom
        q=kb[:,int(j*W/N):int((j+1)*W/N)];lab=np.array([np.bincount(r[r>=0]).argmax() if (r>=0).mean()>.45 else -1 for r in q]);runs=[];i=0
        while i<H:
            if lab[i]<0:i+=1;continue
            e=i
            while e<H and lab[e]==lab[i]:e+=1
            runs.append([lab[i],i,e]);i=e
        # specks go to their neighbour
        m=[]
        for r in runs:
            if m and (r[2]-r[1]<4 or m[-1][2]-m[-1][1]<4) and r[1]-m[-1][2]<=2:
                if r[2]-r[1]>m[-1][2]-m[-1][1]:m[-1][0]=r[0]
                m[-1][2]=r[2]
            else:m.append(r)
        cols.append([r for r in m if r[2]-r[1]>=3])
    S=[];live=[]
    for j,cl in enumerate(cols+[[]]): # join equal neighbours into longer slices
        nx=[]
        for k,a0,b0 in cl:
            hit=next((s for s in live if s['k']==k and abs(s['a']-a0)<=1.6 and abs(s['b']-b0)<=1.6 and s['n']<6),None)
            if hit:live.remove(hit);w=hit['n'];hit.update(a=(hit['a']*w+a0)/(w+1),b=(hit['b']*w+b0)/(w+1),n=w+1);nx.append(hit)
            else:nx.append(dict(k=k,a=a0,b=b0,n=1,j=j))
        S+=live;live=nx
    S=[s for s in S if s['n']*(s['b']-s['a'])>=5];S.sort(key=lambda s:(s['j'],s['a']))
    P=paint(n,d,z1,L,a,(min(s['a'] for s in S)-H/2)/W,(max(s['b'] for s in S)-H/2)/W)
    h=max(s['b'] for s in S)-min(s['a'] for s in S);out[n]=dict(kinds=kinds,rune=round(z1/L,3),h=h/W,pic=P,mid=((max(s['b'] for s in S)+min(s['a'] for s in S))/2-H/2)/W,S=[(s['j']/N,(s['j']+s['n'])/N,(s['a']-H/2)/W,(s['b']-H/2)/W,s['k']+1) for s in S])
num=lambda v:f'{v:.4f}'.rstrip('0').rstrip('.').replace('-0.','-.').replace('0.','.',1) if abs(v)<1 and v else f'{v:g}'
t='--!strict\n-- GENERATED by tools/forge_wandshape.py from the wand models. Do not edit. kinds: "wood", "core" or a colour; rune = where the burnt rune sits; h = full height, mid = its middle, y0 and y1 = top and bottom of the picture (in lengths)\n-- s = flat list: x0, x1, y0, y1, kind, ...\nlocal W: { [string]: { kinds: { string }, rune: number, h: number, mid: number, y0: number, y1: number, core: boolean, s: { number } } } = {\n'
for n,o in out.items():t+=f'\t{n} = {{ kinds = {{ '+', '.join(f'"{k}"' for k in o['kinds'])+f' }}, rune = {o["rune"]}, h = {o["h"]:.4f}, mid = {o["mid"]:.4f}, y0 = {o["pic"][0]:.4f}, y1 = {o["pic"][1]:.4f}, core = {str(bool(o["pic"][2])).lower()}, s = {{ '+', '.join(', '.join(num(v) for v in s) for s in o['S'])+' } },\n'
open('src/client/UI/WandShapes.luau','w').write(t+'}\nreturn W\n');print({n:(len(o['S']),round(o['h'],3),o['kinds']) for n,o in out.items()})
