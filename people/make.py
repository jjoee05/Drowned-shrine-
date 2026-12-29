"""python3 people/make.py <name> : a whole person as one skinned GLB. No Blender. Owner: people."""
import sys,os,json,struct,numpy as np,cv2
sys.path.insert(0,os.path.dirname(__file__))
from body import body
from fit import fit,WARD
SK='/tmp/mh/vrm-avatar-maker/web/assets/textures/'
TEX=os.path.join(os.path.dirname(__file__),'..','assets','textures')
def tris(f,ft): 
    a=[];t=[]
    for q,r in zip(f,ft):
        for i in range(1,len(q)-1): a.append((q[0],q[i],q[i+1]));t.append((r[0],r[i],r[i+1]))
    return np.array(a),np.array(t)
def part(name,v,f,ft,uv,W,names,mat,flip=False):
    F,U=tris(f,ft)
    if flip: F=F[:,::-1];U=U[:,::-1]
    n=np.zeros_like(v);fn=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]])
    for i in range(3): np.add.at(n,F[:,i],fn)
    n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
    key={};idx=[];pv=[];pu=[]
    for a,b in zip(F.reshape(-1),U.reshape(-1)):
        k=(a,b)
        if k not in key: key[k]=len(pv);pv.append(a);pu.append(b)
        idx.append(key[k])
    pv=np.array(pv);u=uv[np.array(pu)].copy();u[:,1]=1-u[:,1]
    return dict(name=name,v=v[pv],n=n[pv],uv=u,i=np.array(idx),W=W[pv],names=names,mat=mat,src=pv)
CC0='/tmp/cc0'
def photo(name,kind,fl=1): # a Poly Haven picture out of the blobless clones (see tools/cc0_textures.py)
    import subprocess,glob
    for d in glob.glob(CC0+'/polyhaven-textures-*'):
        l=[x for x in subprocess.run(['git','-C',d,'ls-tree','-r','--name-only','HEAD',name+'/1k'],capture_output=True,text=True).stdout.split() if f'_{kind}_' in x and x.endswith('.jpg')]
        if l: return cv2.imdecode(np.frombuffer(subprocess.run(['git','-C',d,'show','HEAD:'+l[0]],capture_output=True).stdout,np.uint8),fl)
    raise SystemExit('no photo '+name+' '+kind)
def tile(im,n,rep): 
    s=max(8,int(round(n/rep)));t=cv2.resize(im,(s,s),interpolation=cv2.INTER_AREA);k=int(np.ceil(n/s));return np.tile(t,(k,k,1) if t.ndim==3 else (k,k))[:n,:n]
def tint(im,rgb,con=1): # a photo's weave in another colour (rgb 0..1, as seen)
    g=cv2.cvtColor(im,cv2.COLOR_BGR2GRAY).astype(np.float32)/255;g=(g/g.mean())**con;return np.clip(g[...,None]*np.float32(rgb)[::-1]*255,0,255)
def bump(gray,k): # height picture -> normal map, OpenGL
    g=gray.astype(np.float32)/255;x=cv2.Sobel(g,cv2.CV_32F,1,0,ksize=3)*-k;y=cv2.Sobel(g,cv2.CV_32F,0,1,ksize=3)*k;z=np.ones_like(g);l=np.sqrt(x*x+y*y+1);return np.dstack([z/l,y/l,x/l])*127.5+127.5
