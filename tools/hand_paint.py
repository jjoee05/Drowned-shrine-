"""python3 tools/hand_paint.py → paints assets/people/hand_right|left.glb.xz again, from the hands as people/hands.py left them (git 8b98d75). Only the colour and the shading direction of each corner change: shape, bones and weights stay byte for byte.
Folds are a shade of the skin and not a red line, palms flush where blood lies near (finger pads, heels), and no patch of skin has the next one's colour. No picture is used. Then: python3 tools/hand_geo.py for the preview. Owner: hands."""
import json,lzma,struct,subprocess
import numpy as np
from scipy.spatial import cKDTree
rng=np.random.RandomState(5)
def noise(p,s):
    q=np.random.RandomState(s);o=np.zeros(len(p))
    for _ in range(14): d=q.normal(size=3);d/=np.linalg.norm(d);o+=np.sin(p@d*q.uniform(.6,1.7)*2.2+q.uniform(0,6.3))
    return o/np.sqrt(7)
E1=lambda x:np.exp(-x*x)
def ss(a,b,x): t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
def mul(c,m,k): return c*(1+(np.array(m)-1)*np.clip(k,0,1)[:,None])
for side,sx in(('right',1),('left',-1)):
    d=bytearray(lzma.decompress(subprocess.check_output(['git','show',f'8b98d75:assets/people/hand_{side}.glb.xz'])));n=struct.unpack('<I',d[12:16])[0];j=json.loads(d[20:20+n]);o0=28+n
    def view(i,t,k):
        a=j['accessors'][i];o=o0+j['bufferViews'][a['bufferView']].get('byteOffset',0)+a.get('byteOffset',0);return np.frombuffer(d,t,a['count']*k,o).reshape(-1,k)
    ps=[p['attributes'] for m in j['meshes'] for p in m['primitives']];cols=[view(a['COLOR_0'],np.uint8,4) for a in ps]
    P=np.concatenate([view(a['POSITION'],np.float32,3) for a in ps]).astype(float)*[sx,1,1];Nn=np.concatenate([view(a['NORMAL'],np.float32,3) for a in ps]).astype(float)*[sx,1,1]
    names=[j['nodes'][q]['name'] for q in j['skins'][0]['joints']];J=np.concatenate([view(a['JOINTS_0'],np.uint8,4) for a in ps]);W=np.concatenate([view(a['WEIGHTS_0'],np.uint8,4) for a in ps])/255
    on=lambda f:sum(W[:,k]*np.array([f(q) for q in names])[J[:,k]] for k in range(4))
    tip=on(lambda q:q.endswith('3') and q[-2]!='H');back=ss(-.05,.45,Nn[:,0]);palm=ss(.05,.6,-Nn[:,0]);finger=on(lambda q:q[-1] in'123')
    c=np.concatenate(cols)[:,:3]/255.
    # the colour round about, without the folds: the brighter half of the neighbours
    _,near=cKDTree(P).query(P,k=60,workers=-1);lum=c.mean(1);L=lum[near];top=L>=np.quantile(L,.55,axis=1,keepdims=True);soft=(c[near]*top[:,:,None]).sum(1)/top.sum(1,keepdims=True)
    fold=np.clip(1-lum/soft.mean(1),0,1)*(1-ss(.35,.7,tip)*ss(-.2,.2,Nn[:,0])) # the nails keep their edges
    keep=soft*(1-.42*fold)[:,None];keep=mul(keep,[1.0,.9,.86],fold*1.2);nail=ss(.35,.7,tip)*ss(-.2,.2,Nn[:,0]);dark=np.clip(.74*soft.mean(1)/np.maximum(lum,1e-3),1,2.2);c=keep*(1-nail[:,None])+c*dark[:,None]*nail[:,None] # and round a nail it is shade, not dirt
    mean=Nn[near[:,:36]].mean(1);mean/=np.linalg.norm(mean,axis=1,keepdims=True)+1e-9;m=(np.clip(fold*5,0,1)*finger*.6)[:,None];M=Nn*(1-m)+mean*m;M/=np.linalg.norm(M,axis=1,keepdims=True) # the rings round the fingers: a soft dent
    skin=1-nail;y,z=P[:,1],P[:,2]
    pad=tip*palm+finger*palm*.35;heel=E1(np.hypot((y-.17)/.15,(z+.26)/.24))*palm+E1(np.hypot((y+.19)/.13,(z+.22)/.24))*palm;row=E1((z+.66)/.075)*palm*(1-finger) # finger pads, the two heels, the cushions under the fingers
    hollow=E1(np.hypot((y-.0)/.13,(z+.38)/.17))*palm
    a,b,e=noise(P*9,1),noise(P*23,2),noise(P*60,3)
    c=mul(c,[1.03,.80,.78],skin*(.42*pad+.2*heel+.24*row)*(1+.35*a));c=mul(c,[1.05,1.06,1.0],skin*hollow*.8)
    c=mul(c,[1.0,.86,.85],skin*np.clip(.55*a+.45*b,0,1)*.32);c=mul(c,[1.04,1.04,.98],skin*np.clip(-.6*a-.4*b,0,1)*.8) # flushed and pale, never even
    c=mul(c,[.94,.97,1.02],skin*np.clip(noise(P*14,7)-.6,0,1)*palm*.8) # a vein deep down
    c=c*(1+.022*e*skin)[:,None];c=np.clip(c,0,1)
    raw=np.frombuffer(d,np.uint8);at=lambda q:q.__array_interface__['data'][0]-raw.__array_interface__['data'][0];k=0;put=[]
    for q,u in zip(cols,[view(x['NORMAL'],np.float32,3) for x in ps]):
        m=len(q);w=np.array(q);w[:,:3]=np.round(c[k:k+m]*255);put+=[(at(q),w.tobytes()),(at(u),(M[k:k+m]*[sx,1,1]).astype(np.float32).tobytes())];k+=m
    for o,b in put: d=d[:o]+b+d[o+len(b):] # (a new array: the views hold the old one)
    open(f'assets/people/hand_{side}.glb.xz','wb').write(lzma.compress(bytes(d),preset=9));print(side,'fold mean',fold.mean().round(3),'colour',c.mean(0).round(2))
