"""python3 tools/folk_kin.py : the five people of the story get bodies like everybody else's -> assets/people/<name>.glb.xz. Made from bodies we already have: other cloth, other colours, another build, a hat or a cloak or a head borrowed. No pictures, nothing downloaded, the same every time. Owner: characters."""
import json,struct,lzma,os,numpy as np
ROOT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..')
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32,5120:np.int8,5122:np.int16};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16);TC={np.dtype(v):k for k,v in CT.items()};CN={v:k for k,v in NC.items()}
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def lin(h): # dyed with plants and worn for years: never as loud as the number
    c=lin0(h);l=c@[.2126,.7152,.0722];c=(l+(c-l)*.58)*(.40+.55*ss(.18,.70,l))+.003;return np.where(c<=.0031308,c*12.92,1.055*np.maximum(c,1e-9)**(1/2.4)-.055) # written as a screen colour: that is how Roblox reads it (measured 31 Dec; until then every cloth dyed here came out nearly black)
lin0=lambda h:np.array([(lambda c:c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4)(int(h[i:i+2],16)/255) for i in(1,3,5)])
RAW='c7123e8' # assets/people holds FINISHED bodies since 31 Dec (light, dressed, with a smile: tools/folk_smile.py). As they were made, 102,000 triangles each, they are in this commit
def raw(who):
    import subprocess
    r=subprocess.run(['git','show',f'{RAW}:assets/people/{who}.glb.xz'],capture_output=True)
    return lzma.decompress(r.stdout) if r.returncode==0 else lzma.open(f'assets/people/{who}.glb.xz').read()
