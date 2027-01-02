"""people/far.py: a far version of a made body. python3 people/far.py <in.glb> <out.glb> [triangles, default 9000], or --all <folder of .glb.xz>. Owner: craft.
Corners are only left out, never moved or made: same pictures, same bones, same names of pieces, so whatever dresses the near body dresses this one.
Faces count for more than sleeves. Where two pieces meet (the two halves of a head) the corners stay, so no gap opens."""
import sys,os,json,struct,ctypes,subprocess
import numpy as np
HERE=os.path.dirname(os.path.abspath(__file__));SO='/tmp/far_body.so'
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32};NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
WEIGHT=(('head',9),('tash',20),('beard',3),('shawl',4),('eyes',400),('browhair',1.2),('brow',4),('hair',1.6),('locks',1.6),('fine',.6),('hands',.8),('clasp',60),('lining',.5)) # what the eye looks at
DROP=('browhair','placket')
def lib():
    if not os.path.exists(SO) or os.path.getmtime(SO)<os.path.getmtime(HERE+'/far.c'): subprocess.check_call(['gcc','-O2','-shared','-fPIC','-w',HERE+'/far.c','-o',SO,'-lm'])
    return ctypes.CDLL(SO)
def load(f):
    b=open(f,'rb').read();n=struct.unpack('<I',b[12:16])[0];return json.loads(b[20:20+n]),b[28+n:]
def arr(j,B,i):
    a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t=CT[a['componentType']];c=NC[a['type']];o=v.get('byteOffset',0)+a.get('byteOffset',0);s=v.get('byteStride',0)
    if s and s!=c*t().nbytes: return np.stack([np.frombuffer(B,t,c,o+k*s) for k in range(a['count'])])
    return np.frombuffer(B,t,a['count']*c,o).reshape(a['count'],c)
