#!/usr/bin/env python3
"""python3 tools/folk_far.py [who ...] : the light body (9,000 triangles, people/far.py) of every customer, beside his full one: assets/people/<who>_far.glb.xz. client/SkinRig changes him into it beyond 23 studs. Run again after every new packing of a body. Owner: characters."""
import sys,os,re,lzma,tempfile,json,struct;sys.path.insert(0,'people')
from multiprocessing import Pool
def one(w):
    from far import far
    d=tempfile.mkdtemp();open(d+'/a.glb','wb').write(lzma.open(f'assets/people/{w}.glb.xz').read());far(d+'/a.glb',d+'/b.glb',9000);g=open(d+'/b.glb','rb').read()
    with lzma.open(f'assets/people/{w}_far.glb.xz','wb',preset=9) as q: q.write(g)
    n=struct.unpack('<I',g[12:16])[0];j=json.loads(g[20:20+n]);t=sum(j['accessors'][p['indices']]['count']//3 for m in j['meshes'] for p in m['primitives']);return f"{w} {t} triangles {os.path.getsize(f'assets/people/{w}_far.glb.xz')//1024} KB"
if __name__=='__main__':
    W=sys.argv[1:] or [w for w in re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M) if not w.startswith('mate')] # the players' own come from tools/player_bodies
    one(W[0])
    with Pool(2) as p:
        for r in p.imap(one,W): print(r,flush=True)