class Body:
    def __init__(s,who):
        s.keep=isinstance(who,(bytes,bytearray))
        d=bytes(who) if isinstance(who,(bytes,bytearray)) else raw(who);l=struct.unpack('<I',d[12:16])[0];s.j=j=json.loads(d[20:20+l]);o=28+l;s.N=j['nodes'];s.par={c:i for i,x in enumerate(s.N) for c in x.get('children',[])};s.names=[s.N[i]['name'] for i in j['skins'][0]['joints']]
        def acc(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t=np.dtype(CT[a['componentType']]);n=NC[a['type']];return np.ndarray((a['count'],n),t,d,o+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride') or t.itemsize*n,t.itemsize)).copy()
        s.M={}
        for m in j['meshes']:
            p=m['primitives'][0];s.M[m['name']]=dict({k:acc(i) for k,i in p['attributes'].items()},I=acc(p['indices']).ravel().astype(np.uint32),_n={k:j['accessors'][i].get('normalized',False) for k,i in p['attributes'].items()},_m=p.get('material'))
        s.B={n:s.at(n) for n in s.names}
    def at(s,n):
        i=next(k for k,x in enumerate(s.N) if x['name']==n);p=np.zeros(3)
        while i is not None: p=p+np.array(s.N[i].get('translation',[0,0,0]));i=s.par.get(i)
        return p
    def paint(s,start,h,keep=1.,mul=None): # another colour, the same weave: light and dark stay where they were
        for n,m in s.M.items():
            if n.startswith(start) and 'COLOR_0' in m:
                c=m['COLOR_0'];g=1 if c.dtype==np.float32 else np.iinfo(c.dtype).max;v=c[:,:3]/g;l=v@[.2126,.7152,.0722];r=(l/max(l.mean(),1e-6))**keep;c[:,:3]=np.clip(lin(h)*r[:,None],0,1)*g
    def drop(s,*starts):
        for n in list(s.M):
            if n.startswith(starts): del s.M[n]
    def borrow(s,o,start,bone,scale=1.,move=(0,0,0),head=False): # a piece of somebody else's, laid on the same bone
        a,b=o.B[bone],s.B[bone]
        for n,m in o.M.items():
            if n.startswith(start):
                m={k:(v.copy() if isinstance(v,np.ndarray) else v) for k,v in m.items()};m['POSITION']=((m['POSITION']-a)*np.broadcast_to(scale,3)+b+np.array(move)).astype(np.float32);ix=np.array([s.names.index(x) for x in o.names]);m['JOINTS_0']=ix[m['JOINTS_0'].astype(int)].astype(m['JOINTS_0'].dtype)
                s.M[n if n not in s.M else n.replace('_','b_')]=m
    def cut(s,start,keep): # keep(points) -> which corners stay
        for n in list(s.M):
            if n.startswith(start):
                m=s.M[n];k=keep(m['POSITION']);t=m['I'].reshape(-1,3);t=t[k[t].all(1)];u=np.unique(t);r=np.zeros(len(k),np.uint32);r[u]=np.arange(len(u))
                for a in list(m):
                    if isinstance(m[a],np.ndarray) and a!='I': m[a]=m[a][u]
                m['I']=r[t].ravel().astype(np.uint32)
    def shape(s,f,*starts): # f(points) -> points
        for n,m in s.M.items():
            if not starts or n.startswith(starts): m['POSITION']=f(m['POSITION'].astype(float)).astype(np.float32)
    def renormal(s,*starts):
        for n,m in s.M.items():
            if n.startswith(starts):
                P=m['POSITION'].astype(float);_,w=np.unique(np.round(P,4),axis=0,return_inverse=True);w=w.ravel();q=np.zeros((w.max()+1,3));q[w]=P;t=w[m['I'].reshape(-1,3)];f=np.cross(q[t[:,1]]-q[t[:,0]],q[t[:,2]]-q[t[:,0]]);r=np.zeros_like(q)
                for e in range(3): np.add.at(r,t[:,e],f)
                r=(r/np.maximum(np.linalg.norm(r,axis=1,keepdims=True),1e-9))[w];o=m['NORMAL'];g=1 if o.dtype==np.float32 else np.iinfo(o.dtype).max;r*=np.sign((r*o).sum(1).mean()) or 1;m['NORMAL']=(r*g).astype(o.dtype)
    def add(s,name,like,P,I,C,W): # a piece of our own: corners, triangles, colour of each corner, {bone: weight of each corner}
        t=s.M[like];n=len(P);m={'_n':dict(t['_n']),'_m':t['_m'],'POSITION':np.asarray(P,np.float32),'I':np.asarray(I,np.uint32).ravel()}
        B=list(W);w=np.stack([np.asarray(W[b],float) for b in B],1);o=np.argsort(-w,1)[:,:4];v=np.take_along_axis(w,o,1);v/=np.maximum(v.sum(1,keepdims=True),1e-9);ix=np.array([s.names.index(b) for b in B])[o]
        if v.shape[1]<4: v=np.pad(v,((0,0),(0,4-v.shape[1])));ix=np.pad(ix,((0,0),(0,4-ix.shape[1])))
        m['JOINTS_0']=ix.astype(t['JOINTS_0'].dtype);g=1 if t['WEIGHTS_0'].dtype==np.float32 else np.iinfo(t['WEIGHTS_0'].dtype).max;m['WEIGHTS_0']=(v*g).astype(t['WEIGHTS_0'].dtype)
        c=np.zeros((n,t['COLOR_0'].shape[1]));c[:]=1;c[:,:3]=np.clip(C,0,1);g=1 if t['COLOR_0'].dtype==np.float32 else np.iinfo(t['COLOR_0'].dtype).max;m['COLOR_0']=(c*g).astype(t['COLOR_0'].dtype)
        for k in t:
            if isinstance(t[k],np.ndarray) and k not in m: m[k]=np.zeros((n,t[k].shape[1]),t[k].dtype)
        m['NORMAL']=np.asarray(P,np.float32)*0;f=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);r=np.zeros((n,3))
        for e in range(3): np.add.at(r,I[:,e],f)
        r/=np.maximum(np.linalg.norm(r,axis=1,keepdims=True),1e-9);g=1 if t['NORMAL'].dtype==np.float32 else np.iinfo(t['NORMAL'].dtype).max;m['NORMAL']=(r*g).astype(t['NORMAL'].dtype);s.M[name]=m
    def bone(s,n,p): s.B[n]=np.array(p,float)
    def scale(s,k):
        for m in s.M.values(): m['POSITION']=(m['POSITION']*k).astype(np.float32)
        s.B={n:p*k for n,p in s.B.items()}
    def save(s,who):
        from folk_smile import smile
        g=s.bytes();r=smile(bytearray(g))
        with lzma.open(f'assets/people/{who}.glb.xz','wb',preset=9) as q: q.write(r[0] if r else g)
        print(who,len(s.M),'pieces',os.path.getsize(f'assets/people/{who}.glb.xz')//1024,'KB')
    def bytes(s):
        j=s.j;ix={x['name']:i for i,x in enumerate(s.N)};w0={}
        for n in s.names: # bones back to steps from their parents
            p=s.par.get(ix[n]);pn=s.N[p]['name'] if p is not None else None;s.N[ix[n]]['translation']=[float(v) for v in s.B[n]-(s.B[pn] if pn in s.B else 0)]
        buf=bytearray();views=[];accs=[]
        def put(a,target=None,norm=False,mm=False):
            while len(buf)%4: buf.append(0)
            a=np.ascontiguousarray(a);views.append(dict(buffer=0,byteOffset=len(buf),byteLength=a.nbytes,**({'target':target} if target else {})));buf.extend(a.tobytes());n=1 if a.ndim==1 else a.shape[1];r=dict(bufferView=len(views)-1,componentType=TC[a.dtype],count=len(a),type=CN[n])
            if norm: r['normalized']=True
            if mm: r['min'],r['max']=[float(v) for v in a.min(0)],[float(v) for v in a.max(0)]
            accs.append(r);return len(accs)-1
        old={m['name']:i for i,m in enumerate(j['meshes'])};tmpl=next(x for x in s.N if 'mesh' in x);keep=[x for x in s.N if 'mesh' not in x];mesh=[]
        for n,m in s.M.items(): mesh.append(dict(name=n,primitives=[dict(attributes={k:put(v,34962,m['_n'][k],k=='POSITION') for k,v in m.items() if isinstance(v,np.ndarray) and k!='I'},indices=put(m['I'].astype(np.uint16) if len(m['POSITION'])<65536 else m['I'],34963),**({'material':m['_m']} if m['_m'] is not None else {}))]))
        ibm=np.zeros((len(s.names),16),np.float32)
        for i,n in enumerate(s.names): ibm[i,[0,5,10,15]]=1;ibm[i,12:15]=-s.B[n]
        name2=[x['name'] for x in keep];kids={x['name']:[s.N[c]['name'] for c in x.get('children',[]) if 'mesh' not in s.N[c]] for x in keep};roots=[s.N[i]['name'] for i in j['scenes'][0]['nodes'] if 'mesh' not in s.N[i]]
        holder=next((x['name'] for x in keep if any('mesh' in s.N[c] for c in x.get('children',[]))),None);new=[dict(name=n['name'],mesh=i,skin=0) for i,n in enumerate(mesh)]
        for x in keep:
            x.pop('children',None);c=[name2.index(k) for k in kids[x['name']]]+([len(keep)+i for i in range(len(new))] if x['name']==holder else [])
            if c: x['children']=c
        nodes=keep+new;sk=dict(j['skins'][0]);sk['joints']=[name2.index(n) for n in s.names];sk['inverseBindMatrices']=put(ibm)
        if 'skeleton' in sk: sk['skeleton']=name2.index(s.N[j['skins'][0]['skeleton']]['name'])
        out=dict(asset=dict(version='2.0',generator=j.get('asset',{}).get('generator','') if s.keep else 'folk_kin'),scene=0,scenes=[dict(nodes=[name2.index(r) for r in roots]+([] if holder else [len(keep)+i for i in range(len(new))]))],nodes=nodes,meshes=mesh,skins=[sk],accessors=accs,bufferViews=views,buffers=[dict(byteLength=len(buf)+(-len(buf)%4))])
        if 'materials' in j: out['materials']=[{k:v for k,v in m.items() if k in('name','doubleSided','alphaMode')}|{'pbrMetallicRoughness':{k:v for k,v in m.get('pbrMetallicRoughness',{}).items() if not k.endswith('Texture')}} for m in j['materials']]
        while len(buf)%4: buf.append(0)
        h=json.dumps(out,separators=(',',':')).encode();h+=b' '*(-len(h)%4);g=struct.pack('<4sII',b'glTF',2,28+len(h)+len(buf))+struct.pack('<I4s',len(h),b'JSON')+h+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf)
        return g
def stout(b,k,belly=.0,out=0.): # wider from the hips to the shoulders, a belly in front. Sleeves are left alone and the arms hang a little further out (out)
    hy,cy=b.B['Hips'][1],b.B['UpperArmR'][1];A={S:[i for i,n in enumerate(b.names) if n in('UpperArm'+S,'LowerArm'+S,'Hand'+S,'Fingers'+S,'Grip'+S)] for S in 'RL'}
    for n,m in b.M.items():
        w=m['WEIGHTS_0'].astype(float);w/=np.maximum(w.sum(1,keepdims=True),1e-9);J=m['JOINTS_0'].astype(int);r,l=(w*np.isin(J,A['R'])).sum(1),(w*np.isin(J,A['L'])).sum(1);p=m['POSITION'].astype(float);q=p.copy()
        if n.startswith(('robe','wool','jumper','suit','apron','skirt','waist')):
            y=p[:,1];f=ss(.9,hy-.5,y)*(1-ss(cy-.35,cy+.10,y))*(1-ss(.05,.45,r+l));q[:,0]*=1+k*f;q[:,2]=p[:,2]*(1+k*.8*f)-belly*f*np.exp(-((y-hy-.42)/.50)**2)*ss(.12,-.25,p[:,2])
        q[:,0]+=out*(r-l);m['POSITION']=q.astype(np.float32)
    for S,e in (('R',1),('L',-1)):
        for i in A[S]: b.B[b.names[i]]=b.B[b.names[i]]+np.array([out*e,0,0])
def tubes(L,k=6): # L = [(points, radii, flat)] -> corners, triangles, how far along (0..1), which one
    P,I,U,N,at=[],[],[],[],0
    for n,(q,r,flat) in enumerate(L):
        q=np.asarray(q,float);t=np.gradient(q,axis=0);t/=np.maximum(np.linalg.norm(t,axis=1,keepdims=True),1e-9);a=np.cross(t,[0,0,1.]);bad=np.linalg.norm(a,axis=1)<.05;a[bad]=[1,0,0];a/=np.linalg.norm(a,axis=1,keepdims=True);c=np.cross(t,a);m=len(q)
        for h in range(k): g=2*np.pi*h/k;P.append(q+(a*np.cos(g)+c*np.sin(g)*flat)*np.asarray(r)[:,None]);U.append(np.linspace(0,1,m));N.append(np.full(m,n))
        for h in range(k):
            x,y=at+h*m,at+(h+1)%k*m
            for i in range(m-1): I+=[[x+i,y+i,x+i+1],[y+i,y+i+1,x+i+1]]
        at+=m*k
    P=np.concatenate(P);I=np.array(I);return P,I,np.concatenate(U),np.concatenate(N)
def front(b,start,ys,half=.16,gap=.05): # how far out the clothes stand in front, at these heights
    P=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith(start)]);return np.array([P[(np.abs(P[:,1]-y)<.07)&(np.abs(P[:,0])<half)][:,2].min(initial=-.25)-gap for y in ys])
