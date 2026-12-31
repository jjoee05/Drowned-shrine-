"""python3 tools/folk_bones.py : unpacks assets/people/*.glb.xz into build/folk and writes build/folk/bones.json = {person: [[bone, parent, x, y, z], ...]} for tools/folk_pose. Owner: characters."""
import json,struct,lzma,glob,os,re
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));os.makedirs('build/folk',exist_ok=True)
ids=re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M);out={}
import sys;sys.path.insert(0,'tools');from folk_smile import smile
for n in ids:
    p,g=f'assets/people/{n}.glb.xz',f'build/folk/{n}.glb'
    if not os.path.exists(p): print('no body',n);continue
    if not os.path.exists(g) or os.path.getmtime(g)<os.path.getmtime(p): d=bytearray(lzma.open(p).read());r=smile(d);open(g,'wb').write(r[0] if r else d) # with the new mouths, as deploy makes them
    b=open(g,'rb').read();j=json.loads(b[20:20+struct.unpack('<I',b[12:16])[0]]);N=j['nodes'];J=set(j['skins'][0]['joints']);par={c:i for i,x in enumerate(N) for c in x.get('children',[])};l=[]
    def go(i,pn):
        l.append([N[i]['name'],pn,*[round(v,5) for v in N[i].get('translation',[0,0,0])]])
        for c in N[i].get('children',[]):
            if c in J: go(c,N[i]['name'])
    go(next(i for i in J if par.get(i) not in J),None);out[n]=l
json.dump(out,open('build/folk/bones.json','w'));print(len(out),'bodies')
