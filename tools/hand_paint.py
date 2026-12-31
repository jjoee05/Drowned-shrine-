"""python3 tools/hand_paint.py → paints assets/people/hand_right|left.glb.xz again, from the hands as people/hands.py left them (git 8b98d75). mend(): no corner past the web hangs on two fingers (skin was drawn out in slivers between them), and the joints lose the string round them (31 Dec). The bones stay byte for byte.
Folds are a shade of the skin and not a red line, palms flush where blood lies near (finger pads, heels), and no patch of skin has the next one's colour. No picture is used. Then: python3 tools/hand_geo.py for the preview. Owner: hands."""
import json,lzma,re,struct,subprocess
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
FING=('Thumb','Index','Middle','Ring','Pinky')
def mend(P,N,tri,J,W,names,at,tips,side):
    """→ P, N, J, W. P, N on the right hand's side. Corners that lie on one spot stay on one spot: everything is a function of place, direction and weights."""
    n=len(P);full=np.zeros((n,len(names)));np.add.at(full,(np.arange(n)[:,None],J),W);ix={q:i for i,q in enumerate(names)}
    fam={f:[i for i,q in enumerate(names) if q.startswith(f)] for f in FING};M=np.stack([full[:,fam[f]].sum(1) for f in FING],1)
    # 1. one finger to a corner. Past the web, the skin belongs to the finger whose middle it looks away from
    line={f:[at[f+'1'],at[f+'2'],at[f+'3'],tips[f]] for f in FING};score=np.full((n,5),-9.);past=np.zeros((n,5))
    for i,f in enumerate(FING):
        best=np.full(n,9.);foot=np.zeros((n,3));q=line[f];c=0
        for a,b in zip(q,q[1:]):
            d=b-a;L=np.linalg.norm(d);t=np.clip((P-a)@d/L**2,0,1);o=P-a-t[:,None]*d;r=np.linalg.norm(o,axis=1);m=r<best;best[m]=r[m];foot[m]=o[m];past[m,i]=(c+t*L)[m];c+=L
        score[:,i]=(foot*N).sum(1)/np.maximum(best,1e-6)-best*4
    two=np.sort(M,1)[:,-2]>.004;score=np.where(M>.004,score,-9);own=np.where(two,score.argmax(1),M.argmax(1));web=np.array([.24,.21,.21,.21,.17]);far=past[np.arange(n),own]>web[own];fix=two&far
    _,wi=np.unique(np.round(P,5),axis=0,return_inverse=True);wi=wi.ravel() # an islet of one finger in the skin of the next goes over to its neighbours
    for _ in range(12):
        v=np.zeros((wi.max()+1,5))
        for x in range(3):
            for y in range(3): np.add.at(v,(wi[tri[:,x]],own[tri[:,y]]),1)
        new=v[wi].argmax(1);ch=far&(new!=own)&(M[np.arange(n),new]>.004)
        if not ch.any(): break
        own=np.where(ch,new,own);fix|=ch
    for i in range(5):
        w=np.flatnonzero(fix&(own==i));src=np.flatnonzero((M[:,i]>.5)&~two)
        if len(w)==0: continue
        d,k=cKDTree(P[src]).query(P[w],k=6);g=1/(d+.004);g/=g.sum(1,keepdims=True);full[w]=(full[src[k]]*g[:,:,None]).sum(1)
    M2=np.stack([full[:,fam[f]].sum(1) for f in FING],1);o=M2.argmax(1);t=o[tri];lost=((t!=t[:,:1]).any(1)&(M2[tri].max(2)>.5).all(1)&far[tri].all(1));tri[lost]=tri[lost][:,:1];print(side,'corners freed',int(fix.sum()),'bridges between two fingers cut',int(lost.sum()))
    # 2. the joints: how thick the finger is, evened out along it; a third of the fold stays
    P0=P.copy()
    for i,f in enumerate(FING):
        for k in(2,3):
            q=line[f];t=q[k-1]-q[k-2];t2=q[k]-q[k-1];t=t/np.linalg.norm(t)+t2/np.linalg.norm(t2);t/=np.linalg.norm(t);v=P0-q[k-1];h=v@t;m=(M2[:,i]>.6)&(np.abs(h)<.26)&(np.linalg.norm(v,axis=1)<.34);w=np.flatnonzero(m);v=v[w]-h[w][:,None]*t;h=h[w]
            e=np.cross(t,[0,0,1.]) if abs(t[2])<.9 else np.cross(t,[0,1.,0]);e/=np.linalg.norm(e);g=np.cross(t,e);xy=np.c_[v@e,v@g];mid=[];zs=np.arange(-.24,.25,.02)
            for z in zs: u=xy[np.abs(h-z)<.03];mid.append((u.max(0)+u.min(0))/2 if len(u)>12 else [np.nan]*2)
            mid=np.array(mid);ok=~np.isnan(mid[:,0]);C=np.c_[[np.polyval(np.polyfit(zs[ok],mid[ok,j],2),h) for j in(0,1)]].T;u=xy-C;R=np.hypot(*u.T);a=np.arctan2(u[:,1],u[:,0]);rm=np.median(R)
            K=np.c_[h/.055,np.cos(a)*rm/.03,np.sin(a)*rm/.03];d,nb=cKDTree(K).query(K,k=min(800,len(K)),workers=-1);g_=np.exp(-d*d/2);X=(h[nb]-h[:,None])/.055 # a straight line fitted to the neighbours along the finger, so that a taper stays a taper
            s0,s1,s2=g_.sum(1),(g_*X).sum(1),(g_*X*X).sum(1);y0,y1=(g_*R[nb]).sum(1),(g_*X*R[nb]).sum(1);Rs=(s2*y0-s1*y1)/np.maximum(s0*s2-s1*s1,1e-9)
            nailside=ss(-.15,.25,N[w,0]) if f!='Thumb' else 0*h;amt=ss(.15,.09,np.abs(h))*(1-nailside*(ss(.03,.07,h) if k==3 else 0))*ss(.6,.9,M2[w,i])
            if f=='Thumb' and k==3: amt*=ss(.10,.05,h)
            new=R+(Rs-R)*amt*.88;P[w]+=((new/np.maximum(R,1e-6)-1)[:,None]*u)@np.stack([e,g])
    # 3. the nails lay over the very end of the finger, like little cups: smooth the back of the last joint and lay a plate on it, where nails grow
    plate=np.zeros(n);along=np.zeros(n);rim=np.zeros(n);bare=np.zeros(n)
    for i,f in enumerate(FING):
        a,b=line[f][2],line[f][3];L=np.linalg.norm(b-a);t=(b-a)/L;bk=BACK[f]-t*(BACK[f]@t);bk/=np.linalg.norm(bk);cr=np.cross(bk,t)
        w=np.flatnonzero((M2[:,i]>.6)&((P-a)@t>-.05));v=P[w]-a;h,c,u=v@t,v@cr,v@bk;up=ss(-.1,.35,N[w]@bk);top=up>.05
        band=(h>.35*L)&(h<.8*L);cm=(c[band].max()+c[band].min())/2;half=(c[band].max()-c[band].min())/2;c=c-cm
        K=np.c_[h/.03,c/.018];tr=cKDTree(K[top]);d,nb=tr.query(K,k=300);g=np.exp(-d*d/2);U=u[top][nb];H=h[top][nb]-h[:,None];C=c[top][nb]-c[:,None] # the back of the finger without the old nail
        X=np.stack([np.ones_like(H),H/.03,C/.018,(C/.018)**2],-1);G=np.einsum('ij,ijk,ijl->ikl',g,X,X)+np.eye(4)*1e-3;S=np.linalg.solve(G,np.einsum('ij,ijk,ij->ik',g,X,U)[:,:,None])[:,0,0]
        th=f=='Thumb';hc,hl,wd=.66*L,(.36 if th else .33)*L,half*(.74 if th else .72);e=(np.abs(c/wd)**2.9+np.abs((h-hc)/hl)**2.9)**(1/2.9);root=np.clip((h-hc)/hl,-1.3,1.3)
        mid_=top&(np.abs(c)<wd*.4)&(np.abs(h-hc*.8)<hl*.7);q=np.polyfit(h[mid_],S[mid_],1);flat=np.polyval(q,h)-((c/wd)**2)*wd*.42 # a plate is straighter than the finger under it
        inn=ss(1.02,.93,e);r=half;new=S+inn*(.5*np.clip(flat-S,-.01,.02)+.035*r+.02*r*np.clip(root,0,1))-np.exp(-((e-1.06)/.06)**2)*.05*r*ss(1.0,.5,root)+np.exp(-((e-1.24)/.1)**2)*.035*r*ss(.9,.3,root)
        k=up*ss(-.045,.0,h);P[w]+=((new-u)*k)[:,None]*bk;on=(k>.15);plate[w]=np.where(on,inn,0);along[w]=(root+1)/2;rim[w]=np.where(on,np.exp(-((e-1.04)/.055)**2)*ss(1.05,.6,root),0);bare[w]=k*ss(-.03,.02,h)
        print(side,f,'nail',int((plate[w]>.5).sum()),'corners, finger',half.round(3),'half wide')
    # corners on one spot stay together; the shading follows the new shape
    _,wi=np.unique(np.round(P0,5),axis=0,return_inverse=True);wi=wi.ravel();cnt=np.bincount(wi);P=np.stack([np.bincount(wi,P[:,j])/cnt for j in range(3)],1)[wi]
    def geo(p):
        fn=np.cross(p[tri[:,1]]-p[tri[:,0]],p[tri[:,2]]-p[tri[:,0]]);o=np.zeros((cnt.size,3))
        for j in range(3): np.add.at(o,wi[tri[:,j]],fn)
        return (o/(np.linalg.norm(o,axis=1,keepdims=True)+1e-12))[wi]
    g0,g1=geo(P0),geo(P);sg=np.sign((g0*N).sum(1).mean());N=N+(g1-g0)*sg;N/=np.linalg.norm(N,axis=1,keepdims=True);print(side,'skin moved at most',np.linalg.norm(P-P0,axis=1).max().round(4))
    f2=np.stack([np.bincount(wi,full[:,j],cnt.size)/cnt for j in range(full.shape[1])],1)[wi];J=np.argsort(-f2,1,kind='stable')[:,:4];W=np.take_along_axis(f2,J,1);W/=W.sum(1,keepdims=True);q=np.round(W*255).astype(int);q[:,0]+=255-q.sum(1)
    return P,N,J,q,tri,(plate,along,rim,bare)
