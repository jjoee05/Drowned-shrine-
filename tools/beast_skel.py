#!/usr/bin/env python3
"""tools/beast_skel.py: unpacks the creatures of assets/people into build/beast/ with their skeletons, for tools/day_film. Owner: day."""
import json,struct,glob,os,lzma,numpy as np
os.makedirs('build/beast',exist_ok=True)
for n in 'phoenix unicorn serpent owl troll dragon dragon_pale dragon_tempest walking_tree bark_wight cat crow rat'.split():
    b=lzma.open(f'assets/people/{n}.glb.xz').read();open(f'build/beast/{n}.glb','wb').write(b)
    l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);B=b[28+l:];sk=j['skins'][0];a=j['accessors'][sk['inverseBindMatrices']];v=j['bufferViews'][a['bufferView']]
    m=np.frombuffer(B,'f4',a['count']*16,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,4,4).transpose(0,2,1);N=j['nodes'];par={c:i for i,q in enumerate(N) for c in q.get('children',[])};js=sk['joints'];d={}
    for i,q in enumerate(js):w=np.linalg.inv(m[i]);p=par.get(q);d[N[q]['name']]=[N[p]['name'] if p in js else '',*[float(x) for x in w[:3,3].round(4)]]
    json.dump(d,open(f'build/beast/{n}_skel.json','w'))