def glb(path,parts,mats,joints,parents):
    buf=bytearray();views=[];acc=[];img=[];tex=[];mt=[];mesh=[];nodes=[]
    def view(b,t=None):
        while len(buf)%4: buf.append(0)
        v={'buffer':0,'byteOffset':len(buf),'byteLength':len(b)}
        if t: v['target']=t
        buf.extend(b);views.append(v);return len(views)-1
    def arr(a,kind,ct,t=None):
        a=np.asarray(a,{5126:np.float32,5123:np.uint16,5125:np.uint32,5121:np.uint8}[ct]);d={'bufferView':view(a.tobytes(),t),'componentType':ct,'count':len(a),'type':kind}
        if kind=='VEC3': d['min'],d['max']=a.min(0).tolist(),a.max(0).tolist()
        acc.append(d);return len(acc)-1
    def pic(im,alpha=False):
        e='.png' if alpha else '.jpg';b=cv2.imencode(e,np.clip(im,0,255).astype(np.uint8),[] if alpha else [1,93])[1].tobytes();img.append({'bufferView':view(b),'mimeType':'image/png' if alpha else 'image/jpeg'});tex.append({'source':len(img)-1});return {'index':len(tex)-1}
    bone=list(joints);order={k:i for i,k in enumerate(bone)}
    for i,k in enumerate(bone):
        p=parents[k];o=joints[k]-(joints[p] if p else 0);nodes.append({'name':k,'translation':[float(x) for x in o],'children':[]})
    for k in bone:
        if parents[k]: nodes[order[parents[k]]]['children'].append(order[k])
    for d in nodes:
        if not d['children']: del d['children']
    inv=np.tile(np.eye(4,dtype=np.float32),(len(bone),1,1))
    for i,k in enumerate(bone): inv[i][3,:3]=-joints[k]
    ibm=arr(inv.reshape(-1,16),'MAT4',5126);mi={}
    for n,m in mats.items():
        a=m['color'].shape[2]==4;r=m['rough'];rm=np.dstack([np.full_like(r,m.get('metal',0)),r,np.full_like(r,255)])
        q={'name':n,'pbrMetallicRoughness':{'baseColorTexture':pic(m['color'],a),'metallicRoughnessTexture':pic(rm),'metallicFactor':1,'roughnessFactor':1},'normalTexture':pic(m['normal'])}
        if a: q['alphaMode']='MASK' if m.get('mask') else 'BLEND';q['doubleSided']=True
        if q.get('alphaMode')=='MASK': q['alphaCutoff']=.4
        mi[n]=len(mt);mt.append(q)
    top=[order[k] for k in bone if not parents[k]];skin=[{'joints':list(range(len(bone))),'inverseBindMatrices':ibm,'skeleton':top[0]}]
    for p in parts:
        J=np.argsort(-p['W'],1)[:,:4];w=np.take_along_axis(p['W'],J,1);w=w/np.maximum(w.sum(1,keepdims=True),1e-6);m=np.array([order[k] for k in p['names']]);JJ=m[J];JJ[w<=0]=0
        big=len(p['v'])>65000
        at={'POSITION':arr(p['v'],'VEC3',5126,34962),'NORMAL':arr(p['n'],'VEC3',5126,34962),'TEXCOORD_0':arr(p['uv'],'VEC2',5126,34962),'JOINTS_0':arr(JJ,'VEC4',5121,34962),'WEIGHTS_0':arr(w,'VEC4',5126,34962)}
        mesh.append({'name':p['name'],'primitives':[{'attributes':at,'indices':arr(p['i'],'SCALAR',5125 if big else 5123,34963),'material':mi[p['mat']]}]});nodes.append({'name':p['name'],'mesh':len(mesh)-1,'skin':0});top.append(len(nodes)-1)
    j=json.dumps({'asset':{'version':'2.0'},'scene':0,'scenes':[{'nodes':top}],'nodes':nodes,'meshes':mesh,'materials':mt,'textures':tex,'images':img,'accessors':acc,'bufferViews':views,'skins':skin,'buffers':[{'byteLength':len(buf)}]}).encode()
    while len(j)%4: j+=b' '
    while len(buf)%4: buf.append(0)
    open(path,'wb').write(struct.pack('<III',0x46546C67,2,20+len(j)+8+len(buf))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(buf),0x004E4942)+bytes(buf));print(path,round(os.path.getsize(path)/1e6,1),'MB',sum(len(p['i'])//3 for p in parts),'tris',{p['name']:len(p['i'])//3 for p in parts})
PAR={'Root':None,'Hips':'Root','Chest':'Hips','Neck':'Chest','Head':'Neck','Jaw':'Head'}
for S in 'RL': PAR.update({'UpperArm'+S:'Chest','LowerArm'+S:'UpperArm'+S,'Hand'+S:'LowerArm'+S,'Fingers'+S:'Hand'+S,'Thigh'+S:'Hips','Shin'+S:'Thigh'+S,'Foot'+S:'Shin'+S,'Eye'+S:'Head','Lid'+S:'Head','Brow'+S:'Head','Mouth'+S:'Head'})
for q in('FL','FR','BL','BR'): PAR['Cloak'+q]='Chest'
for q in('SkirtFL','SkirtFR','SkirtB'): PAR[q]='Hips'
PAR.update({'ToeR':'FootR','ToeL':'FootL','Hat':'Head','HatTip':'Hat','HairB':'Head','Beard1':'Jaw','Beard2':'Beard1','GripR':'HandR','GripL':'HandL'})
def skeleton(J):
    j={'Root':np.zeros(3)};
    for k in PAR:
        if k=='Root': continue
        if k in J: j[k]=J[k]
        elif k[:3]=='Toe': f=J['Foot'+k[-1]];j[k]=np.array([f[0],.07,f[2]-.165*(J['ThighR'][1]-f[1])])
        elif k[:3]=='Lid': j[k]=J['Eye'+k[-1]]
        elif k[:4]=='Brow': j[k]=J['Eye'+k[-1]]+np.array([0,.13,-.08])
        elif k[:5]=='Mouth': j[k]=np.array([0,J['Jaw'][1],J['EyeR'][2]])
        elif k[:5]=='Cloak': j[k]=np.array([(.42 if k[-1]=='R' else -.42),J['UpperArmR'][1]-.30,(-.18 if k[5]=='F' else .28)])
        elif k=='SkirtB': j[k]=J['Hips']+np.array([0,.15,.3])
        elif k[:6]=='SkirtF': j[k]=J['Hips']+np.array([.22 if k[-1]=='R' else -.22,.15,-.25])
        elif k=='Hat': j[k]=J['EyeR']*np.array([0,1,0])+np.array([0,.3,.02])
        elif k=='HatTip': j[k]=J['EyeR']*np.array([0,1,0])+np.array([0,1.1,.08])
        elif k=='HairB': j[k]=np.array([0,J['EyeR'][1],.2])
        elif k=='Beard1': j[k]=np.array([0,J['Jaw'][1]-.22,J['EyeR'][2]])
        elif k=='Beard2': j[k]=np.array([0,J['Jaw'][1]-.42,J['EyeR'][2]])
        elif k[:4]=='Grip': j[k]=J['Hand'+k[-1]]+np.array([-.05 if k[-1]=='R' else .05,-.28,-.10])
    return {k:np.asarray(j[k],float) for k in PAR}
