"""python3 tools/hand_geo.py → build/geo/hand_skin_right|left.json out of assets/people/hand_*.glb.xz, so that tools/walk_film.mjs shows the hands the game wears without the MakeHuman files people/hands.py needs. Owner: hands."""
import json,lzma,os,struct
import numpy as np
T={5121:np.uint8,5123:np.uint16,5126:np.float32};N={'SCALAR':1,'VEC3':3,'VEC4':4,'MAT4':16}
os.makedirs('build/geo',exist_ok=True)
for side in('right','left'):
    d=lzma.open(f'assets/people/hand_{side}.glb.xz').read();n=struct.unpack('<I',d[12:16])[0];j=json.loads(d[20:20+n]);b=d[28+n:]
    def get(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t=T[a['componentType']];k=N[a['type']]
        x=np.frombuffer(b,t,a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
        return x/255. if a.get('normalized') else x
    nodes=j['nodes'];par={c:i for i,q in enumerate(nodes) for c in q.get('children',[])};joints=j['skins'][0]['joints'];at={}
    def world(i): return np.array(nodes[i].get('translation',[0,0,0]))+(world(par[i]) if i in par else 0)
    order=[]
    def walk(i):
        if i in joints: order.append(i)
        for c in nodes[i].get('children',[]): walk(c)
    for i in range(len(nodes)):
        if i not in par: walk(i)
    new={joints.index(q):k for k,q in enumerate(order)};o=dict(p=[],n=[],c=[],i=[],b=[],w=[]);base=0
    for m in j['meshes']:
        for p in m['primitives']:
            a=p['attributes'];P=get(a['POSITION'])
            o['p'].append(P);o['n'].append(get(a['NORMAL']));o['c'].append(get(a['COLOR_0'])[:,:3]);o['i'].append(get(p['indices']).astype(int)+base);o['b'].append(np.vectorize(lambda z:new.get(z,0))(get(a['JOINTS_0'])));o['w'].append(get(a['WEIGHTS_0']));base+=len(P)
    f={k:np.round(np.concatenate(v).astype(float),5).ravel().tolist() if k in'pncw' else np.concatenate(v).astype(int).ravel().tolist() for k,v in o.items()}
    f['bones']=[[nodes[q]['name'],nodes[par[q]]['name'] if q in par and par[q] in joints else None,*np.round(world(q),5).tolist()] for q in order]
    json.dump(f,open(f'build/geo/hand_skin_{side}.json','w'));print(side,base,'corners',len(f['i'])//3,'triangles','colour',np.concatenate(o['c']).mean(0).round(2))