def face(b,wide=1.,long=1.,nose=0.,chin=0.):
    e,h=b.B['EyeR'],b.B['Head']
    def f(p):
        q=p.copy();y=p[:,1];w=ss(h[1]-.12,h[1]+.06,y);q[:,0]*=1+(wide-1)*w;q[:,1]=np.where(y>h[1]-.1,h[1]-.1+(y-h[1]+.1)*(1+(long-1)*w),y)
        n=np.exp(-(p[:,0]/.055)**2-((y-e[1]+.115)/.075)**2)*ss(e[2]+.02,e[2]-.10,p[:,2]);q[:,2]-=nose*n;q[:,1]-=nose*.35*n;c=np.exp(-(p[:,0]/.09)**2-((y-e[1]+.37)/.06)**2)*ss(e[2]+.12,e[2],p[:,2]);q[:,2]-=chin*c;return q
    return f
FB=('Head','Jaw','EyeR','LidR','BrowR','MouthR','EyeL','LidL','BrowL','MouthL','HairB','Beard1','Beard2')
def newhead(b,a,k,parts=('eyes','brow','hair','head')): # somebody else's head on this neck; the piece called hands also holds the inside of the mouth and the lids
    b.drop('head','eyes','brow','hair')
    for x in parts: b.borrow(a,x,'Neck',k)
    b.cut('hands',lambda p:p[:,1]<b.B['Neck'][1]-.3);a.cut('hands',lambda p:p[:,1]>a.B['Neck'][1]-.1);b.borrow(a,'hands','Neck',k)
    for n in FB: b.bone(n,b.B['Neck']+(a.B[n]-a.B['Neck'])*k)
