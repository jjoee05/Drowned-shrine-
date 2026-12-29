"""People WITHOUT PICTURES, for upload: python3 people/plain.py [id ...] → assets/people/<id>.glb. The photographed colour of skin, eyes, hair and cloth is painted on the corners of the shape itself (COLOR_0),
finer where it matters (face, eyes, brows), and hair is cut out as real strands. No image of any kind leaves with them: no skin or hair sheet, no maker's mark (Jamie, 29 Dec: nothing that gets the account blocked again). Owner: people."""
import sys,os,json,struct;sys.path.insert(0,'people')
import numpy as np,cv2
import crowd as K,wrinkle as Z,cloth as C,zlib;from folk import FOLK;from make import PAR
OUT='assets/people';LIM=19500
def sub(q,m): # every triangle in m becomes four (its neighbours too where an edge is shared), smooth
    t=q['i'].reshape(-1,3);n=len(q['v']);mid={};A=[];out=[];S=q['src'];pos={}
    m=m.copy();E={}
    P=np.round(q['v']*2e4).astype(int);h=[tuple(x) for x in P]
    ek=lambda a,b:tuple(sorted((h[a],h[b])));cutE=set()
    for x in t[m]:
        for a,b in((x[0],x[1]),(x[1],x[2]),(x[2],x[0])): cutE.add(ek(a,b))
    def c(a,b):
        k=(min(a,b),max(a,b))
        if k not in mid: mid[k]=n+len(A);A.append(k)
        return mid[k]
    for x in t:
        a,b,d=x;s=[ek(a,b) in cutE,ek(b,d) in cutE,ek(d,a) in cutE];k=sum(s)
        if k==0: out.append((a,b,d))
        elif k==3: p,r,w=c(a,b),c(b,d),c(d,a);out+=[(a,p,w),(p,b,r),(w,r,d),(p,r,w)]
        else:
            while not s[0]: a,b,d=b,d,a;s=s[1:]+s[:1]
            if k==1: p=c(a,b);out+=[(a,p,d),(p,b,d)]
            else:
                if not s[1]: a,b,d=d,a,b;s=s[2:]+s[:2]
                p,r=c(a,b),c(b,d);out+=[(p,b,r),(a,p,r),(a,r,d)]
    I=np.array(A).T;z=dict(q)
    for k in('v','n','uv','W','ao'):
        if k in q: z[k]=np.concatenate([q[k],(q[k][I[0]]+q[k][I[1]])/2])
    z['n']/=np.maximum(np.linalg.norm(z['n'],axis=1,keepdims=True),1e-9)
    # keep curves round: push the new corners out along the bend (Phong)
    a,b=I;va,vb=q['v'][a],q['v'][b];na,nb=q['n'][a],q['n'][b];m_=(va+vb)/2;pa=m_-((m_-va)*na).sum(1,keepdims=True)*na;pb=m_-((m_-vb)*nb).sum(1,keepdims=True)*nb;d=.6*((pa+pb)/2-m_);l=np.linalg.norm(d,axis=1,keepdims=True);d*=np.minimum(1,.02/np.maximum(l,1e-9));z['v'][n:]+=d
    z['src']=np.arange(len(z['v']));z['i']=np.array(out,int).reshape(-1);return z
def sample(im,uv,blur): # the picture at a corner, averaged over about the space between corners
    a=im.astype(np.float32);a=cv2.GaussianBlur(a,(0,0),blur) if blur>0 else a;h,w=a.shape[:2];u=(uv[:,0]%1.00001)*w-.5;v=(uv[:,1]%1.00001)*h-.5
    return cv2.remap(a,u.astype(np.float32)[None],v.astype(np.float32)[None],cv2.INTER_LINEAR,borderMode=cv2.BORDER_WRAP)[0]
