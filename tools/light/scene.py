# A real light simulation of a built map: every ray of every lamp followed through bounce after bounce (Mitsuba 3, path tracing). Owner: third chat. Used to see how a room SHOULD look and to fit the game's own lamps to it (fit.py).
# pip install mitsuba. scene(name) -> (mitsuba scene, map). Surfaces are matt, in the mean colour of their photograph times their tint times their painted shade.
import json,os,glob,numpy as np,cv2
import mitsuba as mi
mi.set_variant('llvm_ad_rgb')
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../')
lin=lambda c:np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4)
hexl=lambda h:lin(np.array([int(h[i:i+2],16)/255 for i in(0,2,4)]))
_sk={}
def skins():
    import re
    if not _sk:
        for m in re.finditer(r'(\w+) = \{ set = "(\w+)"',open(R+'src/shared/MaterialSet.luau').read()):
            f=glob.glob(R+'assets/textures/%s_c.*'%m[2])
            if f: _sk[m[1]]=lin(cv2.imread(f[0])[...,::-1].reshape(-1,3)/255.).mean(0)
    return _sk
def prim(s):
    if s in('Cylinder','Upright','Ball'):
        n=16;a=np.arange(n)/n*2*np.pi;c,t=np.cos(a)*.5,np.sin(a)*.5;T=[]
        for i in range(n):
            j=(i+1)%n;p=lambda y,k:[c[k],y,t[k]];T+=[p(-.5,i),p(.5,j),p(-.5,j),p(-.5,i),p(.5,i),p(.5,j),[0,.5,0],p(.5,j),p(.5,i),[0,-.5,0],p(-.5,i),p(-.5,j)]
        T=np.array(T,float);return T[:,[1,0,2]] if s=='Cylinder' else T
    q=[(0,1,2,1),(0,1,2,-1),(1,2,0,1),(1,2,0,-1),(2,0,1,1),(2,0,1,-1)];T=[]
    for a,b,c,sg in q:
        def v(x,y):
            o=[0,0,0];o[a]=x*.5;o[b]=y*.5;o[c]=sg*.5;return o
        f=[v(-1,-1),v(1,-1),v(1,1),v(-1,-1),v(1,1),v(-1,1)];T+=f if sg>0 else f[::-1]
    T=np.array(T,float)
    if s=='WedgePart': T[:,1]=np.where((T[:,1]>0)&(T[:,2]<0),-.5,T[:,1])
    return T
