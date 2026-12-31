#!/usr/bin/env python3
"""tools/day_film.py <dir> <map> <n> <WxH> <out.jpg> [cols]: the frames of tools/day_film.luau with the real person and the creature that comes (build/folk/<who>.glb, tools/folk_bones.py) standing in a built map, through the film's own camera. Preview, not Roblox. Owner: day."""
import json,struct,sys,subprocess,os,numpy as np,cv2
D,MAP,N,WH,OUT=sys.argv[1:6];N=int(N);W,H=map(int,WH.split('x'));cols=int(sys.argv[6]) if len(sys.argv)>6 else 3;TAG=os.path.basename(D.rstrip('/')).replace('.','_')  # several films at once: each its own copy of the map and of the bodies
base=json.load(open(f'build/maps/{MAP}.json'));keep=open(f'build/maps/{MAP}.json').read();SRC=MAP;MAP=MAP if MAP.startswith('Street') else (MAP if MAP[-1].isdigit() else MAP+'_')[:-1]+os.environ.get('SLOT','9');PERSON='day_'+TAG  # tools/render.mjs lights a map by its name: Area_road4 .. 9 are roads too (SLOT = a digit of its own for each film running)
T={5126:('f4',4),5121:('u1',1),5123:('u2',2),5125:('u4',4)};K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def cf(c):M=np.eye(4);M[:3,3]=c[:3];M[:3,:3]=np.array(c[3:12]).reshape(3,3);return M
root=cf(next(m['cf'] for m in base['markers'] if m['name']=='Customer'))
def even(m,name):  # Shared/DayFace: the lamps that meet on the customer's face, brought down together (FACE=0: as it was)
    road='road' in name
    if os.environ.get('FACE') in('0','folk') or not road:return
    f=root[:3,3]+[0,4.7,0];k,j=(.95,1.2) if road else (.62,.86);L=[l for l in m['lights'] if l['kind']=='PointLight' and not l.get('dm') and l['n'] not in('StreetLight','ShopLight') and np.linalg.norm(np.array(l['p'])-f)<24]
    a=[l['b']*k*max(0,1-(np.linalg.norm(np.array(l['p'])-f)/(l['r']*j))**2) for l in L];s=(5.4 if road else 3)/max(sum(a),1e-6)
    if s>=1:return
    for l,q in zip(L,a):
        b,r=l['b']*k,l['r']*j
        if q>.02:d=np.linalg.norm(np.array(l['p'])-f);r=min(r,d/(1-s*q/b)**.5);l['k']='ffb676'
        else:l['k']='ffb06a'
        l.update(b=float(b),r=float(r),pl=1,sh=l['sh'] or road)
def body(who):
    b=open(f'build/beast/{who}.glb' if os.path.exists(f'build/beast/{who}.glb') else f'build/folk/{who}.glb','rb').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t,s=T[a['componentType']];o=v.get('byteOffset',0)+a.get('byteOffset',0);c=K[a['type']]
        return np.frombuffer(B,t,a['count']*c,o).reshape(-1,c)
    sk=j['skins'][0];return j,acc,[j['nodes'][i]['name'] for i in sk['joints']],acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
DARK=dict((k,float(v)) for k,v in __import__('re').findall(r'(\w+) = ([\d.]+)',open('src/shared/FaceLight.luau').read().split('Face.DARK = {')[1].split('}')[0]))
def tint(pose,who): # Shared/FaceLight, the same numbers: skin and linen near a strong lamp give way
    if os.environ.get('FACE') in('0','day') or 'Head' not in pose:return None  # FACE=day: only Shared/DayFace
    h=root@cf(pose['Head']);at=(h@[0,.1,-.4,1])[:3];way=-h[:3,2];E=np.zeros(3)
    for l in LIT:  # the lamps as Shared/DayFace leaves them
        k_,j_=(1,1) if l.get('pl') else (.95,1.2) if 'road' in SRC else (.62,.86);l=dict(l,b=l['b']*k_,r=l['r']*j_);to=np.array(l['p'])-at;d=np.linalg.norm(to)
        if l.get('kind','PointLight')=='PointLight' and d<l['r']:E+=l['b']*(1-(d/l['r'])**2)*(.35+.65*max(0,to@way/max(d,.1)))*(np.array([int(l['k'][i:i+2],16) for i in(0,2,4)])/255)**2.2
    FL=dict((k,float(v)) for k,v in __import__('re').findall(r'(ROOM|SKIN|LINEN|EVEN) = ([\d.]+)',open('src/shared/FaceLight.luau').read().split('local Face = {')[1].split('}')[0]))
    def f(how,even):q=np.where(E>FL['ROOM'],((FL['ROOM']/np.maximum(E,1e-6))**how)**(1/2.2),1);return q+(q[0]-q)*even
    return{'Skin':f(FL['SKIN']*(min(1,max(0,(DARK[who]-.30)/.16)) if who in DARK else 1),FL['EVEN']),'Linen':f(FL['LINEN'],1)}
