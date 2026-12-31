"""How every animal here is made (owner: creatures chat, talk/creatures.md). No Blender, no pictures.
  1  Body(): muscles and bones as round shapes in CENTIMETRES (y up, nose to -z, +x its right), melted into one another (a distance field), so there is no joint that can open
  2  mesh(): that field turned into one skin, bound to the skeleton
  3  coat(): hair or feathers as real geometry, thousands of blades, laid the way the coat lies, clumped, dark at the root; colour comes from a function of the place
  4  save(): one skinned GLB with colours painted on its corners (as people/plain.py), up to 19,500 triangles a mesh. Piece names say what they are: coat1_Hair, skin_Skin, eyes_Eyes"""
import numpy as np,json,struct,os
from skimage.measure import marching_cubes
import fast_simplification as FS
from scipy.spatial import cKDTree
LIM=19500
A=lambda *v:np.array(v,float)
def unit(v): return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mix(a,b,t): t=np.asarray(t)[...,None] if np.ndim(a)!=np.ndim(t) or np.ndim(t)==1 else t;return a+(b-a)*t
def hexc(h): return np.array([int(h[i:i+2],16)/255 for i in(1,3,5)])
# smooth value noise, any number of points
_P=np.random.RandomState(7).permutation(512);_G=np.random.RandomState(9).rand(512)*2-1
def noise(p,s=0):
    p=np.asarray(p,float)+s*17.3;i=np.floor(p).astype(int);f=p-i;u=f*f*(3-2*f);r=0
    for c in range(8):
        o=[(c>>k)&1 for k in range(3)];h=_P[(_P[(_P[(i[...,0]+o[0])&511]+i[...,1]+o[1])&511]+i[...,2]+o[2])&511];r=r+_G[h]*np.prod([u[...,k] if o[k] else 1-u[...,k] for k in range(3)],0)
    return r
def fbm(p,s=0): return .6*noise(p,s)+.28*noise(np.asarray(p)*2.1,s+3)+.12*noise(np.asarray(p)*4.3,s+5)
class Body:
    def __init__(s): s.L=[]
    def cone(s,a,b,ra,rb,k=1.,flow=None,sq=None,tag='',cut=False): # a rounded cone from a to b. sq = (axis, factor): flattened along an axis. flow = the way hair lies on it (default a → b)
        a,b=A(*a),A(*b);s.L.append(dict(t='c',a=a,b=b,ra=ra,rb=rb,k=k,flow=unit(A(*flow)) if flow is not None else unit(b-a),sq=sq,tag=tag,cut=cut));return s
    def egg(s,c,r,k=1.,flow=(0,0,1),rot=None,tag='',cut=False):
        s.L.append(dict(t='e',c=A(*c),r=A(*r),k=k,flow=unit(A(*flow)),R=euler(*rot) if rot else None,tag=tag,cut=cut));return s
    def both(s,f): # the same on both sides: f(sign)
        f(1);f(-1);return s
    def one(s,q,p):
        if q['t']=='c':
            a,b=q['a'],q['b'];P=p
            if q['sq']:
                ax,m=q['sq'];ax=unit(A(*ax));o=(a+b)/2;P=p+((p-o)@ax)[:,None]*ax*(1/m-1)
            ab=b-a;t=np.clip(((P-a)@ab)/(ab@ab),0,1);d=np.linalg.norm(P-a-t[:,None]*ab,axis=1)-(q['ra']+(q['rb']-q['ra'])*t);return d*(q['sq'][1] if q['sq'] else 1)
        v=p-q['c'];v=v@q['R'] if q['R'] is not None else v;k0=np.linalg.norm(v/q['r'],axis=1);k1=np.linalg.norm(v/q['r']**2,axis=1);return k0*(k0-1)/np.maximum(k1,1e-6)
    def d(s,p,extra=None):
        r=None
        for q in s.L:
            e=s.one(q,p);k=q['k']
            if r is None: r=e;continue
            if q['cut']: h=np.clip(.5-.5*(r+e)/k,0,1);r=r+(-e-r)*h+k*h*(1-h)
            else: h=np.clip(.5+.5*(r-e)/k,0,1);r=r*(1-h)+e*h-k*h*(1-h)
        return r+(extra(p) if extra else 0)
    def flow(s,p):
        F=np.zeros_like(p);W=0
        for q in s.L:
            if q['cut']: continue
            w=1/(np.maximum(s.one(q,p),0)+.25)**4;F+=w[:,None]*q['flow'];W=W+w
        return F/W[:,None]