for side,sx in(('right',1),('left',-1)):
    d=bytearray(lzma.decompress(subprocess.check_output(['git','show',f'8b98d75:assets/people/hand_{side}.glb.xz'])));n=struct.unpack('<I',d[12:16])[0];j=json.loads(d[20:20+n]);o0=28+n
    def view(i,t,k):
        a=j['accessors'][i];o=o0+j['bufferViews'][a['bufferView']].get('byteOffset',0)+a.get('byteOffset',0);return np.frombuffer(d,t,a['count']*k,o).reshape(-1,k)
    ps=[p['attributes'] for m in j['meshes'] for p in m['primitives']];cols=[view(a['COLOR_0'],np.uint8,4) for a in ps]
    P=np.concatenate([view(a['POSITION'],np.float32,3) for a in ps]).astype(float)*[sx,1,1];Nn=np.concatenate([view(a['NORMAL'],np.float32,3) for a in ps]).astype(float)*[sx,1,1]
    names=[j['nodes'][q]['name'] for q in j['skins'][0]['joints']];J=np.concatenate([view(a['JOINTS_0'],np.uint8,4) for a in ps]);W=np.concatenate([view(a['WEIGHTS_0'],np.uint8,4) for a in ps])/255
    par={q:i for i,x in enumerate(j['nodes']) for q in x.get('children',[])}
    def at(i): return np.array(j['nodes'][i].get('translation',[0,0,0]))+(at(par[i]) if i in par else 0)
    J3={q['name']:at(i)*[sx,1,1] for i,q in enumerate(j['nodes']) if 'name' in q}
    if side=='right': HB_=open('src/shared/HandBones.luau').read();TIP={m[1]:np.array([float(x) for x in re.findall(r'Vector3\.new\(([^)]*)\)',m[2])[3].split(',')]) for m in re.finditer(r'\{ name = "(\w+)", at = \{(.*?)\}, r',HB_)}
    BACK={m[1]:np.array([float(x) for x in re.findall(r'Vector3\.new\(([^)]*)\)',m[2])[2].split(',')]) for m in re.finditer(r'\{ name = "(\w+)".*?back = \{(.*?)\}',HB_)}
    base=0;tri=[]
    for m in j['meshes']:
        for p_ in m['primitives']: a_=j['accessors'][p_['indices']];tri.append(view(p_['indices'],{5123:np.uint16,5125:np.uint32}[a_['componentType']],1).reshape(-1,3).astype(int)+base);base+=j['accessors'][p_['attributes']['POSITION']]['count']
    tv=[(view(p_['indices'],{5123:np.uint16,5125:np.uint32}[j['accessors'][p_['indices']]['componentType']],1)) for m in j['meshes'] for p_ in m['primitives']];P,Nn,J,Wq,T3,(NP,NA,NR,NB)=mend(P,Nn,np.concatenate(tri),J.astype(int),W,names,J3,TIP,side);W=Wq/255
    on=lambda f:sum(W[:,k]*np.array([f(q) for q in names])[J[:,k]] for k in range(4))
    tip=on(lambda q:q.endswith('3') and q[-2]!='H');back=ss(-.05,.45,Nn[:,0]);palm=ss(.05,.6,-Nn[:,0]);finger=on(lambda q:q[-1] in'123')
    c=np.concatenate(cols)[:,:3]/255.
    # the colour round about, without the folds: the brighter half of the neighbours
    _,near=cKDTree(P).query(P,k=60,workers=-1);lum=c.mean(1);L=lum[near];top=L>=np.quantile(L,.55,axis=1,keepdims=True);soft=(c[near]*top[:,:,None]).sum(1)/top.sum(1,keepdims=True)
    fold=np.clip(1-lum/soft.mean(1),0,1)*(1-ss(.35,.7,tip)*ss(-.2,.2,Nn[:,0])) # the nails keep their edges
    ring=1-.62*finger*(1-back*.6);keep=soft*(1-.42*fold*ring)[:,None];keep=mul(keep,[1.0,.9,.86],fold*1.2*ring);nail=ss(.35,.7,tip)*ss(-.2,.2,Nn[:,0]);dark=np.clip(.74*soft.mean(1)/np.maximum(lum,1e-3),1,2.2);c=keep*(1-nail[:,None])+c*dark[:,None]*nail[:,None] # and round a nail it is shade, not dirt
    clean=NB*(1-.0*nail);src=np.flatnonzero((NB<.05)&(finger>.6)&(back>.3));dd,kk=cKDTree(P[src]).query(P,k=40);under_=c[src][kk].mean(1);c=c*(1-clean[:,None])+under_*clean[:,None];soft=soft*(1-clean[:,None])+under_*clean[:,None];fold=fold*(1-clean);nail=ss(.2,.7,NP) # the old nail's paint goes, skin as on the joint below
    mean=Nn[near[:,:36]].mean(1);mean/=np.linalg.norm(mean,axis=1,keepdims=True)+1e-9;m=(np.clip(fold*5,0,1)*finger*.6)[:,None];M=Nn*(1-m)+mean*m;M/=np.linalg.norm(M,axis=1,keepdims=True) # the rings round the fingers: a soft dent
    skin=1-nail;y,z=P[:,1],P[:,2]
    pad=tip*palm+finger*palm*.35;heel=E1(np.hypot((y-.17)/.15,(z+.26)/.24))*palm+E1(np.hypot((y+.19)/.13,(z+.22)/.24))*palm;row=E1((z+.66)/.075)*palm*(1-finger) # finger pads, the two heels, the cushions under the fingers
    hollow=E1(np.hypot((y-.0)/.13,(z+.38)/.17))*palm
    a,b,e=noise(P*9,1),noise(P*23,2),noise(P*60,3)
    c=mul(c,[1.03,.80,.78],skin*(.42*pad+.2*heel+.24*row)*(1+.35*a));c=mul(c,[1.05,1.06,1.0],skin*hollow*.8)
    c=mul(c,[1.0,.86,.85],skin*np.clip(.55*a+.45*b,0,1)*.32);c=mul(c,[1.04,1.04,.98],skin*np.clip(-.6*a-.4*b,0,1)*.8) # flushed and pale, never even
    c=mul(c,[.94,.97,1.02],skin*np.clip(noise(P*14,7)-.6,0,1)*palm*.8) # a vein deep down
    # the back of the hand: blood over the knuckles, paler where the skin is stretched between them, veins blue-green under it, hair-fine freckling
    par={q:i for i,x in enumerate(j['nodes']) for q in x.get('children',[])}
    def at(i): return np.array(j['nodes'][i].get('translation',[0,0,0]))+(at(par[i]) if i in par else 0)
    J3={q['name']:at(i)*[sx,1,1] for i,q in enumerate(j['nodes']) if 'name' in q}
    for f in('Thumb','Index','Middle','Ring','Pinky'):
        for k,(r,m) in enumerate(((.085,.85),(.062,1.),(.048,.7)),1):
            if f=='Thumb' and k==1: continue
            v=(P-J3[f'{f}{k}'])*[.55,1,.9];h=E1(np.linalg.norm(v,axis=1)/(r*1.25))*back
            c=mul(c,[1.02,.70,.66],skin*h*m*.4);c=mul(c,[1.06,1.08,1.06],skin*E1((np.linalg.norm(v,axis=1)-r*1.9)/(r*.6))*back*.28)
    def line(p,q):
        o=np.full(len(P),9.)
        for a_,b_ in zip(q[:-1],q[1:]):
            a_,b_=np.array(a_),np.array(b_);d_=b_-a_;t=np.clip(((p-a_)@d_)/(d_@d_),0,1);o=np.minimum(o,np.linalg.norm(p-a_-t[:,None]*d_,axis=1))
        return o
    wav=.013*noise(P*8,8)
    for q_,s_ in(([(.02,.1),(.05,-.14),(0,-.3),(.155,-.46),(.165,-.74)],1),([(0,-.3),(-.075,-.46),(0,-.74)],.85),([(-.075,-.46),(-.16,-.7)],.7),([(-.02,.1),(-.11,-.12),(-.16,-.36)],.6)):
        c=mul(c,[.70,.90,.99],skin*back*E1((line(P[:,1:],q_)+wav)/.021)*s_*.62)
    c=mul(c,[.86,.76,.68],skin*back*np.clip(noise(P*48,17)-1.1,0,1)*.5)
    # nails: a clean pink plate, paler at the root
    # the plate is seen through: the bed's blood in the middle, a pale half moon at the root, a thin worn-white rim, and a shadow where it goes under the skin
    bed=np.array([.90,.63,.55]);plate=NP;along=NA
    lit=c.mean(1);rel=np.clip(lit/np.maximum(soft.mean(1),1e-3),.6,1.12);tone=bed[None]*(soft.mean(1)/.72)[:,None]*rel[:,None]
    tone=tone+(np.array([.94,.76,.69])-tone)*(E1((along-.02)/.15)*.6)[:,None];rim=ss(.86,.93,along);tone=tone+(np.array([.95,.86,.76])-tone)*(rim*.8)[:,None]
    k_=ss(.2,.6,plate)[:,None];c=c*(1-k_)+tone*k_
    c=mul(c,[.70,.50,.44],NR*(1-k_[:,0]*.5)*.6) # the skin's edge round the plate
    c=c*(1+.022*e*skin)[:,None];c=np.clip(c,0,1)
    raw=np.frombuffer(d,np.uint8);at=lambda q:q.__array_interface__['data'][0]-raw.__array_interface__['data'][0];k=0;put=[]
    for q,u in zip(cols,[view(x['NORMAL'],np.float32,3) for x in ps]):
        m=len(q);w=np.array(q);w[:,:3]=np.round(c[k:k+m]*255);put+=[(at(q),w.tobytes()),(at(u),(M[k:k+m]*[sx,1,1]).astype(np.float32).tobytes())]+[(at(view(ps[len(put)//5][q_],t_,k_)),v_[k:k+m].astype(t_).tobytes()) for q_,t_,k_,v_ in(('POSITION',np.float32,3,P*[sx,1,1]),('JOINTS_0',np.uint8,4,J),('WEIGHTS_0',np.uint8,4,Wq))];k+=m
    k=t0=0 # and the triangles, with the bridges folded to nothing
    for q,v_ in zip(cols,tv): m=len(v_)//3;put.append((at(v_),(T3[t0:t0+m]-k).astype(v_.dtype).tobytes()));t0+=m;k+=len(q)
    for o,b in put: d=d[:o]+b+d[o+len(b):] # (a new array: the views hold the old one)
    k=0 # the box round each mesh, as its file says it
    for x in ps: a_=j['accessors'][x['POSITION']];q=(P*[sx,1,1]).astype(np.float32)[k:k+a_['count']];a_['min'],a_['max']=q.min(0).tolist(),q.max(0).tolist();k+=a_['count']
    h=json.dumps(j,separators=(',',':')).encode();h+=b' '*(-len(h)%4);body=bytes(d[20+n:]);d=b'glTF'+struct.pack('<II',2,20+len(h)+len(body))+struct.pack('<I',len(h))+b'JSON'+h+body
    open(f'assets/people/hand_{side}.glb.xz','wb').write(lzma.compress(bytes(d),preset=9));print(side,'fold mean',fold.mean().round(3),'colour',c.mean(0).round(2))