def far(src,dst,want=9000):
    j,B=load(src);keep=[i for i,m in enumerate(j['meshes']) if not m['name'].startswith(DROP)]
    for n in j['nodes']: # single brow hairs and button plackets are less than a dot from there
        if 'mesh' in n:
            if n['mesh'] in keep: n['mesh']=keep.index(n['mesh'])
            else: n.pop('mesh');n.pop('skin',None)
    j['meshes']=[j['meshes'][i] for i in keep];P=[p for m in j['meshes'] for p in m['primitives']];name=[m['name'] for m in j['meshes'] for p in m['primitives']];A=[{k:arr(j,B,i) for k,i in p['attributes'].items()} for p in P];I=[arr(j,B,p['indices']).reshape(-1).astype(np.int32) for p in P]
    V=np.concatenate([a['POSITION'] for a in A]).astype(np.float32);off=np.cumsum([0]+[len(a['POSITION']) for a in A]);pc=np.repeat(np.arange(len(P)),np.diff(off));T=np.concatenate([i+o for i,o in zip(I,off)]).astype(np.int32)
    size=np.ptp(V,0).max();key=np.round(V/size*2e5).astype(np.int64);key=np.c_[key,pc];_,pos=np.unique(key,axis=0,return_inverse=True);pos=pos.reshape(-1).astype(np.int32);np_=pos.max()+1
    bare=np.unique(key[:,:3],axis=0,return_inverse=True)[1].reshape(-1);owners=np.zeros(bare.max()+1,int)
    for k in range(len(P)): owners[np.unique(bare[off[k]:off[k+1]])]+=1
    lock=np.zeros(np_,np.uint8);head=np.array([n.startswith('head') for n in name])[pc];lock[pos[(owners[bare]>1)&head]]=1
    imp=np.ones(len(V),np.float32)
    for k,n in enumerate(name):
        for w,x in WEIGHT:
            if n.startswith(w): imp[off[k]:off[k+1]]=x;break
    for k,n in enumerate(name): # a clasp is its disc; the links of its chain may go to a few corners each
        if n.startswith('clasp'):
            q=pos[off[k]:off[k+1]];f=q[I[k].reshape(-1,3)];r=np.arange(np_)
            while True:
                m=r[f].min(1);o=r.copy()
                for c in range(3): np.minimum.at(r,f[:,c],m)
                if (o==r).all(): break
            g=r[q];big=max(np.ptp(V[off[k]:off[k+1]][g==u],0).max() for u in np.unique(g))
            for u in np.unique(g):
                e=np.ptp(V[off[k]:off[k+1]][g==u],0).max()
                if e<.5*big: imp[off[k]:off[k+1]][g==u]=6
    nb=1+max(int(a['JOINTS_0'].max()) for a in A);S=np.zeros((len(V),nb),np.float32)
    for a,o in zip(A,off):
        w=a['WEIGHTS_0'].astype(np.float32);w/=np.maximum(w.sum(1,keepdims=True),1e-9);r=np.arange(len(w))+o
        for k in range(4): np.add.at(S,(r,a['JOINTS_0'][:,k].astype(int)),w[:,k])
    p=lambda x,t:x.ctypes.data_as(ctypes.POINTER(t));worst=ctypes.c_double();T=np.ascontiguousarray(T);L=lib()
    n=L.far(len(V),p(V,ctypes.c_float),p(pos,ctypes.c_int),int(np_),p(lock,ctypes.c_ubyte),p(imp,ctypes.c_float),nb,p(S,ctypes.c_float),len(T)//3,p(T,ctypes.c_int),want,ctypes.byref(worst));T=T[:3*n].reshape(-1,3)
    # light on what is left: each place looks the way its remaining faces do, or the old folds stay behind as dark wedges. Hair and eyes keep their own
    fn=np.cross(V[T[:,1]]-V[T[:,0]],V[T[:,2]]-V[T[:,0]]);G=np.zeros((np_,3));
    for k in range(3): np.add.at(G,pos[T[:,k]],fn)
    G/=np.maximum(np.linalg.norm(G,axis=1,keepdims=True),1e-12)
    for k,(a,n) in enumerate(zip(A,name)):
        if n.startswith(('hair','locks','brow','eyes')): continue
        o=a['NORMAL'].astype(np.float32);g=G[pos[off[k]:off[k+1]]];m=g*(1 if n.startswith('head') is False else .5)+o*(.25 if n.startswith('head') is False else .5);m[(g*o).sum(1)<-.2]=o[(g*o).sum(1)<-.2]
        a['NORMAL']=(m/np.maximum(np.linalg.norm(m,axis=1,keepdims=True),1e-9)).astype(np.float32)
    used={i for p_ in P for i in list(p_['attributes'].values())+[p_['indices']]};out=bytearray();views=[];acc=[];new={}
    def put(x,a,idx=False):
        while len(out)%4: out.append(0)
        views.append(dict(buffer=0,byteOffset=len(out),byteLength=x.nbytes,**({'target':34963 if idx else 34962} if idx is not None else {})));out.extend(x.tobytes());b={k:v for k,v in a.items() if k not in('bufferView','byteOffset','count','min','max')};b.update(bufferView=len(views)-1,count=len(x.reshape(-1)) if idx else len(x));acc.append(b);return len(acc)-1
    for i,a in enumerate(j['accessors']):
        if i not in used: new[i]=put(arr(j,B,i).copy(),a,None);acc[new[i]].update({k:a[k] for k in('min','max') if k in a})
    count={}
    for k,(q,a) in enumerate(zip(P,A)):
        t=T[pc[T[:,0]]==k]-off[k];u,inv=np.unique(t,return_inverse=True);count[name[k]]=(len(I[k])//3,len(t))
        if not len(t): raise SystemExit(f'{name[k]} is gone: ask for more triangles')
        for s,i in q['attributes'].items():
            x=a[s][u];q['attributes'][s]=put(np.ascontiguousarray(x),j['accessors'][i])
            if s=='POSITION': acc[-1].update(min=x.min(0).tolist(),max=x.max(0).tolist())
        q['indices']=put(inv.reshape(-1).astype(np.uint16),{'componentType':5123,'type':'SCALAR'},True)
    for s in j.get('skins',[]):
        if 'inverseBindMatrices' in s: s['inverseBindMatrices']=new[s['inverseBindMatrices']]
    assert not j.get('images') and not j.get('animations'),'pictures or movement inside: not handled'
    while len(out)%4: out.append(0)
    j['accessors'],j['bufferViews'],j['buffers']=acc,views,[dict(byteLength=len(out))];h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4)
    open(dst,'wb').write(struct.pack('<4sII',b'glTF',2,28+len(h)+len(out))+struct.pack('<I4s',len(h),b'JSON')+h+struct.pack('<I4s',len(out),b'BIN\0')+out);return count,worst.value/size
if __name__=='__main__':
    if sys.argv[1]=='--all': # every person in a folder that has no far body, or one older than himself
        import glob,lzma,tempfile
        for f in sorted(glob.glob(sys.argv[2]+'/*.glb.xz')):
            o=f[:-7]+'_far.glb.xz'
            if f.endswith('_far.glb.xz') or os.path.exists(o) and os.path.getmtime(o)>=os.path.getmtime(f): continue
            with tempfile.TemporaryDirectory() as d:
                open(d+'/a.glb','wb').write(lzma.open(f).read())
                try: c,w=far(d+'/a.glb',d+'/b.glb')
                except (SystemExit,AssertionError,KeyError) as e: print(os.path.basename(f),'left as he is:',e);continue
                open(o,'wb').write(lzma.compress(open(d+'/b.glb','rb').read(),preset=9));print(os.path.basename(o),sum(b for _,b in c.values()))
        sys.exit()
    c,w=far(sys.argv[1],sys.argv[2],int(sys.argv[3]) if len(sys.argv)>3 else 9000);print(os.path.basename(sys.argv[2]),sum(a for a,_ in c.values()),'->',sum(b for _,b in c.values()),'triangles;',', '.join(f'{n} {a}>{b}' for n,(a,b) in c.items()))