def euler(x=0,y=0,z=0):
    cx,sx,cy,sy,cz,sz=np.cos(x),np.sin(x),np.cos(y),np.sin(y),np.cos(z),np.sin(z);return np.array([[cy,0,sy],[0,1,0],[-sy,0,cy]])@np.array([[1,0,0],[0,cx,-sx],[0,sx,cx]])@np.array([[cz,-sz,0],[sz,cz,0],[0,0,1]])
def mesh(B,lo,hi,h,tris=None,extra=None):
    lo,hi=A(*lo),A(*hi);n=np.ceil((hi-lo)/h).astype(int)+1;X=[lo[i]+np.arange(n[i])*h for i in range(3)];D=np.empty(n,np.float32)
    for i,x in enumerate(X[0]):
        g=np.stack(np.meshgrid([x],X[1],X[2],indexing='ij'),-1).reshape(-1,3);D[i]=B.d(g,extra).reshape(n[1],n[2])
    v,f,_,_=marching_cubes(D,0,spacing=(h,h,h));v=v+lo;f=f[:,::-1]
    if tris and len(f)>tris: v,f=FS.simplify(v.astype(np.float32),f.astype(np.int32),target_count=int(tris),agg=8);v=v.astype(float)
    e=.05;N=unit(np.stack([B.d(v+np.eye(3)[k]*e,extra)-B.d(v-np.eye(3)[k]*e,extra) for k in range(3)],1))
    a=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]);
    if (a*N[f[:,0]]).sum()<0: f=f[:,::-1]
    return v,N,f
def scatter(v,N,f,n,dens,R): # n points on the skin, thicker where dens(p) is high
    a=np.linalg.norm(np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]),axis=1);c=v[f].mean(1);w=a*dens(c);i=R.choice(len(f),n,p=w/w.sum());r=R.rand(n,2);r[r.sum(1)>1]=1-r[r.sum(1)>1]
    B=np.stack([1-r.sum(1),r[:,0],r[:,1]],1)[:,:,None];return (v[f[i]]*B).sum(1),unit((N[f[i]]*B).sum(1))