def ambrose():
    b=Body('hob');e=b.B['EyeR'];y0=e[1]-.37
    stout(b,.36,.40,.09);b.shape(lambda p:p+np.stack([p[:,0]*.06,0*p[:,0],np.where(p[:,2]>0,.05,-.10)],1)*ss(2.,4.,p[:,1])[:,None],'cloak','lining','clasp')
    b.shape(face(b,1.10,1.0,.05),'head','eyes','brow')
    b.drop('beard');r=np.random.default_rng(7);L=[];T=[];jaw=e[1]-.36;end=b.B['Hips'][1]+.22 # the beard with a history: ninety locks from ear to ear, down over the belly to the belt
    ys=np.linspace(jaw+.2,end-.2,60);fr=np.minimum.accumulate(front(b,'robe',ys)[::1])
    ends=np.linspace(-.92,.92,9) # fine locks that gather into nine ends, not ninety ropes side by side (2 Jan: it looked like bark)
    for layer,num in ((0,40),(1,36),(2,32),(3,26)):
        for n in range(num):
            u=((n+r.uniform(.1,.9))/num*2-1)*.84;a=u*1.16;x0=np.sin(a)*(.208-.016*layer);z0=e[2]+.17-np.cos(a)*(.238+.009*layer);y0=jaw+.050+.18*np.abs(u)**1.6-.03*(1-abs(u))-.014*layer;ln=(y0-end)*(1-.46*abs(u)**1.4)*(1-.10*layer)*r.uniform(.84,1.05);m=10;t=np.linspace(0,1,m)
            to=ends[np.argmin(np.abs(ends-u+r.normal(0,.05)))];go=x0+(np.sin(to*1.16)*.208-x0)*.82*ss(.45,1,t)
            y=y0-ln*t;wide=1+1.00*np.sin(np.minimum(t*1.25,1)*np.pi*.62)-.80*t**2.2;ph,am=r.uniform(0,6),r.uniform(.006,.016);x=go*wide+am*np.sin(t*r.uniform(8,13)+ph)*ss(.05,.4,t);z=z0+(np.minimum(np.interp(-y,-ys,fr)-.026*layer-.02*np.cos((to-u)*9)*ss(.3,.8,t),z0-.02*t)-z0)*ss(.02,.42,t)+.10*np.abs(x)*ss(.1,.5,t)+am*.6*np.cos(t*10+ph)
            L.append((np.stack([x,y,z],1),(.027+.008*r.uniform(-1,1))*(1-.96*ss(.5,1,t))*(.18+.82*ss(0,.16,t)),.55));T.append(r.uniform(.60,1.30)*(1.18 if abs(u)<.25 else 1))
    P,I,U,Q=tubes(L,4);T=np.array(T)[Q];g=.92+.08*np.sin(np.arange(len(P))*2.4);col=lin('#b88a52')*(T*g*(.78+.34*U))[:,None];hang=ss(.12,.75,U);b.add('beardlong_Hair','tash_Hair',P,I,col,{'Jaw':(1-ss(.05,.30,U)),'Beard1':ss(.05,.30,U)*(1-hang*.6),'Beard2':hang*.45,'Chest':ss(.25,.7,U)*.55})
    M0=b.M['tash_Hair']['POSITION'].astype(float);my,mz=M0[:,1].mean()+.006,M0[:,2].min();L=[];T=[] # the moustache grows from under the nose, over the lip, out and down into the beard
    for s_ in(1,-1):
        for n in range(26):
            u=(n+r.uniform(.1,.9))/26;q=np.linspace(0,1,10);x0=.008+.085*u;ln=r.uniform(.24,.33)*(1-.35*u);x=s_*(x0+ln*.55*np.sin(q*1.35));y=my+.030-.018*u-.02*q-ln*.95*q**1.7+r.uniform(-.006,.006);z=mz-.004-.022*np.sin(q*np.pi*.8)*(1-.4*u)+.115*(np.abs(x)/.20)**2*.55-.05*q**2+r.uniform(-.008,.004)
            L.append((np.stack([x,y,z],1),.0135*(1-.94*ss(.5,1,q))*(.55+.45*ss(0,.15,q)),.7));T.append(r.uniform(.7,1.3))
    P,I,U,Q=tubes(L,5);old=b.M['tash_Hair'];b.add('tash2_Hair','tash_Hair',P,I,lin('#c09258')*np.array(T)[Q][:,None],{'Head':1-ss(.15,.7,U)*.75,'Jaw':ss(.15,.7,U)*.75});b.M['tash_Hair']=b.M.pop('tash2_Hair')
    b.shape(lambda p:p+np.stack([0*p[:,0],.012+0*p[:,0],-.02+0*p[:,0]],1),'brow')
    k=Body('crake');b.drop('hair');wd=lambda q:np.abs(np.concatenate([m['POSITION'] for n,m in q.M.items() if n.startswith('head')])[:,0]).max();b.borrow(k,'hair','EyeR',[wd(b)/wd(k)*1.03,1.05,1.04]) # hair for when the hat comes off: a grey-brown fringe round a bare crown
    b.cut('hair',lambda p:~((p[:,2]<b.B['EyeR'][2]+.17)&(np.abs(p[:,0])<.26)&(p[:,1]>b.B['EyeR'][1]-.02)))
    for m in [m for n,m in b.M.items() if n.startswith('hair')]:
        p=m['POSITION'];p[:,0]-=(p[:,0].max()+p[:,0].min())/2;to=b.B['EyeR'][1]+.12;q=ss(to-.01,to+.12,p[:,1])[:,None];c=np.array([b.B['Head'][0],0,b.B['Head'][2]]);p[:]=(p*(1-q)+((p-c)*[.84,1,.84]+c-[0,.06,0])*q).astype(np.float32)
    hy=b.M['hat_Felt']['POSITION'][:,1].min();b.drop('hat','band');h=b.B['Head'];r=np.random.default_rng(11);n=64;cz=h[2]-.02
    prof=[(.245,-.02),(.26,.01),(.46,.0),(.70,.015),(.86,.05),(.90,.085),(.86,.10),(.68,.055),(.45,.04),(.285,.07),(.270,.15),(.262,.22),(.255,.30),(.245,.38),(.225,.46),(.196,.54),(.160,.61),(.115,.67),(.062,.71),(0,.72)];V=[];C=[] # wide, crumpled, sat on more than once: the hat everybody remembers
    for i,(R_,y) in enumerate(prof):
        for k in range(n):
            a=2*np.pi*k/n;up=ss(.12,.40,y);br=ss(.30,.85,R_)*(y<.12);w=br*(.075*np.sin(2*a+.6)+.045*np.sin(3*a+2.2)+.018*np.sin(7*a));f=1+up*(.10*np.sin(2*a+y*9)+.07*np.sin(3*a-y*13+1)+.04*np.sin(6*a+y*21));sag=-.16*up*np.exp(-(np.angle(np.exp(1j*(a-3.6)))/1.1)**2);V.append([R_*f*np.sin(a)+.13*max(0,y-.2),hy+y*1.02+w+sag-.030*np.sin(y*26+a)*up,cz-R_*f*np.cos(a)*1.07+.20*max(0,y-.2)]);q=.80+.26*r.uniform()+.20*np.sin(y*26+a)*up-.12*br;C.append(lin('#5a4030')*q if not .06<y<.17 or R_>.35 else lin('#a8502c')*(.85+.25*r.uniform()))
    I=np.array([[i*n+k,i*n+(k+1)%n,(i+1)*n+k] for i in range(len(prof)-1) for k in range(n)]+[[i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k] for i in range(len(prof)-1) for k in range(n)]);V=np.array(V);tp=.6*ss(.35,.7,V[:,1]-hy);b.add('hat_Felt','robe_Felt',V,I[:,::-1],np.array(C),{'Hat':1-tp,'HatTip':tp})
    # the staff: a root that was asked nicely, and what it holds. Hangs on GripL; its long axis is the grip's -Z (client/Anim/customer stands it up)
    G=b.B['GripL'];m=40;t=np.linspace(-2.35,3.05,m);wx,wy=.035*np.sin(t*1.7+1)+.018*np.sin(t*4.1),.030*np.sin(t*1.3)+.016*np.sin(t*5.3);rad=(.052+.012*np.sin(t*6.1)+.010*np.sin(t*11))*(1-.25*ss(-.5,-2.3,t))
    L=[(np.stack([wx,wy,-t],1),rad,1.)];T=[1.]
    for q in range(5): # roots that close round the crystal
        a=q*2*np.pi/5+.3;u=np.linspace(0,1,14);o=.055+.135*np.sin(u*np.pi*.80);L.append((np.stack([wx[-1]+o*np.cos(a+u*1.1),wy[-1]+o*np.sin(a+u*1.1),-(2.95+u*.62)],1),.030*(1-.72*u),1.));T.append(1.1)
    P,I,U,Q=tubes(L,7);P=P+G;b.add('staff_Leather','boots_Leather',P,I,lin('#6a4c30')*(np.array(T)[Q]*(.80+.28*np.sin(np.arange(len(P))*1.7)))[:,None],{'GripL':np.ones(len(P))})
    c0=np.array([wx[-1],wy[-1],0]);pr=[(0,3.02),(.075,3.02),(.078,3.10),(.071,3.20),(.074,3.29),(.066,3.335),(.050,3.325),(.030,3.300),(.011,3.300),(.011,3.37),(.008,3.43),(0,3.435)];ks=14;kv=[];kc=[] # his name is Wick: the stub of a candle, run down on one side, and out. (A green crystal until 2 Jan: every wizard has one)
    for z,(r_,y_) in enumerate(pr):
        for g in range(ks): a=g*2*np.pi/ks;run=1+.16*np.exp(-((a-1.9)/.45)**2)*(2<=z<=5)+.09*np.exp(-((a-4.4)/.35)**2)*(1<=z<=4);kv.append(c0+[r_*run*np.cos(a),r_*run*np.sin(a),-(y_-.05*(z in(5,6))*np.exp(-((a-1.9)/.6)**2))]);kc.append([.055,.045,.04] if z>=8 else [.82,.70,.47] if z<6 else [.60,.47,.28])
    kv=np.array(kv)+G;ki=np.array([[a*ks+g,a*ks+(g+1)%ks,(a+1)*ks+g] for a in range(len(pr)-1) for g in range(ks)]+[[a*ks+(g+1)%ks,(a+1)*ks+(g+1)%ks,(a+1)*ks+g] for a in range(len(pr)-1) for g in range(ks)])
    f=np.cross(kv[ki[:,1]]-kv[ki[:,0]],kv[ki[:,2]]-kv[ki[:,0]]);o=kv[ki].mean(1)-G-c0;o[:,2]=0;ki=ki if (f*o).sum()>0 else ki[:,::-1];b.add('candle_Eyes','eyes_Eyes',kv,ki,np.array(kc),{'GripL':np.ones(len(kv))})
    b.renormal('robe','cloak','lining')
    for s,c in (('robe','#6b4a30'),('cloak','#2f6b46'),('lining','#7a4a2a'),('beard','#bda88a'),('tash','#c8b496'),('hair','#a5937a'),('brow','#9a8464'),('boots','#3a2a1c')): b.paint(s,c,.9)
    b.scale(1.03);b.save('ambrose')
