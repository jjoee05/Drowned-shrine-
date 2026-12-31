"""python3 tools/folk_girth.py : how far each person's body and clothes stand out in front, behind and to the side, measured on the bodies themselves -> src/shared/FolkGirth.luau (client/Anim keeps hands outside it) and build/folk/girth.json. Owner: characters."""
# 31 Dec: do not run this again for the shawl wearers (nan adela avery moll dorcas hester lil edie granny tansy): their folds and pins count as girth here, and every hand then 'goes through the coat'. Their numbers are from before the folds.
import json,struct,os,numpy as np
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'))
B=json.load(open('build/folk/bones.json'));out={}
CT={5121:np.uint8,5123:np.uint16,5125:np.uint32,5126:np.float32};NC=dict(SCALAR=1,VEC2=2,VEC3=3,VEC4=4,MAT4=16)
def load(n):
    b=open(f'build/folk/{n}.glb','rb').read();l=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+l]);d=b[28+l:]
    def acc(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];o=v.get('byteOffset',0)+a.get('byteOffset',0);c=NC[a['type']];t=CT[a['componentType']];s=v.get('byteStride',0);w=np.dtype(t).itemsize*c;return (np.frombuffer(d,t,a['count']*c,o) if s in(0,w) else np.stack([np.frombuffer(d,t,c,o+k*s) for k in range(a['count'])])).reshape(-1,c)
    J=[j['nodes'][i]['name'] for i in j['skins'][0]['joints']];P=[]
    for m in j['meshes']:
        if any(k in m['name'] for k in('hands','head','hair','beard','hat','brow','eyes','tash','band')): continue
        for p in m['primitives']:
            a=p['attributes'];v=acc(a['POSITION']);w=acc(a['WEIGHTS_0']).astype(float);w=w/np.maximum(w.sum(1,keepdims=True),1e-9);q=acc(a['JOINTS_0'])
            arm=np.array(['Arm' in x or 'Hand' in x or 'Finger' in x or 'Thigh' in x or 'Shin' in x for x in J])[q];P.append(v[(w*arm).sum(1)<.35])
    return np.concatenate(P)
L=['-- Made by tools/folk_girth.py: how far the body and the clothes of each person stand out (studs from the line between the shoulders), at seven heights from the shoulder down to 1.8 below it: f = front, b = behind, s = to the side. Owner: characters.','return {']
for n,bs in B.items():
    at={};
    for k,p,x,y,z in bs: at[k]=np.array([x,y,z])+(at[p] if p else 0)
    s=at['UpperArmR'];v=load(n);f,b,w=[],[],[]
    for i in range(7):
        y=s[1]-i*.3;m=v[(abs(v[:,1]-y)<.12)];c=m[abs(m[:,0])<.42]
        if len(c)<4: f.append(f[-1] if f else .4);b.append(b[-1] if b else .3);w.append(w[-1] if w else .5);continue
        f.append(-np.percentile(c[:,2]-s[2],1));b.append(np.percentile(c[:,2]-s[2],99));w.append(np.percentile(abs(q[:,0]),98) if len(q:=m[abs(m[:,2]-s[2])<.45]) else w[-1] if w else .5)
    out[n]=dict(f=[round(float(q),3) for q in f],b=[round(float(q),3) for q in b],s=[round(float(q),3) for q in w]);L.append('\t%s = { %s },'%(n,', '.join('%s = { %s }'%(k,', '.join('%.2f'%q for q in out[n][k])) for k in'fbs')))
open('src/shared/FolkGirth.luau','w').write('\n'.join(L+['} :: { [string]: { f: { number }, b: { number }, s: { number } } }','']));json.dump(out,open('build/folk/girth.json','w'))