def coat(P,N,F,L,W,C0,C1,R,lift=.45,clump=.4,bend=.5,per=12,seg=2,soft=.7,ends=.12,jit=.16):
    """hair: P root, N skin normal, F lie (any length), L length, W width, C0 colour at the root, C1 along the blade: a function t → colours, or an array for the tip. Returns v,n,c,i,src"""
    n=len(P);T=unit(F-(F*N).sum(1,keepdims=True)*N+R.normal(0,jit,(n,3)));D=unit(T+N*(np.asarray(lift)*np.ones(n))[:,None]);tip=P+D*L[:,None]-N*(bend*.35*L)[:,None]
    if clump: # blades lean together at their tips
        m=max(1,n//per);c=R.choice(n,m,replace=False);k=cKDTree(P[c]).query(P)[1];off=(tip[c]-P[c])[k]*(L/np.maximum(L[c][k],1e-6))[:,None];q=P[c][k]+off;dd=np.linalg.norm(P[c][k]-P,axis=1);g=clump*np.exp(-(dd/np.maximum(L*.9,1e-6))**2);tip=tip+(q-tip)*g[:,None]
    mid=(P+tip)/2+N*(bend*.22*L)[:,None];S=unit(np.cross(tip-P,N));w=(W*.5)[:,None];ax=unit(tip-P)
    nn=unit(N*soft+unit(np.cross(S,ax))*(1-soft)*np.sign((np.cross(S,ax)*N).sum(1,keepdims=True))+R.normal(0,.12,(n,3)))
    col=C1 if callable(C1) else (lambda t:C0+(C1-C0)*t)
    if seg==1: V=np.stack([P-S*w,P+S*w,tip],1);K=np.stack([col(0),col(0),col(1)],1);I=np.array([[0,1,2]])
    else: V=np.stack([P-S*w*.55-N*.0,P+S*w*.55,mid+S*w,mid-S*w,tip],1);K=np.stack([col(0),col(0),col(.5),col(.5),col(1)],1);I=np.array([[0,1,2],[0,2,3],[3,2,4]])
    m=V.shape[1];idx=(np.arange(n)[:,None,None]*m+I[None]).reshape(-1,3);g=np.cross(V[:,I[-1][1]]-V[:,I[-1][0]],V[:,I[-1][2]]-V[:,I[-1][0]]);bad=(g*N).sum(1)<0;q=idx.reshape(n,-1,3);q[bad]=q[bad][:,:,::-1]
    return dict(v=V.reshape(-1,3),n=np.repeat(nn,m,0),c=np.clip(K.reshape(-1,3),0,1),i=q.reshape(-1,3),src=np.repeat(P,m,0))
def weights(p,bones,segs,power=3.,soft=.35): # segs: bone → (a, b, r[, mask])
    n=len(p);W=np.zeros((n,len(bones)));ix={b:i for i,b in enumerate(bones)}
    for b,q in segs.items():
        for s in (q if isinstance(q,list) else [q]):
            a,e,r=A(*s[0]),A(*s[1]),s[2];ab=e-a;t=np.clip(((p-a)@ab)/max(ab@ab,1e-9),0,1);d=np.maximum(np.linalg.norm(p-a-t[:,None]*ab,axis=1)-r,0);w=1/(d*d+soft)**power
            if len(s)>3: w=w*s[3](p)
            W[:,ix[b]]=np.maximum(W[:,ix[b]],w)
    t=np.argsort(-W,1)[:,4:];np.put_along_axis(W,t,0,1);return W/np.maximum(W.sum(1,keepdims=True),1e-12)
def lay(q,tile,barbs=0.): # places every blade, scale or feather of q (one src each) on a sheet that repeats every `tile`, so that client/PeopleCloth can lay grain or strands over the painted colours. barbs = the angle at which strands leave a feather's shaft
    _,k=np.unique(q['src'].round(5),axis=0,return_inverse=True);k=k.ravel();m=k.max()+1;p=q['v']-q['src'];far=np.lexsort((np.linalg.norm(p,axis=1),k));last=np.r_[np.nonzero(np.diff(k[far]))[0],len(far)-1];ax=np.zeros((m,3));ax[k[far[last]]]=p[far[last]]
    N=np.zeros((m,3));np.add.at(N,k,q['n']);ax=unit(ax+1e-9);b=unit(np.cross(ax,unit(N+1e-9))+1e-9);y=(p*ax[k]).sum(1);x=(p*b[k]).sum(1);j=np.random.RandomState(m).rand(m,2)[k]
    if barbs: x=np.abs(x);x,y=x*np.cos(barbs)-y*np.sin(barbs),x*np.sin(barbs)+y*np.cos(barbs)
    q['u']=np.c_[x,y]/tile+j;return q
def box(q,tile): # hide or cloth on a whole skin: each corner takes the sheet from the side it faces most
    a=np.abs(q['n']).argmax(1);p=q['v'];q['u']=np.where((a==0)[:,None],p[:,[2,1]],np.where((a==1)[:,None],p[:,[0,2]],p[:,[0,1]]))/tile;return q
def split(q,name,mat):
    out=[];t=q['i'];k=int(np.ceil(len(t)/LIM))
    for j in range(k):
        s=t[j*len(t)//k:(j+1)*len(t)//k];u,r=np.unique(s,return_inverse=True);out.append(dict(name=f'{name}{j+1 if k>1 else ""}_{mat}',v=q['v'][u],n=q['n'][u],c=q['c'][u],W=q['W'][u],i=r.reshape(-1,3)));'u' in q and out[-1].update(u=q['u'][u])
    return out
def whole(w): # weights in whole 255ths that still add up
    q=np.floor(w*255);r=(255-q.sum(1)).astype(int);q[:,0]+=r;return q
def save(path,parts,joints,parents,scale):
    """joints in cm. parts: v n c i W. Everything is turned into studs here"""
    bone=list(joints);order={k:i for i,k in enumerate(bone)};buf=bytearray();views=[];acc=[];mesh=[];nodes=[]
    def arr(a,kind,ct,t=None,norm=False):
        while len(buf)%4: buf.append(0)
        a=np.asarray(a,{5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}[ct]);b=a.tobytes();v={'buffer':0,'byteOffset':len(buf),'byteLength':len(b)}
        if t: v['target']=t
        buf.extend(b);views.append(v);d={'bufferView':len(views)-1,'componentType':ct,'count':len(a),'type':kind}
        if norm: d['normalized']=True
        if kind=='VEC3' and ct==5126: d['min'],d['max']=a.min(0).tolist(),a.max(0).tolist()
        acc.append(d);return len(acc)-1
    J={k:np.asarray(v,float)*scale for k,v in joints.items()}
    for k in bone: nodes.append({'name':k,'translation':[float(x) for x in J[k]-(J[parents[k]] if parents[k] else 0)],'children':[order[c] for c in bone if parents[c]==k]})
    for d in nodes:
        if not d['children']: del d['children']
    inv=np.tile(np.eye(4,dtype=np.float32),(len(bone),1,1))
    for i,k in enumerate(bone): inv[i][3,:3]=-J[k]
    ibm=arr(inv.reshape(-1,16),'MAT4',5126);top=[order[k] for k in bone if not parents[k]]
    for p in parts:
        w4=np.argsort(-p['W'],1)[:,:4];w=np.take_along_axis(p['W'],w4,1);w/=np.maximum(w.sum(1,keepdims=True),1e-9);w4[w<=0]=0;n=len(p['v'])
        at={'POSITION':arr(p['v']*scale,'VEC3',5126,34962),'NORMAL':arr(unit(p['n']),'VEC3',5126,34962),'COLOR_0':arr(np.c_[np.clip(p['c'],0,1)*255+.5,np.full(n,255)],'VEC4',5121,34962,True),'JOINTS_0':arr(w4,'VEC4',5121,34962),'WEIGHTS_0':arr(whole(w),'VEC4',5121,34962,True)}
        if 'u' in p: at['TEXCOORD_0']=arr(p['u'],'VEC2',5126,34962) # only hair that hangs has a place on a sheet of strands
        assert len(p['i'])<=20000,p['name'];mesh.append({'name':p['name'],'primitives':[{'attributes':at,'indices':arr(p['i'].reshape(-1),'SCALAR',5125 if n>65000 else 5123,34963),'material':0}]});nodes.append({'name':p['name'],'mesh':len(mesh)-1,'skin':0});top.append(len(nodes)-1)
    j=json.dumps({'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':top}],'nodes':nodes,'meshes':mesh,'materials':[{'name':'plain','pbrMetallicRoughness':{'metallicFactor':0,'roughnessFactor':.8}}],'accessors':acc,'bufferViews':views,'skins':[{'joints':list(range(len(bone))),'inverseBindMatrices':ibm,'skeleton':0}],'buffers':[{'byteLength':len(buf)}]}).encode()
    while len(j)%4: j+=b' '
    while len(buf)%4: buf.append(0)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,20+len(j)+8+len(buf))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(buf),0x004E4942)+bytes(buf));print(path,round(os.path.getsize(path)/1e6,1),'MB',sum(len(p['i']) for p in parts),'triangles',{p['name']:len(p['i']) for p in parts})
