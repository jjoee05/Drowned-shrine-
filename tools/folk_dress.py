"""Heads seen from one metre: hair is combed into locks, a linen cap is gathered cloth and not a balloon, a scarf is wound wool and not a slab. Called by tools/folk_smile.py (the same one step in deploy).
Only the shape and the painted corner colours of finished bodies change: no pictures, nothing downloaded, the same every time. Owner: characters."""
import json,struct,numpy as np
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32,5120:np.int8,5122:np.int16};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4)
def h1(n): x=np.sin(n*127.1+311.7)*43758.5453;return x-np.floor(x)
def n1(x,s=0): i=np.floor(x);f=x-i;f=f*f*(3-2*f);return h1(i+s*57.3)*(1-f)+h1(i+1+s*57.3)*f
def n2(x,y,s=0):
    j=np.floor(y);g=y-j;g=g*g*(3-2*g);return n1(x,s+j*3.17)*(1-g)+n1(x,s+(j+1)*3.17)*g
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
OVER=None
def dress(b):
    """b = bytearray of a .glb, changed in place"""
    l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);o=28+l;N=j['nodes'];par={c:i for i,x in enumerate(N) for c in x.get('children',[])}
    def acc(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];return np.ndarray((a['count'],NC[a['type']]),CT[a['componentType']],b,o+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v['byteStride'],np.dtype(CT[a['componentType']]).itemsize) if v.get('byteStride') else None)
    def at(n):
        i=next(k for k,x in enumerate(N) if x['name']==n);p=np.zeros(3)
        while i is not None: p=p+np.array(N[i].get('translation',[0,0,0]));i=par.get(i)
        return p
    head=at('Head');seed=sum(map(ord,str(j['meshes'][0]['name'])+str(len(b))))%997;G={}
    for m in j['meshes']:
        n=m['name'];k='hair' if n.startswith('hair') else 'cap' if n.startswith('hat_Linen') else 'scarf' if n.startswith('scarf') else None
        if k: G.setdefault(k,[]).append(m['primitives'][0])
    hats=[acc(m['primitives'][0]['attributes']['POSITION']) for m in j['meshes'] if m['name'].startswith(('hat','band'))];rim=min((h[:,1].min() for h in hats),default=99)
    # cheeks like balloons (Moll): below the eyes no face is wider than it is at the eyes
    eye=at('EyeR')[1];F=[acc(m['primitives'][0]['attributes']['POSITION']) for m in j['meshes'] if m['name'].startswith('head')]
    if F and j['asset'].get('generator')!='folk_kin':
        A=np.concatenate(F);A=A[A[:,2]<at('EyeR')[2]+.17];w0=np.abs(A[np.abs(A[:,1]-eye-.15)<.05][:,0]).max();ys=np.arange(eye-.46,eye+.03,.01) # the face in front of the ears, against its own forehead
        W=np.array([np.abs(A[np.abs(A[:,1]-y)<.03][:,0]).max() if (np.abs(A[:,1]-y)<.03).any() else 0 for y in ys]);lim=w0*np.interp(ys-eye,[-.46,-.36,-.30,-.24,-.18,-.10,0],[.55,.66,.80,.90,.97,1.0,1.02]);over=np.clip(1-lim/np.maximum(W,1e-6),0,.5)
        over=over*ss(eye-.06,eye-.16,ys)
        if OVER is not None: OVER.append(float(over.max()))
        if over.max()>.28: # Moll alone
            over=np.convolve(np.pad(over,4,mode='edge'),np.ones(9)/9,'valid')
            H=[m['primitives'][0] for m in j['meshes'] if m['name'].startswith('head')];o_=np.cumsum([0]+[len(q) for q in F]);TT=np.concatenate([acc(p['indices']).reshape(-1,3).astype(int)+o_[i] for i,p in enumerate(H)]);PP=np.concatenate(F).astype(float);_,ww=np.unique(np.round(PP,4),axis=0,return_inverse=True);ww=ww.ravel()
            def light(P):
                q=np.zeros((ww.max()+1,3));q[ww]=P;t=ww[TT];f=np.cross(q[t[:,1]]-q[t[:,0]],q[t[:,2]]-q[t[:,0]]);n=np.zeros_like(q)
                for e_ in range(3): np.add.at(n,t[:,e_],f)
                return (n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9))[ww]
            l0=light(PP)
            for q in F:
                k=np.interp(q[:,1],ys,over,left=over[0],right=0)*ss(.045,.17,np.abs(q[:,0]))*ss(eye-.60,eye-.44,q[:,1]);q[:,0]=q[:,0]*(1-k);z=k*.55*ss(-.05,-.30,q[:,2]-head[2]);q[:,2]=q[:,2]*(1-z*1.15)+head[2]*z*1.15
            l1=light(np.concatenate(F).astype(float));N0=[acc(p['attributes']['NORMAL']) for p in H];sg=np.sign((l0*np.concatenate(N0)).sum(1).mean()) or 1
            for i,N_ in enumerate(N0): g=1 if N_.dtype==np.float32 else np.iinfo(N_.dtype).max;a=N_.astype(float)/g+sg*(l1-l0)[o_[i]:o_[i+1]];a/=np.maximum(np.linalg.norm(a,axis=1,keepdims=True),1e-9);N_[:]=a.astype(N_.dtype) if g==1 else np.round(a*g).astype(N_.dtype)
    # a shawl is drawn close round the neck: no dark ring to look down into
    nk=at('Neck')
    for m in j['meshes']:
        if m['name'].startswith('shawl'):
            q=acc(m['primitives'][0]['attributes']['POSITION']);dx,dz=q[:,0]-nk[0],q[:,2]-nk[2]-.02;r=np.hypot(dx,dz);neckline=np.array([q[:,1][np.abs(np.arctan2(np.sin(f),np.cos(f)))<.3].max() for f in (np.arctan2(dx,dz)-c for c in np.linspace(-np.pi,np.pi,25))]);top=np.interp(np.arctan2(dx,dz),np.linspace(-np.pi,np.pi,25),neckline);k=ss(top-.075,top-.004,q[:,1])*np.clip((r-.27)/np.maximum(r,1e-6),0,1)*.72;q[:,0]-=dx*k;q[:,2]-=dz*k;q[:,1]+=.10*k
    for kind,L in G.items():
        A=[(p,acc(p['attributes']['POSITION']),acc(p['attributes']['NORMAL']),acc(p['attributes']['COLOR_0']) if 'COLOR_0' in p['attributes'] else None,acc(p['indices']).reshape(-1,3).astype(int)) for p in L]
        off=np.cumsum([0]+[len(a[1]) for a in A]);P=np.concatenate([a[1] for a in A]).astype(float);T=np.concatenate([a[4]+off[i] for i,a in enumerate(A)])
        _,w=np.unique(np.round(P,4),axis=0,return_inverse=True);w=w.ravel();nw=w.max()+1
        def normals(Q):
            q=np.zeros((nw,3));c=np.bincount(w,minlength=nw)[:,None];np.add.at(q,w,Q);q/=c;t=w[T];f=np.cross(q[t[:,1]]-q[t[:,0]],q[t[:,2]]-q[t[:,0]]);n=np.zeros((nw,3))
            for e in range(3): np.add.at(n,t[:,e],f)
            return (n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9))[w]
        n0=normals(P);old=np.concatenate([a[2] for a in A]).astype(float);flip=np.sign((n0*old).sum(1).mean()) or 1;n0=n0*flip
        c=P[:,[0,2]].mean(0);rel=P-np.array([c[0],0,c[1]]);y=P[:,1];top=y.max();shade=np.ones(len(P));Q=P.copy()
        if kind in('hair','beard'): # locks: they fall from the crown, wander a little, and part from one another; a thick one here, a thin one there
            r=np.hypot(rel[:,0],rel[:,2]);phi=np.arctan2(rel[:,0],-rel[:,2]);fall=(top-y)
            warp=.35*(n2(phi*2+40,fall*2.2,seed)-.5)+.12*np.sin(fall*5+phi*3+seed)
            if kind=='beard': u=rel[:,0]*30+warp*3
            else: u=(phi*(1+.10*np.sin(phi*2+seed))+warp*ss(.02,.5,fall))*5.2 # broad enough for the mesh to carry: a hand's breadth holds four
            low=y<head[1]-.12;tied=kind=='hair' and low.sum()>60 and np.ptp(np.percentile(rel[low,0],[5,95]))<.42 # drawn back into a tail: it lies close to the head
            lock=np.abs(((u+1.1*n1(u*.6,seed+3))%1)-.5)*2;body=n2(u*.45,fall*2.6,seed+5)-.5;near=ss(.06,.26,r) if kind=='hair' else np.ones(len(P));K=(.30 if tied else 1) if kind=='hair' else .35
            d=near*(.030*(1-lock**1.8)-.016+.034*body)*K;d=np.where(d>0,d*(1-ss(rim-.10,rim-.02,y)),d)-.012*ss(rim-.04,rim+.02,y);Q+=n0*d[:,None] # under a hat it lies flat
            tint=n2(u*1.9,fall*1.1,seed+8)-.5 # not two locks of one colour
            shade=(1-.36*near*ss(.45,1,lock)*(.45 if tied else 1))*(1+.26*body*near)*(1+.22*tint)*(.88+.20*ss(.0,.6,fall/max(fall.max(),.3)))
        elif kind=='cap': # the crown sinks on to the head and leans, the cloth is gathered into the band, and it has been washed often
            y0=y.min();H=max(top-y0,1e-3);u=(y-y0)/H;phi=np.arctan2(rel[:,0],-rel[:,2]);r=np.hypot(rel[:,0],rel[:,2]);R=r.max();up=ss(.18,.42,u)
            puff=ss(.72*R,R,r)*up;Q[:,0]-=rel[:,0]*.13*puff;Q[:,2]-=rel[:,2]*.13*puff;Q[:,1]-=up*H*(.20+.09*np.sin(phi+seed)+.10*(n2(phi*1.2+9,u*2,seed)-.5))
            g=phi*15+2.2*n1(phi*2.3+20,seed)+.5*np.sin(u*6+phi*2);fold=np.abs(((g/np.pi)%1)-.5)*2;amp=up*(1-.55*ss(.75,1,u))*(.6+.8*n1(phi*3+7,seed+2));crease=n2(phi*3.1,u*5,seed+11)-.5
            Q+=n0*((.034*(.5-fold)*amp)+.030*crease*up)[:,None];shade=(1-.30*amp*ss(.5,1,fold))*(1-.20*(1-ss(.10,.30,u)))*(.93+.20*crease)*np.where(True,.90,1)
        elif kind=='scarf': # one length of wool, wound once or twice: broad flat folds that run round the neck and die away, a crease here and there; the ends hang and curl a little
            r=np.hypot(rel[:,0],rel[:,2]);phi=np.arctan2(rel[:,0],-rel[:,2]);v=top-y;tail=ss(.50,.72,v)*(rel[:,2]<.05);rg=1-tail
            f1=n2(phi*1.15+20,v*4.2+.55*np.sin(phi+seed),seed)-.5;f2=n2(phi*2.1+7,v*8.5+.9*np.sin(phi*1.3+2),seed+4)-.5;cr=np.clip(1-np.abs(n2(phi*2.3+3,v*8.1+phi*.35,seed+9)-.5)*7,0,1)**2*np.clip(np.abs(f1)*5,0,1) # folds long round the neck, short across it
            hang=n2(rel[:,0]*9+5,v*1.1,seed+2)-.5
            out=np.stack([rel[:,0]/np.maximum(r,1e-3)*rg,0*r,rel[:,2]/np.maximum(r,1e-3)*rg-tail],1);Q+=out*(rg*(.056*f1+.026*f2-.012*cr)+tail*.034*hang)[:,None];Q[:,2]-=tail*.03*np.sin(v*5+seed)
            shade=(1+rg*(.30*f1+.22*f2)-.10*rg*cr+tail*.26*hang)*(.98-.05*(n2(phi*30,v*30,seed)>.6))
        nn=normals(Q)*flip
        for i,(p,p_,n_,c_,t_) in enumerate(A):
            s=slice(off[i],off[i+1]);p_[:]=Q[s].astype(p_.dtype)
            n_[:]=nn[s].astype(n_.dtype) if n_.dtype==np.float32 else np.round(nn[s]*np.iinfo(n_.dtype).max).astype(n_.dtype)
            if c_ is not None:
                g=1 if c_.dtype==np.float32 else np.iinfo(c_.dtype).max;k0=c_[:,:3].astype(float);md=np.median(k0,0)*.55;lo=np.clip(1-k0.sum(1)/max(md.sum(),1e-6),0,1)[:,None] if kind=='hair' else 0;c_[:,:3]=(k0*(1-lo)+md*lo).astype(c_.dtype);c_[:,:3]=np.clip(c_[:,:3].astype(float)*shade[s][:,None],0,g).astype(c_.dtype)
            a=j['accessors'][p['attributes']['POSITION']]
            if 'min' in a: a['min'],a['max']=[float(q) for q in p_.min(0)],[float(q) for q in p_.max(0)]
    h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4);body=bytes(b[20+l:])
    return bytearray(struct.pack('<4sII',b'glTF',2,20+len(h)+len(body))+struct.pack('<I4s',len(h),b'JSON')+h+body)
