"""python3 tools/demo/frames.py out.json "id|anim|t0,t1,...|{attrs}" ... : poses of real people (their own bones) from the game's own movement code, for tools/demo/plain.mjs (POSES=out.json, id@0 id@1 ...). Owner: people chat."""
import sys,json,struct,subprocess,os,numpy as np
def skel(i):
    b=open(f'assets/people/{i}.glb','rb').read();n=struct.unpack('<I',b[12:16])[0];N=json.loads(b[20:20+n])['nodes'];par={c:k for k,x in enumerate(N) for c in x.get('children',[])};S={}
    for k,x in enumerate(N):
        if 'mesh' in x: continue
        p=np.zeros(3);q=k
        while q is not None: p=p+np.array(N[q].get('translation',[0,0,0]));q=par.get(q)
        S[x['name']]=[N[par[k]]['name'] if k in par else '',*map(float,p)]
    return S
def frames(i,anim,ts,at='{}'):
    json.dump(skel(i),open(f'/tmp/sk_{i}.json','w'));r=subprocess.run(['../bin/lune','run','tools/pose','customer',anim,ts,at],capture_output=True,text=True,env={**os.environ,'SKEL':f'/tmp/sk_{i}.json'})
    if not r.stdout.strip().startswith('['): print(r.stdout[-600:],r.stderr[-900:]);sys.exit(1)
    return json.loads(r.stdout.strip().splitlines()[-1])
if __name__=='__main__':
    O={}
    for a in sys.argv[2:]: i,an,ts,*at=a.split('|');O.setdefault(i,[]).extend(frames(i,an,ts,at[0] if at else '{}'))
    json.dump(O,open(sys.argv[1],'w'))