# small helpers for eyes, claws, whiskers: a sheet f(u,v) → point, painted by c(u,v,p)
def sheet(f,nu,nv,c,flip=False):
    U,V=np.meshgrid(np.linspace(0,1,nu+1),np.linspace(0,1,nv+1));u,v=U.ravel(),V.ravel();p=f(u,v);i=np.arange((nu+1)*nv).reshape(nv,nu+1)[:,:-1].ravel();t=np.concatenate([np.c_[i,i+1,i+nu+2],np.c_[i,i+nu+2,i+nu+1]]);t=t[:,::-1] if flip else t
    n=np.zeros_like(p);fn=np.cross(p[t[:,1]]-p[t[:,0]],p[t[:,2]]-p[t[:,0]])
    for k in range(3): np.add.at(n,t[:,k],fn)
    k=np.linalg.norm(fn,axis=1)>1e-10;return dict(v=p,n=unit(n),c=np.broadcast_to(c(u,v,p),p.shape).copy(),i=t[k],src=p)
def join(*q):
    o=0;r={k:[] for k in('v','n','c','src','i')}
    for d in q:
        for k in('v','n','c','src'): r[k].append(d[k])
        r['i'].append(d['i']+o);o+=len(d['v'])
    r={k:np.concatenate(v) for k,v in r.items()}
    if any('u' in d for d in q): r['u']=np.concatenate([d['u'] if 'u' in d else np.zeros((len(d['v']),2)) for d in q])
    return r
