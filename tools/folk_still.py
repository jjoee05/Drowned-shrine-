#!/usr/bin/env python3
"""python3 tools/folk_still.py : people who only wait, as still bodies for a map (behind the bench at the cart: client/CraftStage shows who is there). A pose of the game's own (tools/folk_pose) baked into a body of 3,000 triangles -> art/scans/still_people.bin + .json, read by art/models/still_people.mjs. Owner: characters."""
import sys,os,json,lzma,tempfile,subprocess,struct,numpy as np
sys.path.insert(0,'people');sys.path.insert(0,'tools')
from far import far
WHO=[('still_ambrose','ambrose','keen',2.5),('still_baker','bess','keen',2.0),('still_lamplighter','wat','idle',3.0),('still_tinker','joan','warm',1.6)]
T={5126:'f4',5121:'u1',5123:'u2',5125:'u4'};K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
json.dump([dict(who=w,anim=a,times=[t],seed=i*3+2,look=[.2,4.6,-7]) for i,(_,w,a,t) in enumerate(WHO)],open('/tmp/st.json','w'));subprocess.run([os.environ.get('LUNE','/home/claude/bin/lune'),'run','tools/folk_pose','/tmp/st.json','/tmp/st_o.json'],check=True);F=json.load(open('/tmp/st_o.json'))
def cf(c): M=np.eye(4);M[:3,3]=c[:3];M[:3,:3]=np.array(c[3:12]).reshape(3,3);return M
out=b'';ix={}
for (name,who,_,_),fr in zip(WHO,F):
    d=tempfile.mkdtemp();open(d+'/a.glb','wb').write(lzma.open(f'assets/people/{who}.glb.xz').read());far(d+'/a.glb',d+'/b.glb',6000);b=open(d+'/b.glb','rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
    def acc(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];k=K[a['type']];return np.frombuffer(B,'<'+T[a['componentType']],a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    s=j['skins'][0];names=[j['nodes'][i]['name'] for i in s['joints']];ibm=acc(s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1);pose=fr[0];M=np.stack([cf(pose[q])@ibm[i] if q in pose else np.eye(4) for i,q in enumerate(names)]);parts={}
    for m in j['meshes']:
        a=m['primitives'][0]['attributes'];p=acc(a['POSITION']).astype(float);q=acc(a['NORMAL']).astype(float);w=acc(a['WEIGHTS_0']).astype(float);w/=np.maximum(w.sum(1,keepdims=True),1e-9);X=np.einsum('vk,vkij->vij',w,M[acc(a['JOINTS_0']).astype(int)]);p=np.einsum('vij,vj->vi',X[:,:3,:3],p)+X[:,:3,3];q=np.einsum('vij,vj->vi',X[:,:3,:3],q);q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-9)
        c=acc(a['COLOR_0'])[:,:3];c=c/(1. if c.dtype.kind=='f' else np.iinfo(c.dtype).max);I=acc(m['primitives'][0]['indices']).ravel().astype(int);k=m['name'].split('_')[-1];g='skin' if k in('Skin','Eyes','Hair') else 'cloth';parts.setdefault(g,[]).append(np.concatenate([p[I],q[I],np.clip(c[I],0,1)],1))
    ix[name]={}
    for g,l in parts.items():
        l=np.concatenate(l);ix[name][g]=[len(out),len(l)];out+=(l[:,:3]*4000).round().astype('<i2').tobytes()+(l[:,3:6]*127).round().astype('i1').tobytes()+(l[:,6:]*255).round().astype('u1').tobytes()
    ix[name]['h']=round(float(max(x[:,1].max() for l in parts.values() for x in l)),3);print(name,sum(v[1] for v in ix[name].values() if isinstance(v,list))//3,'triangles')
open('art/scans/still_people.bin','wb').write(out);json.dump(ix,open('art/scans/still_people.json','w'));print(len(out)//1024,'KB')