def hollow(face_of='walter',wide=.94,long=1.05,nose=.006,chin=.010,hair_of='crake'): # fifty, thin, courteous, immaculate: grey swept hair, a face with time in it, and you would trust him with your keys
    b=Body('brimble');k=Body('crake');a=Body(face_of);b.drop('tash','beard');hb=b.B['Head'].copy();newhead(b,a,1.0,('eyes','brow','head'));h=Body(hair_of);b.drop('hair')
    hw=lambda q:np.abs(np.concatenate([m['POSITION'] for n,m in q.M.items() if n.startswith('head')])[:,0]).max();z=hw(a)/hw(h);b.borrow(h,'hair','EyeR',[z,1.,1.]) # his own width of head under somebody else's hair
    for m in [m for n,m in b.M.items() if n.startswith('hair')]: m['POSITION'][:,0]+=(-(b.B['EyeR'][0]-h.B['EyeR'][0]*z))
    b.shape(lambda p:p+(b.B['Head']-hb),'hat','band')
    for s in ('cloak','lining','clasp'): b.borrow(k,s,'Chest',[1.04,b.B['Chest'][1]/k.B['Chest'][1],1.04])
    thin=face(b,wide,long,nose,chin);b.shape(thin,'head','eyes','brow','hair');b.shape(lambda p:np.where(p[:,1:2]>b.B['Neck'][1]-.05,thin(p),p),'hands');[b.bone(n,thin(b.B[n][None])[0]) for n in FB if n not in('Head','HairB')]
    rim=min(m['POSITION'][:,1].min() for n,m in b.M.items() if n.startswith('hat'));to=b.B['EyeR'][1]+.135;b.shape(lambda p:(p-[0,rim,0])*[.97,1.12,.99]+[0,to,0],'hat','band') # it sits on his brow, not on his hair
    for m in [m for n,m in b.M.items() if n.startswith(('hair','head'))]: # and the hair lies flat under it
        p=m['POSITION'];q=ss(to-.01,to+.10,p[:,1])[:,None];c=np.array([b.B['Head'][0],0,b.B['Head'][2]]);p[:]=(p*(1-q)+((p-c)*[.86,1,.86]+c-[0,.05,0])*q).astype(np.float32)
    e=b.B['EyeR'] # shaved within the hour, and pale: he is seldom out by day
    for m in [m for n,m in b.M.items() if n.startswith('head')]:
        g=1 if m['COLOR_0'].dtype==np.float32 else np.iinfo(m['COLOR_0'].dtype).max;c=m['COLOR_0'][:,:3].astype(float)/g;P=m['POSITION'];ch=c[(np.abs(P[:,1]-e[1]+.13)<.04)&(P[:,2]<e[2]+.06)]
        if len(ch): cheek=np.median(ch,0)
        k=ss(e[1]-.12,e[1]-.22,P[:,1])*ss(e[1]-.62,e[1]-.50,P[:,1])*(1-ss(1.75,2.2,c[:,0]/np.maximum(c[:,1],1e-4)))[:]*.80;c=c*(1-k[:,None])+cheek*k[:,None]*(.55+.45*c.sum(1,keepdims=True)/max(cheek.sum(),1e-6)).clip(.7,1.05)
        c=c.mean(1,keepdims=True)*.14+c*.86;m['COLOR_0'][:,:3]=np.clip(c*[.99,1.02,1.07],0,1)*g
    for s,c in (('suit','#4d545e'),('cloak','#363c45'),('lining','#59616d'),('hat','#343941'),('band','#9aa3ad'),('tie','#aab4c0'),('shirt','#d4d8dc'),('hair','#a2a8b0'),('brow','#7f848c'),('boots','#1d1f22'),('clasp','#c9d0d8')): b.paint(s,c,.8)
    b.scale(1.05);b.save('hollow')