def tube(pts,r,c,nu=6,nv=8): # a thread, whisker, claw: pts along it, r(t)
    P=np.array(pts,float);t0=np.linspace(0,1,len(P))
    from scipy.interpolate import CubicSpline
    S=CubicSpline(t0,P) if len(P)>2 else (lambda t,nu=0:P[0]+(P[1]-P[0])*np.asarray(t)[:,None] if nu==0 else np.repeat((P[1]-P[0])[None],len(t),0))
    def f(u,v):
        p=S(v);d=unit(S(v,1));a=np.where(np.abs(d[:,1:2])>.9,A(1,0,0),A(0,1,0));s=unit(np.cross(a,d));q=np.cross(d,s);th=u*2*np.pi;return p+(s*np.cos(th)[:,None]+q*np.sin(th)[:,None])*np.asarray(r(v))[:,None]
    return sheet(f,nu,nv,c)
def plume(P,N,F,L,W,col,R,lift=.08,rows=(0,.5,.86,1),wide=(.30,1.,.72,0),camber=.13,jit=.05,soft=.8,droop=.10,skew=0):
    """feathers: P quill, N skin normal, F lie, L length, W width; col(t,e) → n colours, t along, e 0 = shaft .. 1 = edge. rows / wide: the outline. Returns like coat()"""
    n=len(P);L=np.asarray(L)*np.ones(n);W=np.asarray(W)*np.ones(n);T=unit(F-(F*N).sum(1,keepdims=True)*N+R.normal(0,jit,(n,3)));D=unit(T+N*(np.asarray(lift)*np.ones(n))[:,None]);S=unit(np.cross(D,N));U=np.cross(S,D);V=[];C=[];M=[]
    for t,w in zip(rows,wide):
        c=P+D*(L*t)[:,None]-U*(droop*L*t*t)[:,None]
        for e in(-1,0,1):
            V.append(c+S*(W*.5*w*e*(1+skew*e))[:,None]+U*(camber*W*w*(1-abs(e)))[:,None]);C.append(col(t,abs(e)));M.append(unit(N*soft+U*(1-soft)+S*(.30*e)+R.normal(0,.03,(n,3))))
    k=len(rows);I=[]
    for j in range(k-1):
        a,b=j*3,j*3+3
        for e in(0,1):
            if wide[j]>0: I.append((a+e,a+e+1,b+e+1) if j<k-2 or wide[-1]>0 else (a+e,a+e+1,b+1))
            if j<k-2 or wide[-1]>0: I.append((a+e,b+e+1,b+e))
    V=np.stack(V,1);C=np.stack([np.broadcast_to(c,(n,3)) for c in C],1);M=np.stack(M,1);I=np.array(I);m=3*k;g=np.cross(V[:,I[0][1]]-V[:,I[0][0]],V[:,I[0][2]]-V[:,I[0][0]]);idx=(np.arange(n)[:,None,None]*m+I[None]);bad=(g*U).sum(1)<0;idx[bad]=idx[bad][:,:,::-1]
    return dict(v=V.reshape(-1,3),n=M.reshape(-1,3),c=np.clip(C.reshape(-1,3),0,1),i=idx.reshape(-1,3),src=np.repeat(P,m,0))