def whole(who,pose,lights=None):  # the person as the game has him: smooth, every corner its own painted colour (the weave and the skin sheets are not drawn)
    face=tint(pose,who);j,acc,names,ibm=body(who);M=np.stack([root@cf(pose[n])@ibm[i] if n in pose else np.eye(4) for i,n in enumerate(names)]);out=[]
    for m in j['meshes']:
        a=m['primitives'][0]['attributes'];p=acc(a['POSITION']);q=acc(a['NORMAL']);J=acc(a['JOINTS_0']).astype(int);w=acc(a['WEIGHTS_0']);c=acc(a['COLOR_0'])[:,:3]/255. if 'COLOR_0' in a else np.ones((len(p),3))*.7
        if face:c=c*(face['Skin'] if m['name'].endswith('_Skin') else face['Linen'] if m['name'].endswith('_Linen') or m['name'].startswith('tie') else 1)
        c=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)  # Roblox shows these colours as they are stored, as screen colours; the viewer wants light
        A=np.einsum('vk,vkij->vij',w/np.maximum(w.sum(1,keepdims=True),1e-6),M[J]);p=np.einsum('vij,vj->vi',A[:,:3,:3],p)+A[:,:3,3];q=np.einsum('vij,vj->vi',A[:,:3,:3],q);q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6)
        ix=acc(m['primitives'][0]['indices']).ravel().astype(int);out.append(dict(p=p[ix].ravel().round(4).tolist(),n=q[ix].ravel().round(3).tolist(),c=c[ix].ravel().round(3).tolist(),kind=m['name'].split('_')[-1],piece=m['name']))
    return out
def pieces(who,pose,tag,skip=None,many=14,glow=None,coat=None):
    face=tint(pose,who)
    j,acc,names,ibm=body(who);M=np.stack([cf(pose[n])@ibm[i] if n in pose else np.eye(4) for i,n in enumerate(names)]);out=[]
    for m in j['meshes']:
        if skip and any(x in m['name'] for x in skip):continue
        a=m['primitives'][0]['attributes'];p=acc(a['POSITION']);q=acc(a['NORMAL']);J=acc(a['JOINTS_0']).astype(int);w=acc(a['WEIGHTS_0']);c=acc(a['COLOR_0'])[:,:3]/255. if 'COLOR_0' in a else np.ones((len(p),3))*.7
        A=np.einsum('vk,vkij->vij',w/np.maximum(w.sum(1,keepdims=True),1e-6),M[J]);p=np.einsum('vij,vj->vi',A[:,:3,:3],p)+A[:,:3,3];q=np.einsum('vij,vj->vi',A[:,:3,:3],q);q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6)
        if face:c=c*face.get('Linen' if m['name'].startswith('tie') else m['name'].split('_')[-1],1)
        if coat:
            kd=m['name'].split('_')[-1];c=c*np.array(coat['mane'] if m['name'].startswith('hair') else coat.get(kd,[1,1,1]))
        ix=acc(m['primitives'][0]['indices']).reshape(-1,3).astype(int);fc=c[ix].mean(1).astype(np.float32);k=min(many,len(np.unique((fc*24).astype(int),axis=0)))
        if k>1:_,lab,cen=cv2.kmeans(fc,k,None,(3,12,.01),1,cv2.KMEANS_PP_CENTERS);lab=lab[:,0]
        else:lab=np.zeros(len(fc),int);cen=fc[:1]
        for g in range(len(cen)):
            f=ix[lab==g].ravel()
            if not len(f):continue
            if glow and any(x in m['name'] for x in glow['burn']):f=np.concatenate([f,f.reshape(-1,3)[:,::-1].ravel()])  # seen from both sides, as in the game
            P=p[f];mid=(P.max(0)+P.min(0))/2;z=np.maximum(P.max(0)-P.min(0),.02);L=cen[g]@[.3,.59,.11];gray=np.clip((c[f]@[.3,.59,.11])/max(L,.02),.4,1.6)
            srgb=cen[g] if not (glow and m['name'].endswith('Glow')) else np.array(glow['color']);
            if glow and any(x in m['name'] for x in glow['burn']):srgb=np.clip(srgb*np.array(glow['tint']),0,1)
            out.append((dict(id=f'{tag}_{len(out)}',pos=mid.tolist(),size=z.tolist(),color='#%02x%02x%02x'%tuple(int(np.clip(v,0,1)*255) for v in srgb),mat='Neon' if glow and (m['name'].endswith('Glow') or any(x in m['name'] for x in glow['burn'])) else 'Fabric' if 'Skin' not in m['name'] else 'SmoothPlastic',p=(P-mid).ravel().round(4).tolist(),n=q[f].ravel().round(3).tolist(),c=gray.clip(0,1).round(2).tolist()),mid,z))
    return out
