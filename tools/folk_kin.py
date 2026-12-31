"""python3 tools/folk_kin.py : the five people of the story get bodies like everybody else's -> assets/people/<name>.glb.xz. Made from bodies we already have: other cloth, other colours, another build, a hat or a cloak or a head borrowed. No pictures, nothing downloaded, the same every time. Owner: characters."""
import json,struct,lzma,os,numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32,5120:np.int8,5122:np.int16};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16);TC={np.dtype(v):k for k,v in CT.items()};CN={v:k for k,v in NC.items()}
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def lin(h): # dyed with plants and worn for years: never as loud as the number
    c=lin0(h);l=c@[.2126,.7152,.0722];return (l+(c-l)*.52)*.95+.004
lin0=lambda h:np.array([(lambda c:c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4)(int(h[i:i+2],16)/255) for i in(1,3,5)])
class Body:
    def __init__(s,who):
        d=lzma.open(f'assets/people/{who}.glb.xz').read();l=struct.unpack('<I',d[12:16])[0];s.j=j=json.loads(d[20:20+l]);o=28+l;s.N=j['nodes'];s.par={c:i for i,x in enumerate(s.N) for c in x.get('children',[])};s.names=[s.N[i]['name'] for i in j['skins'][0]['joints']]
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
    def bone(s,n,p): s.B[n]=np.array(p,float)
    def scale(s,k):
        for m in s.M.values(): m['POSITION']=(m['POSITION']*k).astype(np.float32)
        s.B={n:p*k for n,p in s.B.items()}
    def save(s,who):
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
        out=dict(asset=dict(version='2.0',generator='folk_kin'),scene=0,scenes=[dict(nodes=[name2.index(r) for r in roots]+([] if holder else [len(keep)+i for i in range(len(new))]))],nodes=nodes,meshes=mesh,skins=[sk],accessors=accs,bufferViews=views,buffers=[dict(byteLength=len(buf)+(-len(buf)%4))])
        if 'materials' in j: out['materials']=[{k:v for k,v in m.items() if k in('name','doubleSided','alphaMode')}|{'pbrMetallicRoughness':{k:v for k,v in m.get('pbrMetallicRoughness',{}).items() if not k.endswith('Texture')}} for m in j['materials']]
        while len(buf)%4: buf.append(0)
        h=json.dumps(out,separators=(',',':')).encode();h+=b' '*(-len(h)%4);g=struct.pack('<4sII',b'glTF',2,28+len(h)+len(buf))+struct.pack('<I4s',len(h),b'JSON')+h+struct.pack('<I4s',len(buf),b'BIN\0')+bytes(buf)
        with lzma.open(f'assets/people/{who}.glb.xz','wb',preset=6) as q: q.write(g)
        print(who,len(s.M),'pieces',os.path.getsize(f'assets/people/{who}.glb.xz')//1024,'KB')
def stout(b,k,belly=.0,out=0.): # wider from the hips to the shoulders, a belly in front. Sleeves are left alone and the arms hang a little further out (out)
    hy,cy=b.B['Hips'][1],b.B['UpperArmR'][1];A={S:[i for i,n in enumerate(b.names) if n in('UpperArm'+S,'LowerArm'+S,'Hand'+S,'Fingers'+S,'Grip'+S)] for S in 'RL'}
    for n,m in b.M.items():
        w=m['WEIGHTS_0'].astype(float);w/=np.maximum(w.sum(1,keepdims=True),1e-9);J=m['JOINTS_0'].astype(int);r,l=(w*np.isin(J,A['R'])).sum(1),(w*np.isin(J,A['L'])).sum(1);p=m['POSITION'].astype(float);q=p.copy()
        if n.startswith(('robe','wool','jumper','suit','apron','skirt','waist')):
            y=p[:,1];f=ss(.9,hy-.5,y)*(1-ss(cy-.35,cy+.10,y))*(1-ss(.05,.45,r+l));q[:,0]*=1+k*f;q[:,2]=p[:,2]*(1+k*.8*f)-belly*f*np.exp(-((y-hy-.42)/.50)**2)*ss(.12,-.25,p[:,2])
        q[:,0]+=out*(r-l);m['POSITION']=q.astype(np.float32)
    for S,e in (('R',1),('L',-1)):
        for i in A[S]: b.B[b.names[i]]=b.B[b.names[i]]+np.array([out*e,0,0])
def face(b,wide=1.,long=1.,nose=0.,chin=0.):
    e,h=b.B['EyeR'],b.B['Head']
    def f(p):
        q=p.copy();y=p[:,1];w=ss(h[1]-.12,h[1]+.06,y);q[:,0]*=1+(wide-1)*w;q[:,1]=np.where(y>h[1]-.1,h[1]-.1+(y-h[1]+.1)*(1+(long-1)*w),y)
        n=np.exp(-(p[:,0]/.055)**2-((y-e[1]+.115)/.075)**2)*ss(e[2]+.02,e[2]-.10,p[:,2]);q[:,2]-=nose*n;q[:,1]-=nose*.35*n;c=np.exp(-(p[:,0]/.09)**2-((y-e[1]+.37)/.06)**2)*ss(e[2]+.12,e[2],p[:,2]);q[:,2]-=chin*c;return q
    return f
def ambrose():
    b=Body('hob');e=b.B['EyeR'];y0=e[1]-.37
    stout(b,.36,.40,.09);b.shape(lambda p:p+np.stack([p[:,0]*.06,0*p[:,0],np.where(p[:,2]>0,.05,-.10)],1)*ss(2.,4.,p[:,1])[:,None],'cloak','lining','clasp')
    b.shape(face(b,1.10,1.0,.05),'head','eyes','brow')
    b.drop('beard');w=Body('walter');b.borrow(w,'beard','EyeR',[1.12,1.05,1.05],(0,0,-.01)) # a beard with a history
    def beard(p):
        y1=e[1]-.33;d=np.maximum(0,y1-p[:,1]);q=p.copy();q[:,1]-=d*2.9;v=ss(0,.9,d*3.9);q[:,0]=p[:,0]*(1+.55*np.sin(np.minimum(v,1)*np.pi)-.25*v)+.025*np.sin(d*30+p[:,0]*6)*v;q[:,2]=p[:,2]-.30*ss(.10,1.2,d*3.9);return q
    b.shape(beard,'beard');b.shape(lambda p:(p-[0,e[1]-.19,0])*[1.45,1.3,1.10]+[0,e[1]-.19,.02],'tash')
    b.shape(lambda p:p+np.stack([0*p[:,0],.012+0*p[:,0],-.02+0*p[:,0]],1),'brow')
    hy=b.M['hat_Felt']['POSITION'][:,1].min()
    def hat(p): h=np.maximum(0,p[:,1]-hy-.10);q=(p-[0,hy,0])*[1.10,1.25,1.10]+[0,hy,0];q[:,0]+=h*.30;q[:,2]+=h*.25;q[:,1]+=.045*np.sin(p[:,0]*4+1)*ss(.3,.6,np.hypot(p[:,0],p[:,2]));return q
    b.shape(hat,'hat','band');b.renormal('robe','beard','hat','cloak','lining')
    for s,c in (('robe','#6b4a30'),('cloak','#2f6b46'),('lining','#7a4a2a'),('hat','#5a4030'),('band','#a8502c'),('beard','#b88a52'),('tash','#c09258'),('hair','#a5794a'),('brow','#8f6a3c'),('boots','#3a2a1c')): b.paint(s,c,.9)
    b.scale(1.03);b.save('ambrose')
def hollow():
    b=Body('brimble');k=Body('crake');b.drop('tash');b.borrow(k,'cloak','Chest',[.93,b.B['Chest'][1]/k.B['Chest'][1],.95]);b.borrow(k,'lining','Chest',[.93,b.B['Chest'][1]/k.B['Chest'][1],.95]);b.borrow(k,'clasp','Chest',[.93,b.B['Chest'][1]/k.B['Chest'][1],.95])
    b.shape(face(b,.86,1.07,-.045,.02),'head','eyes','brow','hair');hy=b.M['hat_Felt']['POSITION'][:,1].min();b.shape(lambda p:(p-[0,hy,0])*[.94,1.12,.94]+[0,hy+.03,0],'hat','band')
    for s,c in (('suit','#4d545e'),('cloak','#363c45'),('lining','#59616d'),('hat','#343941'),('band','#9aa3ad'),('tie','#aab4c0'),('shirt','#d4d8dc'),('hair','#a2a8b0'),('brow','#8d9299'),('boots','#1d1f22'),('clasp','#c9d0d8')): b.paint(s,c,.8)
    b.scale(1.05);b.save('hollow')
def tansy():
    b=Body('dorcas');stout(b,.05,.20);b.shape(face(b,1.04,1.05,.11,.06),'head','eyes','brow');b.renormal('robe')
    for s,c in (('robe','#3d4a2c'),('shawl','#5c5136'),('fringe','#6d6140'),('hat','#2f3a26'),('hair','#8f9486'),('brow','#6f7468'),('ladyboots','#2a2018')): b.paint(s,c,.95)
    b.save('tansy')
def brack():
    b=Body('martha');n=Body('nib');b.drop('hat','band');b.borrow(n,'hat','Head',1.16,(0,.03,0));stout(b,.24,.10,.07);b.shape(face(b,1.10,.98),'head','eyes','brow');b.renormal('wool','jumper')
    y=b.B['LowerArmR'][1]+.15;top=b.B['Chest'][1]+.8;b.shape(lambda p:np.stack([p[:,0],np.where(p[:,1]<top,top-(top-p[:,1])*.62,p[:,1]),p[:,2]],1),'cloak','lining')
    for s,c in (('wool','#22314f'),('jumper','#27395c'),('cloak','#1a2742'),('lining','#7c1526'),('hat','#1a2742'),('boots','#17130f'),('clasp','#d9a648'),('hair','#7a3b1f'),('brow','#5e2d17')): b.paint(s,c,.95)
    b.scale(1.15);b.save('brack')
def pip():
    b=Body('nib');a=Body('posy' if 0 else 'fenella');off=b.B['Neck']-a.B['Neck'];HD=('head','eyes','brow','hair')
    FB=('Head','Jaw','EyeR','LidR','BrowR','MouthR','EyeL','LidL','BrowL','MouthL','HairB','Beard1','Beard2');k=.90
    b.drop(*HD);b.borrow(a,'eyes','Neck',k);b.borrow(a,'brow','Neck',k);b.borrow(a,'hair','Neck',k);b.borrow(a,'head','Neck',k)
    b.cut('hands',lambda p:p[:,1]<b.B['Neck'][1]-.3);a.cut('hands',lambda p:p[:,1]>a.B['Neck'][1]-.1);b.borrow(a,'hands','Neck',k) # that piece also holds the inside of the mouth and the lids
    for n in FB: b.bone(n,b.B['Neck']+(a.B[n]-a.B['Neck'])*k)
    h=b.B['Head'];b.shape(lambda p:p+[0,.02,.0],'hat')
    def braids(p): # what falls below the jaw is plaited: two, to the front, over the scarf
        q=p.copy();d=np.maximum(0,h[1]-.02-p[:,1]);s=np.sign(p[:,0])+(p[:,0]==0);k=ss(.0,.16,d);cx,cz=s*.25,h[2]-.10;tw=.62*(1-.22*np.abs(np.sin(d*17)));q[:,0]=p[:,0]*(1-k)+(cx+(p[:,0]-cx)*tw*.55)*k;q[:,2]=p[:,2]*(1-k)+(cz+(p[:,2]-cz)*tw*.42-.12*ss(.1,.4,d))*k;q[:,1]-=d*.55*k;return q
    b.shape(braids,'hair');b.renormal('hair')
    for s,c in (('boots','#3f2a1b'),('waist','#8a5a33'),('trousers','#4b4436'),('hat','#5d6b3c'),('scarf','#c46a34'),('hair','#c5612a'),('brow','#8f4520'),('shirt','#cdbb9a')): b.paint(s,c,.95)
    b.scale(.90);b.save('pip')
if __name__=='__main__':
    import sys
    for f in (sys.argv[1:] or ('ambrose','hollow','tansy','brack','pip')): globals()[f]()