def horny(P,N,F,L,W,c,R,lift=.1,rim=None,keel=.16,rows=(0,.40,.80,1),wide=(.84,1.,.84,.40),jit=.05,turn=.75,rock=.13,droop=.13,thick=.05):
    """one scale of horn each, with a body to it (31 Dec, nights): domed across and keeled down the middle, so each catches the light by itself; a rounded end that turns down and shows its thickness; dark where the next one lies on it,
    worn pale along the keel and the rim. c = n colours, rim = the worn colour. Three points a row: the roundness is in the normals, so it costs what a flat card did"""
    n=len(P);L=np.asarray(L)*np.ones(n);W=np.asarray(W)*np.ones(n);T=unit(F-(F*N).sum(1,keepdims=True)*N+R.normal(0,jit,(n,3)));D=unit(T+N*(np.asarray(lift)*np.ones(n))[:,None]);S=unit(np.cross(D,N));U=np.cross(S,D);U=np.where((U*N).sum(1,keepdims=True)<0,-U,U);V=[];C=[];M=[]
    k0=np.asarray(keel)*np.ones(n);wob=R.normal(0,.10,(n,len(rows)));tone=1+R.normal(0,.12,(n,1));worn=np.clip(R.normal(.35,.22,(n,1)),.05,.9);rk=unit(N+R.normal(0,rock,(n,3)));rim=c*1.9+.05 if rim is None else rim;nr=len(rows);E=(-1,0,1);q_=len(E)
    grow=R.uniform(0,6.28,(n,1))
    for j,(t,w) in enumerate(zip(rows,wide)):
        ce=P+D*(L*t)[:,None]-U*(droop*L*t**2.2)[:,None]
        for i,e in enumerate(E):
            h=(1-abs(e)**1.8)*.75+.25*(1-abs(e))**2;V.append(ce+S*(W*.5*w*e*(1+wob[:,j]))[:,None]+U*(k0*W*w**.5*h)[:,None]-D*(L*.05*abs(e)**2*(t>.6))[:,None])
            q=c*tone*(.34+.66*min(1,t*1.7))*(1-.22*(abs(e)>.4)*(abs(e)<.8))*(1+.10*np.sin(t*17+grow));ed=worn*(.62 if j==nr-1 else .30 if abs(e)==1 and t>.3 else .42 if e==0 and t>.3 else 0);C.append(q*(1-ed)+rim*ed);M.append(unit(rk*.9+S*(turn*e)+D*(.55*(t>.85))))
    m=q_*nr;V+= [V[(nr-1)*q_+i]-U*(thick*W)[:,None]-D*(.02*L)[:,None] for i in range(q_)];C+=[c*.22]*q_;M+=[unit(D+N*.2)]*q_
    I=[]
    for j in range(nr):
        for i in range(q_-1): a,b=j*q_+i,j*q_+q_+i;I+=[(a,a+1,b+1),(a,b+1,b)]
    V=np.stack(V,1);C=np.stack(C,1);M=np.stack(M,1);I=np.array(I);k=m+q_;idx=np.arange(n)[:,None,None]*k+I[None];g=np.cross(V[:,I[0][1]]-V[:,I[0][0]],V[:,I[0][2]]-V[:,I[0][0]]);bad=(g*U).sum(1)<0;idx[bad]=idx[bad][:,:,::-1]
    return dict(v=V.reshape(-1,3),n=M.reshape(-1,3),c=np.clip(C.reshape(-1,3),0,1),i=idx.reshape(-1,3),src=np.repeat(P,k,0))
def spaced(P,N,d,R): # throw out roots that crowd one another: d(p) = room each wants
    T=cKDTree(P);keep=np.ones(len(P),bool);r=d(P)
    for i in range(len(P)):
        if keep[i]:
            for j in T.query_ball_point(P[i],r[i]):
                if j>i: keep[j]=False
    return P[keep],N[keep]
def only(bones,b,q): w=np.zeros((len(q['v']),len(bones)));w[:,bones.index(b)]=1;q['W']=w;return q
def joinw(*q): r=join(*q);r['W']=np.concatenate([x['W'] for x in q]);return r
def flat(h,n): return hexc(h)*np.ones((n,3))