def tris(q): return q['v'][q['i']].reshape(-1,3,3)
def longest(q): t=tris(q);return np.max([np.linalg.norm(t[:,i]-t[:,(i+1)%3],axis=1) for i in range(3)],0)
def fine(q,L,cap,where=None):
    for _ in range(4):
        e=longest(q);c=tris(q).mean(1);m=e>(L if where is None else where(c))
        if not m.any() or len(q['i'])//3+m.sum()*3.4>cap: 
            if m.any():
                k=max(0,int((cap-len(q['i'])//3)/3.6))
                if k>200: o=np.argsort(-e/(L if where is None else where(c)));m=np.zeros(len(e),bool);m[o[:k]]=1;m&=e>.004;q=sub(q,m)
            break
        q=sub(q,m)
    return q
LOOSE=dict(shawl=dict(down=.03,across=.11,room=.07),cloak=dict(down=.03,across=.05,room=.05),apron=dict(down=.05,across=.05,room=.028),hat=dict(down=.02,across=.02,room=.012),bib=dict(down=.012,across=.02,room=.018),hood=dict(down=.06,across=.04,room=.03))
FOLD=dict(suit={},waist={},jumper=dict(heavy=1.15,kb=.35),tunic={},shirt=dict(heavy=.7),trousers={},breeches={},wool={},dungaree={},costume={},bodice={},sleeve=dict(heavy=1.2),robe=dict(skirt=True),skirt=dict(skirt=True))
KIND=dict(suit='Tweed',tie='Felt',trousers='Tweed',waist='Tweed',breeches='Tweed',wool='Tweed',costume='Tweed',shirt='Linen',bodice='Linen',sleeve='Linen',apron='Linen',bib='Leather',tunic='Linen',dungaree='Linen',skirt='Felt',robe='Felt',cloak='Felt',lining='Felt',hood='Felt',band='Felt',jumper='Knit',shawl='Knit',scarf='Knit',fringe='Knit')
TILE=dict(Tweed=1.7,Linen=1.3,Felt=1.8,Knit=.95,Leather=1.6,Straw=1.2)
def lay(q,kind): # texture coordinates in tiles: how far one goes on this piece for a stud of cloth, along and across
    t=q['i'].reshape(-1,3);e=q['v'][t[:,1:]]-q['v'][t[:,:1]];d=q['uv'][t[:,1:]]-q['uv'][t[:,:1]];D=d[:,0,0]*d[:,1,1]-d[:,0,1]*d[:,1,0];m=np.abs(D)>1e-12
    if not m.any(): return q['uv']
    Du=(e[m,0]*d[m,1,1:2]-e[m,1]*d[m,0,1:2])/D[m,None];Dv=(e[m,1]*d[m,0,0:1]-e[m,0]*d[m,1,0:1])/D[m,None];a=np.linalg.norm(np.cross(e[m,0],e[m,1]),axis=1);md=lambda x:(lambda o:x[o][np.searchsorted(np.cumsum(a[o]),a.sum()/2)])(np.argsort(x))
    return q['uv']*np.array([md(np.linalg.norm(Du,axis=1)),md(np.linalg.norm(Dv,axis=1))])/TILE[kind]
def person(i):
    P,Q=K.person({**FOLK[i],'id':i});J=Q;out=[];eye=J['EyeR'];R=[]
    cloth=lambda n:n in KIND or n=='hat'
    D=[]
    for p in P:
        n=p['name'];pg=K.PAGES[p['mat']];q={k:p[k] for k in('v','n','uv','W','i','src')};q['ao']=np.asarray(p.get('ao',np.ones(len(p['v']))));im=pg['color'];hair=im.shape[2]==4;kind=KIND.get(n)
        if n=='hat': kind={'hat_straw':'Straw','hat_linen':'Linen'}.get(p['mat'],'Tweed' if p['mat']=='flat' else 'Felt')
        if n=='lash': continue
        if n=='head':
            kind='Skin';fr=lambda c:np.where((c[:,2]<eye[2]+.16)&(np.abs(c[:,0])<.36)&(c[:,1]>eye[1]-.62)&(c[:,1]<eye[1]+.24),.016,np.where((c[:,2]<eye[2]+.4),.07,.14));q=fine(q,0,21000,fr)
        elif n=='hands': kind='Skin'
        elif n=='eyes': kind='Eyes';c=tris(q).mean(1);q=K.keep(q,c[:,2]<np.median(c[:,2]));q=fine(q,.012,4500)
        elif n in('boots','ladyboots','vboots'): kind='Leather';q=fine(q,.06,7000)
        elif n=='clasp': kind='Metal'
        elif hair:
            kind='Hair';L={'brow':.011,'tash':.014}.get(n,.021);cap={'brow':3000,'tash':4500,'beard':11000}.get(n,27000)
            al=sample(im[...,3:],q['uv'],1.0).reshape(-1);a3=al[q['i']].reshape(-1,3);q=K.keep(q,a3.max(1)>60);q=fine(q,L,cap) if n!='hair' else fine(q,0,cap,lambda c:np.where((c[:,2]<eye[2]+.30)&(c[:,1]<eye[1]+.42)&(np.abs(c[:,0])<.42),.015,.05))
            c=tris(dict(v=np.c_[q['uv'],np.zeros(len(q['uv']))],i=q['i'])).mean(1)[:,:2];al=sample(im[...,3:],c,.7).reshape(-1);q=K.keep(q,al>(105 if n!='brow' else 90))
        elif n in('suit','waist','costume','dungaree','jumper','tunic','robe','skirt'): q=fine(q,.052,18500)
        elif n in('fringe','band','tie'): pass
        else: q=fine(q,.07,9000)
        q['h']=np.zeros(len(q['v']));D.append((p,n,kind,q,im,hair))
    allv=np.concatenate([q['v'] for p,n,k,q,im,h in D if cloth(n) and n!='fringe'])
    for p,n,kind,q,im,hair in D:
        if n in FOLD: q=Z.garment(q,p['names'],J,zlib.crc32((i+n).encode())%999,others=allv,**FOLD[n])
        elif n in LOOSE: q=Z.loose(q,zlib.crc32((i+n).encode())%999,others=allv,**LOOSE[n])
        S=im.shape[0];e=np.median(longest(q));uvl=np.median([np.linalg.norm(q['uv'][q['i']].reshape(-1,3,2)[:,a]-q['uv'][q['i']].reshape(-1,3,2)[:,(a+1)%3],axis=1) for a in(0,1,2)]);bl=float(np.clip(uvl*S*.42,.6,14)) if S>64 else 0
        c=sample(im[...,:3],q['uv'],bl)/255
        if n=='shirt':
            c=c*0+.60;jk=next((x for x in P if x['name']=='waist'),None)
            if jk is not None: # bits of the coat's own edge that the page counts as shirt
                from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
                a_,b_=Z.weld(q['v']);t_=b_[q['i'].reshape(-1,3)];_,l_=cc(coo_matrix((np.ones(len(t_)*2),(t_[:,[0,1]].reshape(-1),t_[:,[1,2]].reshape(-1))),shape=(len(a_),)*2),directed=False);cnt=np.bincount(l_)
                bad=np.array([cnt[z]<.12*cnt.max() for z in range(len(cnt))])[l_][b_]|(np.abs(q['v'][:,0])>.135+1.1*np.clip(q['v'][:,1]-(J['Neck'][1]-.36),0,1));c[bad]*=np.float32(jk['rgb'][::-1])/np.maximum(np.float32(p['rgb'][::-1]),.05)
        if p['rgb']: c=c*np.float32(p['rgb'][::-1])/.62
        c=np.clip(c,0,1)[:,::-1] # to red, green, blue
        if hair: c=np.clip(c*1.15,0,1)
        q['c']=c;R.append((p,n,kind,q))
    # hair does not stop at a line: under and round its edge the skin takes some of its colour, more where it grows thick
    from scipy.spatial import cKDTree
    hd=next((q for p,n,k,q in R if n=='head'),None)
    for p,n,k,q in R:
        if hd is None or k!='Hair' or n=='brow' or not len(q['i']): continue
        hv=q['v'][q['i']].reshape(-1,3,3).mean(1);hc=q['c'][q['i']].reshape(-1,3,3).mean(1);d,j=cKDTree(hv).query(hd['v'],k=12,distance_upper_bound=.09);ok=np.isfinite(d);w=(np.where(ok,np.exp(-(d/.034)**2),0)).mean(1);jj=np.where(ok,j,0);col=(hc[jj]*np.where(ok,1,0)[...,None]).sum(1)/np.maximum(ok.sum(1),1)[:,None]
        w=np.clip(w*(1.15 if n=='hair' else .8),0,.78)[:,None];hd['c']=hd['c']*(1-w)+col*.72*w
    # shade again, now that the cloth has its folds: dark in the creases, a little worn and pale on the ridges; damp shoulders, mud at the hem
    solid=[dict(name=n+str(j),v=q['v'],n=q['n'],i=q['i']) for j,(p,n,k,q) in enumerate(R) if k not in('Hair','Metal') and n!='fringe'];C.shade(solid,{x['name'] for x in solid},rays=64,reach=.34);ao={x['name']:x['ao'] for x in solid}
    for j,(p,n,kind,q) in enumerate(R):
        c=q['c'];v=q['v'];y=v[:,1]
        if kind in TILE:
            a=ao.get(n+str(j));k=np.clip(a*1.35,0,1) if a is not None else np.ones(len(v));nz=lambda f,s:C.noise(v.astype(np.float32),f,s)
            sat=c.mean(1,keepdims=True);c=c*(.34+.66*k)[:,None]*(1+1.7*np.clip(q['h'],-.05,.05))[:,None]*(1+.045*nz(2.1,j)+.05*nz(8,j+5)+.05*nz(27,j+9))[:,None]
            if n not in('hat','band','tie','shirt'):
                mud=np.clip((1.0-y)/.9,0,1)**1.6*np.clip(.55+.6*nz(5,3),0,1)*.6;c=c*(1-mud[:,None])+np.float32([.115,.092,.068])*mud[:,None]
        q['c']=np.clip(c,0,1);uv=lay(q,kind) if kind in TILE else q['uv']
        t=q['i'].reshape(-1,3);parts=int(np.ceil(len(t)/LIM))
        o=np.argsort(q['v'][t].mean(1)@np.array([0,1,.2])) if parts>1 else np.arange(len(t))
        for k in range(parts):
            tt=t[np.sort(o[k*len(t)//parts:(k+1)*len(t)//parts])];u,inv=np.unique(tt,return_inverse=True);out.append(dict(name=f"{n}{k+1 if parts>1 else ''}_{kind}",v=q['v'][u],n=q['n'][u],W=q['W'][u],c=q['c'][u],uv=uv[u],i=inv.reshape(-1),names=p['names']))
    return out,Q
def glb(path,parts,J):
    buf=bytearray();V=[];A=[]
    def arr(a,ty,ct,tg=None,norm=False):
        a=np.ascontiguousarray(a)
        while len(buf)%4: buf.append(0)
        v=dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes)
        if tg: v['target']=tg
        buf.extend(a.tobytes());V.append(v);d=dict(bufferView=len(V)-1,componentType=ct,count=len(a),type=ty)
        if norm: d['normalized']=True
        if ty=='VEC3': d['min'],d['max']=a.min(0).tolist(),a.max(0).tolist()
        A.append(d);return len(A)-1
    bone=list(J);ix={k:i for i,k in enumerate(bone)};N=[]
    for k in bone: p=PAR[k];N.append(dict(name=k,translation=[float(x) for x in J[k]-(J[p] if p else 0)],children=[]))
    for k in bone:
        if PAR[k]: N[ix[PAR[k]]]['children'].append(ix[k])
    for d in N:
        if not d['children']: del d['children']
    inv=np.tile(np.eye(4,dtype=np.float32),(len(bone),1,1))
    for i,k in enumerate(bone): inv[i][3,:3]=-J[k]
    ibm=arr(inv.reshape(-1,16).astype(np.float32),'MAT4',5126);top=[ix[k] for k in bone if not PAR[k]];M=[]
    for p in parts:
        T=np.argsort(-p['W'],1)[:,:4];w=np.take_along_axis(p['W'],T,1);w=(w/np.maximum(w.sum(1,keepdims=True),1e-6)).astype(np.float32);m=np.array([ix[k] for k in p['names']]);JJ=m[T];JJ[w<=0]=0
        lin=np.where(p['c']<=.04045,p['c']/12.92,((p['c']+.055)/1.055)**2.4) if SRGB_TO_LINEAR else p['c']
        c=np.c_[np.round(np.clip(lin,0,1)*255),np.full(len(lin),255)].astype(np.uint8)
        at=dict(POSITION=arr(p['v'].astype(np.float32),'VEC3',5126,34962),NORMAL=arr(p['n'].astype(np.float32),'VEC3',5126,34962),COLOR_0=arr(c,'VEC4',5121,34962,True),TEXCOORD_0=arr(p['uv'].astype(np.float32),'VEC2',5126,34962),JOINTS_0=arr(JJ.astype(np.uint8),'VEC4',5121,34962),WEIGHTS_0=arr(w,'VEC4',5126,34962))
        M.append(dict(name=p['name'],primitives=[dict(attributes=at,indices=arr(p['i'].astype(np.uint16 if len(p['v'])<65536 else np.uint32),'SCALAR',5123 if len(p['v'])<65536 else 5125,34963),material=0)]));N.append(dict(name=p['name'],mesh=len(M)-1,skin=0));top.append(len(N)-1)
    j=dict(asset=dict(version='2.0',generator='The Crooked Wand'),scene=0,scenes=[dict(nodes=top)],nodes=N,meshes=M,materials=[dict(name='plain',pbrMetallicRoughness=dict(baseColorFactor=[1,1,1,1],metallicFactor=0,roughnessFactor=.9))],skins=[dict(joints=list(range(len(bone))),inverseBindMatrices=ibm,skeleton=top[0])],buffers=[dict(byteLength=len(buf))],bufferViews=V,accessors=A)
    t=json.dumps(j,separators=(',',':')).encode();t+=b' '*(-len(t)%4);b=bytes(buf)+b'\0'*(-len(buf)%4);open(path,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(t)+len(b))+struct.pack('<I4s',len(t),b'JSON')+t+struct.pack('<I4s',len(b),b'BIN\0')+b)
SRGB_TO_LINEAR=False # art/build.mjs sends our colours as they are; see there
if __name__=='__main__':
    for i in sys.argv[1:] or FOLK:
        P,Q=person(i);glb(f'{OUT}/{i}.glb',P,Q);print(i,sum(len(p['i'])//3 for p in P),'triangles',len(P),'pieces',os.path.getsize(f'{OUT}/{i}.glb')//1024,'KB',max(len(p['i'])//3 for p in P),flush=True)