FLAME=lin(np.array([1,.68,.40]));FIRE=lin(np.array([1,.52,.24]));SKY=lin(np.array([.36,.46,.74]))
def build(name,sky=.045,box=None,seen=True):
    d=json.load(open(R+f'build/maps/{name}.json'));geo={};S=skins();V=[];C=[];flames=[];own=[];pk=[]
    lamps=[l for l in d['lights'] if l['kind']=='PointLight' and l['r']>3]
    for p in d['parts']:
        if (p.get('e')or'').endswith('__flame'): flames.append(p['c'][:3])
    F=np.array(flames);inb=lambda c,m=6:box is None or all(box[i*2]-m<c[i]<box[i*2+1]+m for i in range(3))
    for p in d['parts']:
        e=p.get('e');c=np.array(p['c'][:3]);z=np.array(p['z'],float)
        if p['t']>=.5 or p['m'] in('Neon','Glass') or not(inb(c,6+z.max()/2)): continue
        near=np.linalg.norm(F-c,axis=1).min()<1.7 if len(F) else False
        if e and near and z.max()<3.2 and 'lantern' in e: continue
        if e:
            if e not in geo:
                n,i=e.split('__',1)
                g=next(q for q in json.load(open(R+f'build/geo/{n}.json'))['pieces'] if q['id']==i);P=np.array(g['p'],float).reshape(-1,3);geo[e]=(P/np.maximum(P.max(0)-P.min(0),1e-3),np.array(g['c'],float))
            P,k=geo[e]
        else: P=prim(p['s']);k=np.ones(len(P))
        M=np.array(p['c'][3:12],float).reshape(3,3);V.append(P*z@M.T+c);own.append(np.full(len(P)//3,len(pk)));pk.append((e or '')+'|'+','.join('%.1f'%round(float(v)+1e-6,1) for v in c))
        col=hexl(p['k'])*(S.get(p.get('q'),np.array([.35,.33,.3])) if p.get('q') else 1);C.append(np.clip(col[None]*k[:,None],0,.9))
    V=np.concatenate(V);C=np.concatenate(C);n=len(V)
    f='/tmp/room_%s.ply'%name
    with open(f,'wb') as o:
        o.write(('ply\nformat binary_little_endian 1.0\nelement vertex %d\n'%n+''.join('property float %s\n'%q for q in('x','y','z','r','g','b'))+'element face %d\nproperty list uchar int vertex_index\nend_header\n'%(n//3)).encode());o.write(np.hstack([V,C]).astype('<f4').tobytes())
        fa=np.zeros(n//3,dtype=[('k','u1'),('i','<i4',3)]);fa['k']=3;fa['i']=np.arange(n).reshape(-1,3);o.write(fa.tobytes())
    m={'type':'ply','filename':f,'face_normals':True,'bsdf':{'type':'twosided','b':{'type':'diffuse','reflectance':{'type':'mesh_attribute','name':'vertex_color'}}}}
    sc={'type':'scene','m':m,'env':{'type':'constant','radiance':{'type':'rgb','value':list(SKY*sky)}}}
    src=[]
    for l in lamps:
        c=np.array(l['p']);
        if not inb(c,2): continue
        fire=l['k'].lower() in('ff9150','ff8a3a')
        near=[f for f in flames if np.linalg.norm(np.array(f)-c)<2.5]
        if not near and not fire: continue # a lamp hung in empty air, to help the candles: there is no such thing in a real room
        src.append((near[0] if near and not fire else list(c),'fire' if fire else 'oil',l['b']))
    for f in flames:
        if inb(f,1) and not any(np.linalg.norm(np.array(f)-np.array(s[0]))<2.5 for s in src if s[1]=='oil'): src.append((f,'wax',.3))
    for i,(c,k,b) in enumerate(src): # radiant intensity: a lamp of 1 gives a pale thing 1 stud away about 40, so about .4 at ten studs
        r=.45 if k=='fire' else .16;I={'fire':46,'oil':34,'wax':7}[k];col=(FIRE if k=='fire' else FLAME);col=col/col.max()
        sc[f's{i}']={'type':'sphere','center':[float(x) for x in c],'radius':r,'emitter':{'type':'area','radiance':{'type':'rgb','value':[float(x) for x in col*I/(np.pi*r*r)]}}}
    d['own']=np.concatenate(own);d['pk']=pk;return mi.load_dict(sc),d,src
def cam(o,t,w,h,fov=70):
    return mi.load_dict({'type':'perspective','fov':fov,'fov_axis':'y','to_world':mi.ScalarTransform4f().look_at(origin=o,target=t,up=[0,1,0]),'film':{'type':'hdrfilm','width':w,'height':h,'rfilter':{'type':'gaussian'}},'sampler':{'type':'independent'}})
def tone(x,ev=1.0,wb=(1,1,1)): # the filmic curve both pictures use
    x=np.maximum(x,0)*ev*np.array(wb)/.6;a=x@np.array([[.59719,.35458,.04823],[.076,.90834,.01566],[.0284,.13383,.83777]]).T;b=(a*(a+.0245786)-.000090537)/(a*(.983729*a+.432951)+.238081);o=np.clip(b@np.array([[1.60475,-.53108,-.07367],[-.10208,1.10813,-.00605],[-.00327,-.07276,1.07602]]).T,0,1)
    return np.where(o<=.0031308,o*12.92,1.055*o**(1/2.4)-.055)