def fire(im,F,C):  # the engine's small soft flames, drawn as light: where the emitters of client/DayWonder would have put them
    if not F.get('beast') or not F['beast'].get('fire'):return im
    I=np.linalg.inv(C);rng=np.random.default_rng(int(F['t']*1000)%9999 if 't' in F else 3);f=H/2/np.tan(np.radians(F['fov'])/2);add=np.zeros_like(im,np.float32)
    for e in F['beast']['fire']:
        n=int(e['rate']*e['life']*1.6);age=rng.random(n);R=(rng.random((n,3))-.5)
        v=np.array(e['v']);P=np.array(e['p'])+v*(age*e['life'])[:,None]+R*(e['size']*(.5+(2.2*age if e['blown'] else .5*age))[:,None])
        if e['blown']:P[:,1]+=1.6*age**2
        for p,a in zip(P,age):
            q=I@root@np.array([*p,1])
            if q[2]>-.4:continue
            x=W/2+f*q[0]/-q[2];y=H/2-f*q[1]/-q[2];s=f/-q[2]*e['size']*((.5+1.3*a) if e['blown'] else (1-.75*a))*.42
            if s<.6 or not(-s*3<x<W+s*3 and -s*3<y<H+s*3):continue
            r=int(s*3)+1;x0,y0=int(x)-r,int(y)-r;yy,xx=np.mgrid[y0:y0+2*r,x0:x0+2*r];d=((xx-x)/s)**2+((yy-y)/(s*(1.35 if e['blown'] else 2.1)))**2+.5*np.sin(xx/s*2+yy/s*3+a*20)*.6
            g=np.exp(-np.maximum(d,0))*(1-a)**.8*(.5 if e['blown'] else .55);col=np.array([.10+.35*(1-a)**3,.34+.42*(1-a)**1.5,1.0])
            X0,Y0=max(x0,0),max(y0,0);X1,Y1=min(x0+2*r,W),min(y0+2*r,H)
            if X1>X0 and Y1>Y0:add[Y0:Y1,X0:X1]+=g[Y0-y0:Y1-y0,X0-x0:X1-x0,None]*col
    return (255*(1-(1-im/255.)*np.exp(-add*F['beast']['see']))).astype(np.uint8)
def smoke(im,F,C):
    if not F.get('smoke'):return im
    S=F['smoke'];I=np.linalg.inv(C);f=H/2/np.tan(np.radians(F['fov'])/2);col=np.array([int(S['color'][i:i+2],16) for i in (5,3,1)],float);out=im.astype(np.float32);rng=np.random.default_rng(4)
    noise=cv2.GaussianBlur(cv2.resize(rng.random((24,24)).astype(np.float32),(W,H),interpolation=cv2.INTER_CUBIC),(0,0),3)
    lit=cv2.GaussianBlur(im,(0,0),W/14).astype(np.float32)  # takes the light of what is round it
    for x,y,z,s,k,a in S['p']:
        q=I@root@np.array([x,y,z,1])
        if q[2]>-.4:continue
        X=W/2+f*q[0]/-q[2];Y=H/2-f*q[1]/-q[2];r=f/-q[2]*s/2;yy,xx=np.mgrid[0:H,0:W];d=((xx-X)**2+(yy-Y)**2)/(r*r)
        al=np.exp(-d*1.7)*S['thick']*k*(.35+1.1*np.roll(noise,int(a*W),1));out=out*(1-al[...,None])+(col*.35+lit*.75)*al[...,None]
    return np.clip(out,0,255).astype(np.uint8)
