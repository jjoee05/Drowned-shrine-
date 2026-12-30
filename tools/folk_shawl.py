"""python3 tools/folk_shawl.py : a shawl lies on the arms, so it goes up with them. Changes only the bone weights of 'shawl' and 'fringe' in assets/people/*.glb.xz (no pictures in these files); a body already done is left alone. Owner: characters."""
import json,struct,lzma,glob,os,numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
for f in sorted(glob.glob('assets/people/*.glb.xz')):
    b=bytearray(lzma.open(f).read());l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);o=28+l;j.setdefault('asset',{})
    M=[m for m in j['meshes'] if m['name'].startswith(('shawl','fringe'))]
    if not M or j['asset'].get('generator','').endswith('+shawl'): continue
    def acc(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];return np.ndarray((a['count'],NC[a['type']]),CT[a['componentType']],b,o+v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v['byteStride'],np.dtype(CT[a['componentType']]).itemsize) if v.get('byteStride') else None)
    N=j['nodes'];J=[N[i]['name'] for i in j['skins'][0]['joints']];ix={n:i for i,n in enumerate(J)};par={c:i for i,x in enumerate(N) for c in x.get('children',[])}
    def at(n):
        i=next(k for k,x in enumerate(N) if x['name']==n);p=np.zeros(3)
        while i is not None: p=p+np.array(N[i].get('translation',[0,0,0]));i=par.get(i)
        return p
    for m in M:
        for p in m['primitives']:
            a=p['attributes'];P,Q,W=acc(a['POSITION']),acc(a['JOINTS_0']),acc(a['WEIGHTS_0']);w=W.astype(float);w/=w.sum(1,keepdims=True);F=np.zeros((len(P),len(J)))
            for k in range(4): np.add.at(F,(np.arange(len(P)),Q[:,k]),w[:,k])
            for S,s in (('R',1),('L',-1)):
                sh,el=at('UpperArm'+S),at('LowerArm'+S);x=P[:,0]*s;y=P[:,1]
                k=ss(.10,.62,x)*ss(sh[1]-.12,el[1]+.12,y)*(1-ss(.12,.42,P[:,2]-sh[2]))*.92 # below the shoulder, out to the side, in front
                low=ss(el[1]+.30,el[1]-.30,y);F*=(1-k)[:,None];F[:,ix['UpperArm'+S]]+=k*(1-low);F[:,ix['LowerArm'+S]]+=k*low
            t=np.argsort(-F,1)[:,:4];v=np.take_along_axis(F,t,1);v/=v.sum(1,keepdims=True)
            if W.dtype==np.float32: W[:]=v
            else:
                g=np.iinfo(W.dtype).max;z=np.round(v*g).astype(int);z[:,0]+=g-z.sum(1);W[:]=z
            Q[:]=t
    j['asset']['generator']=j['asset'].get('generator','')+'+shawl';h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4);body=bytes(b[20+l:]);out=struct.pack('<4sII',b'glTF',2,20+len(h)+len(body))+struct.pack('<I4s',len(h),b'JSON')+h+body
    with lzma.open(f,'wb',preset=9) as q: q.write(out)
    print(os.path.basename(f))