def tansy():
    b=Body('dorcas');stout(b,.05,.20);b.shape(face(b,1.04,1.05,.11,.06),'head','eyes','brow');b.renormal('robe')
    b.shape(lambda p:p+np.stack([p[:,0]*.03,0*p[:,0],-.075*ss(.05,-.2,p[:,2])],1),'shawl','fringe')
    b.drop('hat');h=b.B['Head'];e=b.B['EyeR'];cy=e[1]+.13;cz=h[2]-.03;n=56;prof=[(.255,-.03),(.27,.0),(.42,-.035),(.56,-.03),(.60,.005),(.55,.02),(.40,.015),(.275,.05),(.262,.12),(.250,.20),(.222,.34),(.188,.48),(.158,.60),(.128,.72),(.096,.84),(.060,.95),(.022,1.03),(0,1.04)];V=[];C=[];r=np.random.default_rng(3)
    for i,(R_,y) in enumerate(prof): # pointed, slept in, and it gave way half up
        for k in range(n):
            a=2*np.pi*k/n;t=np.clip(y/1.04,0,1);w=(.030*np.sin(2*a+1)+.020*np.sin(3*a+4)) if .3<R_<.7 else 0;f=1+(.055*np.sin(a*3+y*19)+.04*np.sin(a*5-y*31))*ss(.12,.4,y);bx=.05*t+.42*max(0,t-.42)**1.3;bz=.10*t+.62*max(0,t-.42)**1.25;V.append([R_*f*np.sin(a)*1.0+bx,cy+y-.55*max(0,t-.5)**1.6*1.04+w-.018*np.sin(y*34)*ss(.3,.5,y),cz-R_*f*np.cos(a)*1.1+bz]);C.append(lin('#2f3a26')*(.80+.30*r.uniform()+.12*np.sin(y*34)) if not .045<y<.125 else lin('#6b5a2e')*(.9+.2*r.uniform()))
    I=np.array([[i*n+k,i*n+(k+1)%n,(i+1)*n+k] for i in range(len(prof)-1) for k in range(n)]+[[i*n+(k+1)%n,(i+1)*n+(k+1)%n,(i+1)*n+k] for i in range(len(prof)-1) for k in range(n)]);V=np.array(V);tp=ss(.45,.95,V[:,1]-cy);b.add('hat_Felt','robe_Felt',V,I[:,::-1],np.array(C),{'Hat':1-tp,'HatTip':tp})
    b.drop('hair');L=[];T=[] # hair like a hedge in winter
    for q in range(150):
        a=r.uniform(.62,2*np.pi-.62);st=np.array([np.sin(a)*.205,e[1]+r.uniform(-.02,.12),h[2]-.02-np.cos(a)*.235]);m=11;t=np.linspace(0,1,m);ln=r.uniform(.30,.62);o=np.array([np.sin(a),0,-np.cos(a)]);k1,k2=r.uniform(0,6,2);x=st+o*(.13*np.sin(t*2.2)[:,None]*r.uniform(.5,1.5))+np.stack([.045*np.sin(t*r.uniform(5,12)+k1)*t,-ln*t**1.15,.045*np.cos(t*r.uniform(5,12)+k2)*t],1);L.append((x,np.maximum(.024*(1-t**1.5)*r.uniform(.6,1.25),.0015),.7));T.append(r.uniform(.6,1.25))
    P,I,U,Q=tubes(L,5);b.add('hair_Hair','brow_Hair',P,I,lin('#a9a694')*(np.array(T)[Q]*(.75+.35*U))[:,None],{'Head':1-.75*ss(.2,.9,U),'HairB':.75*ss(.2,.9,U)})
    for s,c in (('robe','#3d4a2c'),('shawl','#5c5136'),('fringe','#6d6140'),('brow','#6f7468'),('ladyboots','#2a2018')): b.paint(s,c,.95)
    b.save('tansy')
def brack():
    b=Body('martha');n=Body('nib');b.drop('hat','band');b.borrow(n,'hat','Head',1.16,(0,.03,0));stout(b,.24,.10,.07);b.shape(face(b,1.10,.98),'head','eyes','brow');b.renormal('wool','jumper')
    y=b.B['LowerArmR'][1]+.15;top=b.B['Chest'][1]+.8;b.shape(lambda p:np.stack([p[:,0],np.where(p[:,1]<top,top-(top-p[:,1])*.62,p[:,1]),p[:,2]],1),'cloak','lining')
    for s,c in (('wool','#22314f'),('jumper','#27395c'),('cloak','#1a2742'),('lining','#7c1526'),('hat','#1a2742'),('boots','#17130f'),('clasp','#d9a648'),('hair','#7a3b1f'),('brow','#5e2d17')): b.paint(s,c,.95)
    b.scale(1.15);b.save('brack')
def pip():
    b=Body('nib');newhead(b,Body('ivy'),.90,('eyes','brow','head'));b.drop('hair','locks');b.borrow(Body('fenella'),'hair','Neck',.90) # Ivy's open face, Fenella's hair. (Until 2 Jan all of Fenella's: a grown man looked out of it, and grinned)
    h=b.B['Head'];girl=face(b,1.08,.90,-.016,-.006) # a child's face: round, short, a small nose, big eyes, a small mouth
    eR,mY=b.B['EyeR'].copy(),b.B['MouthR'][1]
    def young(p):
        q=p.copy();y=p[:,1];z=ss(eR[2]+.16,eR[2]+.02,p[:,2]) # front of the face only
        k=np.exp(-((y-mY)/.075)**2)*ss(.17,.07,np.abs(p[:,0]))*z;q[:,0]*=1-.25*k # the mouth
        q[:,1]+=.060*ss(eR[1]-.12,mY-.14,y)*ss(h[1]-.50,h[1]-.25,y)*z # less chin
        q[:,0]*=1-.10*ss(mY+.02,mY-.13,y)*ss(h[1]-.50,h[1]-.25,y)*z # and narrower
        c=np.exp(-((np.abs(p[:,0])-.115)/.06)**2-((y-eR[1]+.13)/.07)**2)*z;q[:,2]-=.014*c;q[:,0]+=.012*c*np.sign(p[:,0]) # cheeks
        return girl(q)
    e0=b.B['EyeR'].copy();b.shape(young,'head','brow','hair','hands','eyes')
    for n in FB:
        if n not in('Head','HairB'): b.bone(n,young(b.B[n][None])[0])
    def eyes(p):
        q=p.copy()
        for s_ in (1,-1):
            c=b.B['EyeR']*[s_,1,1];d=np.sqrt(((p-c)**2).sum(1));k=np.exp(-(d/.075)**2)*.24;q+=(p-c)*k[:,None]*[1,1,.0]
        return q
    b.shape(eyes,'head','hands','eyes');by=b.M['brow_Hair']['POSITION'][:,1].mean();b.shape(lambda p:np.stack([p[:,0]*.94,by+.006+(p[:,1]-by)*.62,p[:,2]-.004],1),'brow');hy=b.M['hat_Tweed']['POSITION'][:,1].min();b.shape(lambda p:p+[0,-.03,.0],'hat')
    b.cut('hair',lambda p:p[:,1]>h[1]-.09-.10*ss(-.02,.16,p[:,2]-h[2])) # the rest is drawn into the plaits
    def nape(p): k=ss(h[1]+.10,h[1]-.10,p[:,1])*.22;q=p.copy();q[:,0]*=1-k*.6;q[:,2]=h[2]+(p[:,2]-h[2])*(1-k);return q
    b.shape(nape,'hair');b.renormal('hair');L=[];T=[];r=np.random.default_rng(5)
    for s_ in (1,-1): # two plaits, three strands each, over the scarf and down the front
        m=64;t=np.linspace(0,1,m);y=h[1]-.02-1.02*t;x=s_*(.215+.075*np.sin(np.minimum(t*2.2,1)*np.pi*.5)-.05*t);sf=np.interp(-y,-np.linspace(h[1],h[1]-1.2,40),front(b,('scarf','waist'),np.linspace(h[1],h[1]-1.2,40),.34,.055));z=h[2]-.02+(np.minimum(sf,h[2]-.1)-h[2]+.02)*ss(.02,.30,t);R0=.047*(1-.45*t)
        for g in range(3):
            f=t*30+g*2*np.pi/3;L.append((np.stack([x+R0*1.05*np.sin(f),y,z-R0*.62*np.sin(2*f)],1),R0*.80*(1-.6*ss(.95,1,t)),1.));T.append(1+.12*g-.1)
        L.append((np.stack([x[-4]+.004*np.zeros(8),y[-1]-.13*np.linspace(0,1,8),z[-1]+0*np.zeros(8)],1),.034*np.sin(np.linspace(.35,np.pi*.97,8)),1.));T.append(.9)
    P,I,U,Q=tubes(L,7);b.add('plait_Hair','brow_Hair',P,I,lin('#c5612a')*(np.array(T)[Q]*(.82+.18*np.sin(np.arange(len(P))*1.9)))[:,None],{'Head':1-ss(.05,.35,U),'Chest':ss(.05,.35,U)})
    for s,c in (('boots','#3f2a1b'),('waist','#8a5a33'),('trousers','#4b4436'),('hat','#5d6b3c'),('scarf','#c46a34'),('hair','#c5612a'),('brow','#8f4520'),('shirt','#cdbb9a')): b.paint(s,c,.95)
    b.scale(.90);b.save('pip')