ims=[]
for i in range(1,N+1):
    F=json.load(open(f'{D}/f{i}.json'));m=json.loads(keep);geo=[];even(m,SRC);LIT=m['lights']
    for i_,g_ in F.get('off',[]):
        p_=m['parts'][i_];p_['z'][1]*=max(.02,g_)
        if g_<=0:p_['z']=[.001,.001,.001]
    for i_ in F.get('gone',[]):m['parts'][i_]['z']=[.001]*3;m['parts'][i_]['c'][1]-=60
    for i_ in F.get('lit',[]):m['parts'][i_].update(m='Neon',k='ff9e4a',t=.58)
    for i_,g_ in F.get('dim2',[]):m['lights'][i_]['b']*=g_
    def add(p,local):
        M=root@local;p['c']=[*M[:3,3].round(4),*M[:3,:3].ravel().round(5)];m['parts'].append(p)
    for p in F['parts']:add(p,cf(p['c']))
    for p,mid,z in (pieces(F['who'],F['pose'],'b') if F.get('who') else []):
        geo.append(p);L=np.eye(4);L[:3,3]=mid;add(dict(s='Part',z=z.tolist(),k=p['color'][1:],m=p['mat'],t=0,r=0,sh=True,e=PERSON+'__'+p['id']),L)
    for j_,c_ in enumerate(F.get('crowd',[])):
        m.setdefault('beasts',[]).append(dict(raw=whole(c_['who'],c_['pose'],m['lights'])))
    if F.get('beast'):
        B=F['beast']
        for p,mid,z in pieces(B['name'],B['pose'],'z',['form-dying','wound-open','hurt-on','coat3','coat4','coat5']+(['horn_Horn','glow'] if B.get('coat') else []),20,B['glow'],B.get('coat')):
            geo.append(p);L=np.eye(4);L[:3,3]=mid;add(dict(s='Part',z=z.tolist(),k=p['color'][1:],m=p['mat'],t=1-B['see'],r=0,sh=True,e=PERSON+'__'+p['id']),L)
    json.dump(dict(name=PERSON,bones=[['Root',None,0,0,0]],height=5,pieces=[dict(bone='Root',shape='Block',**p) for p in geo]),open(f'build/geo/{PERSON}.json','w'))
    for l in F['lights']:l['p']=(root@np.array([*l['p'],1]))[:3].tolist();m['lights'].append(l)
    if F['dim']>0:
        for l in m['lights'][:len(json.loads(keep)['lights'])]:l['b']*=1-.35*F['dim']
    json.dump(m,open(f'build/maps/{MAP}.json','w'));C=root@cf(F['cam']);e=C[:3,3];t=e-C[:3,2]*10
    if F.get('gone') and base['name'].startswith('Str') or 'Street' in SRC:pass
    r=subprocess.run(['node','tools/render.mjs','map',MAP,'--light','game','--fov',f"{F['fov']:.2f}",'--size',f'{W}x{H}','--shot','d|%f,%f,%f|%f,%f,%f'%(*e,*t)],capture_output=True,text=True)
    im=cv2.imread(f'build/shots/{MAP}_d.jpg')
    if im is None:print(r.stdout[-300:],r.stderr[-300:]);break
    im=smoke(fire(im,F,C),F,C)
    d=F['dim'];g=im.astype(np.float32)/255;l=g.mean(2,keepdims=True);g=l+(g-l)*(1-.16*d);hot=np.clip(g-.72,0,1)*1.6;g=g+cv2.GaussianBlur(hot,(0,0),W/90)*.9+cv2.GaussianBlur(hot,(0,0),W/28)*.6;g=np.clip((g-.5)*(1+.22*d)+.5-.13*d,0,1)  # client/DayFilm's colour correction
    yy,xx=np.mgrid[-1:1:H*1j,-1:1:W*1j];g*=(1-.42*F['bars']*np.clip((xx**2*.55+yy**2*.6)-.25,0,1))[...,None];im=(g*255).astype(np.uint8)
    im=(im*(1-F.get('black',0))).astype(np.uint8);b=int(H*.105*F['bars']);im[:b]=0;im[H-b:]=0;ims.append(im);cv2.imwrite(f'{D}/f{i}.jpg',im,[1,92])
(os.remove(f'build/maps/{MAP}.json') if MAP!=SRC else open(f'build/maps/{MAP}.json','w').write(keep))
while len(ims)%cols:ims.append(ims[-1]*0)
cv2.imwrite(OUT,np.vstack([np.hstack(ims[i:i+cols]) for i in range(0,len(ims),cols)]),[1,87])
