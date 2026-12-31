#!/usr/bin/env python3
"""python3 tools/folk_lane.py <scene.json> <out.jpg> [cols] [WxH] : the real people, in their weave and in a pose of tools/folk_pose, standing in a built map in the game's own light (tools/render.mjs). scene = [{map, cam:[x,y,z], at:[x,y,z], fov, people:[{who, anim, t, at:[x,y,z] or marker name, face:[x,z] or marker name, attrs}]}]. Preview, not Roblox. Owner: characters."""
import json,struct,sys,subprocess,os,numpy as np,cv2
A=sys.argv[1:];cols=int(A[2]) if len(A)>2 else 2;WH=A[3] if len(A)>3 else '960x600';LUNE=os.environ.get('LUNE','/home/claude/bin/lune')
T={5126:'f4',5121:'u1',5123:'u2',5125:'u4',5122:'i2',5120:'i1'};K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16};SHEET={'Tweed':'cloth_tweed','Felt':'cloth_felt','Linen':'cloth_linen','Straw':'cloth_linen','Knit':'cloth_knit','Leather':'room_s_hide','Hair':'cloth_hair','Skin':'cloth_grain'}
def cf(c): M=np.eye(4);M[:3,3]=c[:3];M[:3,:3]=np.array(c[3:12]).reshape(3,3);return M
def body(who):
    b=open(f'build/folk/{who}.glb','rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
    def acc(i): a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];k=K[a['type']];return np.frombuffer(B,'<'+T[a['componentType']],a['count']*k,v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
    s=j['skins'][0];return j,acc,[j['nodes'][i]['name'] for i in s['joints']],acc(s['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
def whole(who,pose,root):
    j,acc,names,ibm=body(who);M=np.stack([root@cf(pose[n])@ibm[i] if n in pose else root for i,n in enumerate(names)]);out=[]
    for m in j['meshes']:
        a=m['primitives'][0]['attributes'];p=acc(a['POSITION']).astype(float);q=acc(a['NORMAL']).astype(float);J=acc(a['JOINTS_0']).astype(int);w=acc(a['WEIGHTS_0']).astype(float);c=acc(a['COLOR_0'])[:,:3];c=c/(1 if c.dtype==np.float32 else np.iinfo(c.dtype).max);kd=m['name'].split('_')[-1]
        X=np.einsum('vk,vkij->vij',w/np.maximum(w.sum(1,keepdims=True),1e-6),M[J]);p=np.einsum('vij,vj->vi',X[:,:3,:3],p)+X[:,:3,3];q=np.einsum('vij,vj->vi',X[:,:3,:3],q);q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6);ix=acc(m['primitives'][0]['indices']).ravel().astype(int)
        o=dict(p=p[ix].ravel().round(4).tolist(),n=q[ix].ravel().round(3).tolist(),c=c[ix].ravel().round(3).tolist(),kind=kd,piece=m['name'])
        if 'TEXCOORD_0' in a and kd in SHEET: o['u']=acc(a['TEXCOORD_0'])[ix].ravel().astype(float).round(4).tolist();o['sheet']=SHEET[kd]
        out.append(o)
    return out
ims=[];W,H=map(int,WH.split('x'))
for k,sc in enumerate(json.load(open(A[0]))):
    m=json.load(open(f"build/maps/{sc['map']}.json"));mk={x['name']:x['cf'] for x in m['markers']};at=lambda v:np.array(mk[v][:3] if isinstance(v,str) else v,float)
    q=[dict(who=p['who'],anim=p.get('anim','idle'),times=[p.get('t',2.0)],seed=i+3,attrs=p.get('attrs',{}),look=p.get('look')) for i,p in enumerate(sc['people'])];q=[{a:b for a,b in x.items() if b is not None} for x in q];os.makedirs('/tmp/lane',exist_ok=True);json.dump(q,open('/tmp/lane/q.json','w'));subprocess.run([LUNE,'run','tools/folk_pose','/tmp/lane/q.json','/tmp/lane/p.json'],check=True);F=json.load(open('/tmp/lane/p.json'));m['beasts']=[]
    for p,f in zip(sc['people'],F):
        o=at(p['at'])+np.array(p.get('off',[0,0,0]));g=p.get('face');g=at(g) if isinstance(g,str) else np.array([g[0],0,g[1]],float);d=g-o;d[1]=0;d/=np.linalg.norm(d);R=np.eye(4);R[:3,2]=-d;R[:3,1]=[0,1,0];R[:3,0]=np.cross([0,1,0],-d);R[:3,3]=o;fr=f[0] if isinstance(f,list) else (f.get('frames') or [f])[0];m['beasts'].append(dict(raw=whole(p['who'],fr,R)))
    name=sc['map']+('9' if sc['map'].startswith(('Area_road','Street')) else '_f');json.dump(m,open(f'build/maps/{name}.json','w'))
    e,t=sc['cam'],sc['at'];r=subprocess.run(['node','tools/render.mjs','map',name,'--light',sc.get('light','game'),'--fov',str(sc.get('fov',60)),'--size',WH,'--shot','f|%f,%f,%f|%f,%f,%f'%(*e,*t)],capture_output=True,text=True);os.remove(f'build/maps/{name}.json')
    im=cv2.imread(f'build/shots/{name}_f.jpg')
    if im is None: print(r.stdout[-400:],r.stderr[-900:]);sys.exit(1)
    ims.append(im)
while len(ims)%cols: ims.append(ims[-1]*0)
cv2.imwrite(A[1],np.vstack([np.hstack(ims[i:i+cols]) for i in range(0,len(ims),cols)]),[1,88])