# three whose own faces came out wrong: a squashed nose and a flat skull, a chin like a shovel, cheeks like dough. Safe to run twice: every piece of the old head goes
def swap(who,donor,wide=1,long=1,nose=0,chin=0,keep=(),tash=None,hair=None,brow=None,skin=None):
    b=Body(who);a=Body(donor);hb=b.B['Head'].copy();old=b.M;kept={n:m for n,m in b.M.items() if n.startswith(keep)} if keep else {};parts=[p for p in('eyes','brow','hair','head') if p not in keep]
    if tash: b.drop('tash')
    newhead(b,a,1.0,parts)
    if tash: b.borrow(a,'tash','Neck',1.0)
    b.M.update(kept);b.shape(lambda p:p+(b.B['Head']-hb),'hat','band',*keep)
    f=face(b,wide,long,nose,chin);b.shape(f,'head','eyes','brow','tash',*(() if 'hair' in keep else ('hair',)));b.shape(lambda p:np.where(p[:,1:2]>b.B['Neck'][1]-.05,f(p),p),'hands');[b.bone(n,f(b.B[n][None])[0]) for n in FB if n not in('Head','HairB')]
    H=[m['POSITION'][:,1].min() for n,m in b.M.items() if n.startswith('hat')]
    if H: h=b.B['Head'];b.shape(lambda p:p-np.stack([p[:,0]-h[0],0*p[:,0]+.35,p[:,2]-h[2]],1)*.11*ss(min(H)-.03,min(H)+.10,p[:,1])[:,None],'hair') # it lies flat under the hat
    for s,c in (('hair',hair),('brow',brow),('tash',hair)):
        if c: b.paint(s,c,.9)
    b.save(who)
def osric(): swap('osric','rafe',1.07,.97,-.01,.0,hair='#5a4030',brow='#4a3426')
def silas(): swap('silas','hugh',.92,1.07,.022,.006,hair='#4a3a2c',brow='#3c2e22') # the ratcatcher: thin and wary; before, ears like jug handles on a squeezed face
def percy(): swap('percy','tobias',.97,1.03,.02,.008,tash=True,hair='#6e4a2e',brow='#5a3c26')
def moll(): swap('moll','fenella',1.12,.96,.012,-.004,hair='#c9ab74',brow='#a08256')
def collector(): # comes by private coach and wants only what is rare: plum velvet, a top hat, a white pointed beard, a gold eyeglass on a chain
    b=Body('crake');a=Body('enoch');t=Body('brimble');b.drop('tash','beard','hat','band')
    c0=[m['COLOR_0'][m['POSITION'][:,1]<q.B['Chest'][1]][:,:3].astype(float).mean(0) for q in(b,a) for m in(q.M['hands_Skin'],)] # his own hands, not the other man's
    m=b.M['hands_Skin'];m['COLOR_0'][:,:3]=np.clip(m['COLOR_0'][:,:3]*(c0[1]/c0[0]),0,255 if m['COLOR_0'].dtype==np.uint8 else np.iinfo(m['COLOR_0'].dtype).max if m['COLOR_0'].dtype!=np.float32 else 1)
    newhead(b,a,1.0);b.borrow(a,'beard','Neck',1.0);b.borrow(t,'hat','Head',1.0);b.borrow(t,'band','Head',1.0)
    f=face(b,.95,1.03,.006,.010);b.shape(f,'head','eyes','brow','hair','beard');b.shape(lambda p:np.where(p[:,1:2]>b.B['Neck'][1]-.05,f(p),p),'hands');[b.bone(n,f(b.B[n][None])[0]) for n in FB if n not in('Head','HairB')]
    e=b.B['EyeL'];t=np.linspace(0,2*np.pi,29);R=.062;c=e+np.array([-.004,-.004,-.052]);ring=np.stack([c[0]+R*np.sin(t),c[1]+R*np.cos(t),c[2]+.10*(np.abs(R*np.sin(t)))*(np.sin(t)<0)],1)
    q=np.linspace(0,1,26);p0=ring[21];y1=b.B['Chest'][1]+.42;p1=np.array([-.20,y1,front(b,'suit',np.array([y1]),.26)[0]+.01]);ch=p0*(1-q)[:,None]+p1*q[:,None];ch[:,0]-=.11*np.sin(q*np.pi)*(1-q*.4);ch[:,1]-=.30*np.sin(q*np.pi)**1.3;ch[:,2]-=.03*np.sin(q*np.pi)
    P,I,U,Q=tubes([(ring,np.full(29,.0085),1.),(ch,np.full(26,.0065),1.)],6);g=lin('#d9a441')*(np.where(Q==0,1.1,.85+.35*(np.arange(len(P))//6%2)))[:,None];w=np.where(Q==0,1.,1-ss(.15,.75,U));b.add('monocle_Metal','clasp_Metal',P,I,g,{'Head':w,'Chest':1-w})
    for s,c in (('suit','#64324f'),('cloak','#2c2834'),('lining','#8e3142'),('hat','#29232c'),('band','#b48b3f'),('tie','#c8a050'),('shirt','#e0d6c2'),('boots','#1f1917'),('hair','#cdc8be'),('beard','#d6d1c7'),('brow','#b9b3a8')): b.paint(s,c,.9)
    b.scale(.985);b.save('collector')
def clerk(): # of the Wandmakers' Guild: let himself into a hall nobody had opened for fifteen years and lit the fire. Long thin old face, gold spectacles, a velvet cap with a tassel, a bottle-green gown, two white bands at the neck, ink on his fingers
    b=Body('ezra');a=Body('fred');h0=b.B['Head'].copy();b.drop('hat','band','tash','beard','hair','locks');newhead(b,a,1.0)
    f=face(b,.90,1.09,.020,.012);b.shape(f,'head','eyes','brow','hair');b.shape(lambda p:np.where(p[:,1:2]>b.B['Neck'][1]-.05,f(p),p),'hands');[b.bone(n,f(b.B[n][None])[0]) for n in FB if n not in('Head','HairB')]
    S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head') and n.endswith('_Skin')]).astype(float);e,e2=b.B['EyeR'],b.B['EyeL'];top=S[:,1].max();U=S[S[:,1]>e[1]+.18];c=(U.max(0)+U.min(0))/2;H=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('hair')]).astype(float)
    # the cap: a low drum of velvet round the crown, a little to one side, gathered under a button
    k=44;th=np.linspace(0,2*np.pi,k,endpoint=False);y0=e[1]+.235;q=np.concatenate([S,H]);q=q[np.abs(q[:,1]-y0-.03)<.06];an=np.arctan2(q[:,0]-c[0],q[:,2]-c[2]);rr=np.hypot(q[:,0]-c[0],q[:,2]-c[2]);R=np.array([np.percentile(rr[np.abs(np.angle(np.exp(1j*(an-x))))<.25],95) for x in th])
    for _ in range(4): R=(np.roll(R,1)+2*R+np.roll(R,-1))/4
    hi=max(top+.045-y0,.20);prof=[(1.015,.0),(1.05,.004),(1.055,.03),(1.05,.5*hi),(1.045,.80*hi),(1.0,.93*hi),(.86,1.0*hi),(.55,1.05*hi),(.25,1.06*hi),(.06,1.045*hi)];P=[];C=[]
    for i,(s,y) in enumerate(prof):
        g=1+.018*np.sin(th*11)*(i>5)*(s>.2);P.append(np.stack([c[0]+R*s*g*np.sin(th),np.full(k,y0+y)-.16*(R*s*np.cos(th))*.5,c[2]+R*s*g*np.cos(th)],1));v=lin('#3a1420') if i>2 else lin('#8a6a2c');C.append(np.repeat((v*(.9+.2*(np.arange(k)%2)*(i<=2)))[:,None] if v.ndim>1 else v[None]*(1+.10*np.sin(th*11)*(i>5))[:,None],1,0).reshape(-1,3) if v.ndim==1 else np.repeat(v[None],k,0))
    I=[[i*k+j,i*k+(j+1)%k,(i+1)*k+j] for i in range(len(prof)-1) for j in range(k)]+[[i*k+(j+1)%k,(i+1)*k+(j+1)%k,(i+1)*k+j] for i in range(len(prof)-1) for j in range(k)];P=np.concatenate(P);C=np.concatenate(C);I=np.array(I);fn=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]])
    if (fn*(P[I].mean(1)-[c[0],y0+.1,c[2]])).sum()<0: I=I[:,::-1]
    b.add('hat_Felt','robe_Felt',P,I,C,{'Head':np.ones(len(P))})
    p0=np.array([c[0],y0+1.06*hi,c[2]]);x=np.linspace(0,1,18);rm=R[int(k*.30)];cord=np.stack([p0[0]+(rm+.05)*x**.8*np.sin(1.9),p0[1]+.03*np.sin(x*np.pi)-.19*x**3,p0[2]+(rm+.05)*x**.8*np.cos(1.9)],1);L=[(cord,np.full(18,.009),1.)];tip=cord[-1];rg=np.random.default_rng(5)
    L.append((np.stack([np.full(6,tip[0]),tip[1]-np.linspace(0,.05,6),np.full(6,tip[2])],1),np.array([.008,.022,.026,.024,.018,.014]),1.))
    for i in range(16): w=rg.normal(0,.017,2);y=np.linspace(0,1,7);L.append((np.stack([tip[0]+w[0]*(.4+y),tip[1]-.045-.15*y,tip[2]+w[1]*(.4+y)],1),np.full(7,.0058),1.))
    L.append((np.stack([np.full(5,p0[0]),p0[1]+np.linspace(-.01,.02,5),np.full(5,p0[2])],1),np.array([.03,.036,.032,.02,.004]),1.));P,I,Uu,Q=tubes(L,6);b.add('tassel_Knit','robe_Felt',P,I,np.repeat(lin('#c79a3e')[None],len(P),0)*(.85+.3*rg.random(len(P)))[:,None],{'Head':np.ones(len(P))})
    # spectacles, low on the nose
    L=[];t=np.linspace(0,2*np.pi,27);ry=.050;rx=.060;face_z=lambda x,y:S[(np.abs(S[:,0]-x)<.03)&(np.abs(S[:,1]-y)<.03)][:,2].min(initial=e[2]-.02);cy=e[1]-.030;z=min(e[2],e2[2])-.078
    for g in(e,e2): L.append((np.stack([g[0]+rx*np.sin(t),cy+ry*np.cos(t),np.full(27,z)+.05*np.abs(np.sin(t))**2*(np.sign(g[0])*np.sin(t)>0)],1),np.full(27,.0062),1.))
    s=np.sign(e[0]);w=np.linspace(-1,1,9);L.append((np.stack([w*(abs(e[0])-rx)*s,cy+.014+.016*(1-w**2),np.full(9,z-.012)],1),np.full(9,.006),1.))
    for g in(e,e2): sg=np.sign(g[0]);o=abs(g[0])+rx;w=np.linspace(0,1,12);ear=S[(np.abs(S[:,1]-cy)<.05)&(S[:,2]>c[2]-.06)&(S[:,2]<c[2]+.04)];ex=np.abs(ear[:,0]).max() if len(ear) else .28;L.append((np.stack([sg*(o+(ex+.006-o)*np.minimum(w*1.6,1)),cy+.02-.02*w,z+.05+(c[2]+.03-z-.05)*w],1),np.full(12,.0052),1.))
    P,I,_,_=tubes(L,6);b.add('specs_Metal','robe_Felt',P,I,np.repeat(lin('#d2a24a')[None],len(P),0),{'Head':np.ones(len(P))})
    for s_,c_ in (('robe','#2f5f4c'),('hair','#d9d5cc'),('brow','#c9c4ba'),('boots','#17130f')): b.paint(s_,c_,.9)
    b.bands=True;b.scale(1.03);b.save('clerk')
def edie(): swap('edie','granny',.95,1.04,.016,.006,hair='#a59b8e',brow='#857a6c') # her nose and her chin met like a nutcracker
if __name__=='__main__':
    import sys;os.chdir(ROOT)
    for f in (sys.argv[1:] or ('ambrose','hollow','tansy','brack','pip')): globals()[f]()
