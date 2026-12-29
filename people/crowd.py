"""Forty-two customers. One maker, a wardrobe that is shared, and a face of their own for each. python3 people/crowd.py [id ...] -> /tmp/crowd/<id>.glb. Owner: people.
A face = MakeHuman shape targets thrown with the person's name + a photographed skin (18 sheets: young, middle, old). Clothes = CC0 meshes; their own seams and folds, a photographed weave, and a colour that is only a tint,
so that one page of cloth serves everybody who wears it. Nothing here leaves the machine with a corner mark or a body in it: `only_used` keeps of every picture just what the mesh shows."""
import sys,os,re,json,gzip,zlib,glob
sys.path.insert(0,'people');os.environ.setdefault('BAKE','/tmp/wz/bake.so')
from make import *
import cloth as C,extras as EX
ITEMS='/tmp/mh/vrm-avatar-maker/web/assets/items/';OUT='/tmp/crowd';os.makedirs(OUT,exist_ok=True)
EXTRA=['CloakFL','CloakFR','CloakBL','CloakBR','SkirtB','SkirtFL','SkirtFR','Beard1','Beard2','HairB','Hat','ToeR','ToeL'];N=1024
read=lambda p:cv2.imread(p,-1)
def wear(b,name): # an item in the avatar maker's own form: every vertex hangs from three of the body's
    j=json.load(open(ITEMS+name+'.json'));B=gzip.open(ITEMS+name+'.bin.gz').read();g=lambda k:np.frombuffer(B,{'I':np.uint32,'f':np.float32}[j['layout'][k][2]],j['layout'][k][1],j['layout'][k][0])
    raw=b['raw'];sc=np.ones(3)
    for i,k in enumerate('xyz'):
        if k in j['scale']: p,q,d=j['scale'][k];sc[i]=abs(raw[p][i]-raw[q][i])/d
    r=g('refs').reshape(-1,3).astype(int);w=g('weights').reshape(-1,3);o=g('offsets').reshape(-1,3)
    v=(raw[r]*w[...,None]).sum(1)+o*sc;names=sorted(b['W']);W=np.stack([b['W'][k] for k in names],1);Wm=(W[r]*np.abs(w)[...,None]).sum(1);Wm/=np.maximum(Wm.sum(1,keepdims=True),1e-9)
    from fit import pose
    v=pose(b,v*np.array([-1,1,-1]),Wm,names);src=g('source').astype(int);uv=g('uv').reshape(-1,2)*[1,-1]+[0,1];tri=g('indices').reshape(-1,3).astype(int)
    return dict(v=v,W=Wm,names=names,src=src,uv=uv,tri=tri,hide=g('delete'))
def mk(name,v,W,uv,tri,names,mat,src=None): # finished part out of plain arrays; normals across seams
    src=np.arange(len(uv)) if src is None else src;n=np.zeros_like(v);F=src[tri];fn=np.cross(v[F[:,1]]-v[F[:,0]],v[F[:,2]]-v[F[:,0]])
    for i in range(3): np.add.at(n,F[:,i],fn)
    n/=np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9);return dict(name=name,v=v[src],n=n[src],uv=np.array(uv,float),i=tri.reshape(-1),W=W[src],names=names,mat=mat,src=src)
def keep(p,m): # only the triangles in m
    t=p['i'].reshape(-1,3)[m];u,inv=np.unique(t,return_inverse=True);return {**p,'v':p['v'][u],'n':p['n'][u],'uv':p['uv'][u],'W':p['W'][u],'i':inv.reshape(-1),'src':p['src'][u],**({'ao':p['ao'][u]} if 'ao' in p else {})}
def clip(p,d): # cut a sheet along d=0, keeping d>0: a clean hem instead of saw teeth
    t=p['i'].reshape(-1,3);A={k:[p[k]] for k in('v','n','uv','W')+(('ao',) if 'ao' in p else ())};n=len(p['v']);new={};out=[];L=[]
    def cut(a,b):
        k=(min(a,b),max(a,b))
        if k not in new: new[k]=n+len(L);L.append((k[0],k[1],d[k[0]]/(d[k[0]]-d[k[1]])))
        return new[k]
    for x in t:
        s_=[d[i]>0 for i in x];c=sum(s_)
        if c==3: out.append(list(x))
        elif c==1: i=s_.index(True);a,b,e=x[i],x[(i+1)%3],x[(i+2)%3];out.append([a,cut(a,b),cut(a,e)])
        elif c==2: i=s_.index(False);a,b,e=x[i],x[(i+1)%3],x[(i+2)%3];q,r=cut(a,b),cut(a,e);out+=[[q,b,e],[q,e,r]]
    q=dict(p)
    if L:
        i,j,f=(np.array(z) for z in zip(*L));f=f.astype(float)
        for k in A: g=f if p[k].ndim==1 else f[:,None];q[k]=np.concatenate([p[k],p[k][i]*(1-g)+p[k][j]*g])
        q['src']=np.concatenate([p['src'],np.arange(len(L))+int(p['src'].max())+1])
    q['i']=np.array(out,int).reshape(-1);return keep(q,np.ones(len(out),bool))
def mid(p,k='v'): return p[k][p['i']].reshape(-1,3,p[k].shape[1]).mean(1)
def shell(p,name,mat,d,off,names): # a second layer lying on a garment: an apron, a shawl
    q=clip(p,d);q.pop('item',0);o=off(q['v']) if callable(off) else np.full(len(q['v']),off);q={**q,'name':name,'mat':mat,'v':q['v']+q['n']*o[:,None]}
    lo,hi=q['v'].min(0),q['v'].max(0);q['uv']=np.stack([(q['v'][:,0]-lo[0])/(hi[0]-lo[0]),(hi[1]-q['v'][:,1])/(hi[1]-lo[1])],1);return q
def split(p,parts): # one garment, several cloths: parts = [(name, rgb, test on u,v)], what is left keeps its own colour. Same page for all
    c=mid(p,'uv');left=np.ones(len(c),bool);out=[]
    for n,rgb,f in parts:
        m=f(c[:,0],c[:,1])&left;left&=~m
        if m.any(): out.append({**keep(p,m),'name':n,'rgb':rgb})
    return [keep(p,left)]+out
SHIRTS=lambda u,v:((u>.58)&(u<.70)&(v<.30))|((u>.845)&(v>.25)&(v<.55))|((u>.60)&(u<.80)&(v>.555)&(v<.63))|((u<.205)&(v>.11)&(v<.215)&~((u>.175)&(v<.165)))
def turned(prof,n,c,sx,sz,tilt=0,wob=0,seed=0): # a hat on the lathe: prof=[(r,y)]
    v=[];uv=[];t=[];r=np.random.default_rng(seed);ph=r.uniform(0,6)
    L=np.cumsum([0]+[np.hypot(prof[i+1][0]-prof[i][0],prof[i+1][1]-prof[i][1]) for i in range(len(prof)-1)]);L/=L[-1]
    for i,(R,y) in enumerate(prof):
        for k in range(n+1):
            a=2*np.pi*k/n;v.append([c[0]+R*np.sin(a)*sx,c[1]+y+wob*R*np.sin(2*a+ph)+wob*.5*R*np.sin(3*a+ph*2),c[2]-R*np.cos(a)*sz]);uv.append([k/n*3%1.0001 if 0 else k/n,L[i]])
    for i in range(len(prof)-1):
        for k in range(n): a=i*(n+1)+k;t+=[[a,a+n+1,a+1],[a+1,a+n+1,a+n+2]]
    v=np.array(v);d=v-c;ca,sa=np.cos(tilt),np.sin(tilt);v=c+np.stack([d[:,0]*ca-d[:,1]*sa*.35,d[:,1]+d[:,0]*sa*.35,d[:,2]],1);return v,np.array(uv),np.array(t)
HATS={ # radius and height in head-widths, brim first (inside of the crown up to the rim, out, back, up)
 'top':[(1.0,-.02),(1.62,.03),(1.66,.07),(1.60,.08),(1.04,.05),(1.02,.10),(.99,.75),(1.08,1.45),(1.07,1.50),(.9,1.52),(0,1.50)],
 'bowler':[(1.0,-.02),(1.45,.00),(1.55,.09),(1.52,.13),(1.42,.06),(1.05,.05),(1.04,.12),(1.03,.45),(.93,.72),(.68,.90),(.36,.97),(0,.99)],
 'wide':[(1.0,-.02),(1.75,-.06),(2.15,-.14),(2.17,-.11),(1.75,-.02),(1.06,.05),(1.03,.14),(.98,.50),(.86,.74),(.55,.86),(.25,.80),(0,.78)],
 'flat':[(1.0,-.12),(1.06,.02),(1.16,.10),(1.24,.20),(1.22,.30),(1.05,.38),(.6,.43),(0,.44)],
 'mob':[(1.12,-.10),(1.22,-.06),(1.10,.00),(1.03,.03),(1.12,.12),(1.24,.34),(1.18,.60),(.90,.80),(.5,.90),(0,.92)],
 'straw':[(1.0,-.02),(1.6,-.01),(2.0,-.06),(2.02,-.03),(1.6,.02),(1.05,.05),(1.03,.12),(1.0,.45),(.95,.55),(.6,.60),(0,.61)]}
# ── the wardrobe: mesh, picture for seams and folds, weave, how far the weave repeats, how much of the picture's own light and dark
TX='/tmp/mh/vrm-avatar-maker/web/assets/textures/'
W_={'robe':('donitz_monk_robe','donitz_monk_robe.jpg','wild_canvas',7,.8),'suit':('mh:outfit/toigo_male_suit_tie_and_jacket',None,'cloth',9,.8),'waist':('male_casualsuit05','male_casualsuit05.jpg','cloth',9,1),
 'dungaree':('male_worksuit01','male_worksuit01.jpg','wild_canvas',9,1),'jumper':('toigo_fisherman_sweater','toigo_fisherman_sweater.jpg','cloth',12,1),'wool':('toigo_wool_pants','toigo_wool_pants.jpg','cloth',10,.8),
 'tunic':('rehmanpolanski_viking_tunic','rehmanpolanski_viking_tunic.jpg','wild_canvas',8,0),'breeches':('rehmanpolanski_viking_pants','rehmanpolanski_viking_pants.jpg','cloth',9,.8),
 'skirt':('toigo_long_full_skirt',None,'cloth',7,0),'bodice':('mh:top/bth_shirtwhite',None,'wild_canvas',10,0),'costume':('female_elegantsuit01','female_elegantsuit01.jpg','cloth',9,1),
 'boots':('toigo_ankle_boots_male','toigo_ankle_boots_male.jpg','leather',4,1),'ladyboots':('toigo_ankle_boots_female','toigo_ankle_boots_female.jpg','leather',4,1),'vboots':('rehmanpolanski_viking_boots','rehmanpolanski_viking_boots.jpg','leather',4,1)}
PAGES={'flat':dict(color=np.full((64,64,3),158,np.float32),normal=np.full((64,64,3),(255,127.5,127.5),np.float32),rough=np.full((64,64),235,np.float32))}
def weave(n,kind,rep,S=N):
    p=glob.glob(f'assets/textures/{n}_{kind}.*');im=cv2.imread(p[0],0 if kind=='r' else 1) if p else None
    if im is None: return np.full((S,S) if kind=='r' else (S,S,3),205 if kind!='n' else 127.5,np.float32)+(np.float32([127.5,0,0]) if kind=='n' else 0)
    return tile(im,S,rep).astype(np.float32)
def used(p,m): # of every page only what this mesh shows; the rest is one flat colour
    S=m['color'].shape[0];mk=C.page(p,p['ao'][:,None],S)[1];u=cv2.dilate(mk.astype(np.uint8),np.ones((3,3),np.uint8))>0
    for k in('color','normal','rough'):
        x=np.asarray(m[k],np.float32);f=x[u].mean(0) if u.any() else x.mean((0,1))
        if k=='color' and x.shape[2]==4: f[3]=0
        m[k]=np.where(u if x.ndim==2 else u[...,None],x,f)
    return m
def garment(p,item,J): # a page of cloth, nearly white: the wearer's colour comes on top
    key=p['mat']
    if key in PAGES: return
    mesh,pic,wv,rep,own=W_[item];S=N;a,m=C.page(p,np.concatenate([p['v'],p['ao'][:,None]],1),S);pos,ao=a[...,:3],np.clip(np.where(m,a[...,3],1),0,1)
    w=weave(wv,'c',rep).mean(2);w=(w/w.mean())**1.5;col=np.repeat(w[...,None],3,2)
    leather=item in('boots','ladyboots','vboots')
    if item=='suit':
        tie=np.zeros((S,S),bool);tie[int(.21*S):int(.5615*S),int(.742*S):]=1;wh=np.zeros((S,S),bool);wh[:int(.21*S),int(.742*S):]=1
        su=cv2.resize(read('/tmp/mh/makehuman-threejs/data/wardrobe/outfit/toigo_male_suit_tie_and_jacket/Suit-tie-Jacket-diff.webp')[...,:3],(S,S),interpolation=cv2.INTER_AREA).astype(np.float32)/255;l=su.mean(2)
        fine=np.clip(1+(l-cv2.GaussianBlur(l,(0,0),9))*3,.6,1.4)[...,None];
        fine[tie|wh]=np.clip(1+(l-l[tie].mean())*1.5,.5,1.7)[tie|wh][:,None];col*=fine
    if pic and own:
        q=cv2.resize(read(TX+pic)[...,:3],(S,S),interpolation=cv2.INTER_AREA).astype(np.float32)/255;l=q.mean(2,keepdims=True);on=cv2.erode(m.astype(np.uint8),np.ones((3,3)))>0
        if item in('waist','costume'): # several cloths on one page: keep how they differ, take the denim out
            h=q[...,0]-q[...,2];blue=np.clip((h-.06)*8,0,1)[...,None];k=l/.42;stripe=np.clip((q[...,2]-q[...,1]-.10)*8,0,1)[...,None]
            z=k*(1-blue)+blue*(l/ max(.01,float(l[(blue[...,0]>.5)&on].mean() if ((blue[...,0]>.5)&on).any() else .4)))*.75
            q2=np.where(q.max(2,keepdims=True)>.62,1.55*l+.15,z);q2=q2*(1-stripe)+stripe*np.float32([.34,.36,.55]);col*=np.clip(q2,.12,1.7)
        else: lm=l/max(.02,float(l[on].mean()));col*=np.clip(1+(lm-1)*own,.25,1.8)
    sp=[(J['LowerArmL'],(0,1,0),.42,3.2,1,.5),(J['LowerArmR'],(0,1,0),.42,3.2,1,-.5),(J['ShinL'],(0,1,0),.48,2.4,1,.35),(J['ShinR'],(0,1,0),.48,2.4,1,-.35),(J['Hips']*[1,.95,1],(0,1,0),.4,2.4,1,0),(J['FootL']+[0,.3,0],(0,1,0),.3,3.4,1,.3),(J['FootR']+[0,.3,0],(0,1,0),.3,3.4,1,-.3)]
    if item in('robe','skirt'): sp=[(J['LowerArmL'],(0,1,0),.42,3,1,.5),(J['LowerArmR'],(0,1,0),.42,3,1,-.5)]
    fo=np.zeros((S,S),np.float32) if leather else cv2.GaussianBlur(C.folds(pos,sp),(0,0),2.4)
    if item in('robe','skirt'): # long cloth falls: deepening pleats from the waist down
        ang=np.arctan2(pos[...,0],-pos[...,2]);d=np.clip((J['Hips'][1]+.1-pos[...,1])/2,0,1)**.7;fo+=d*np.sin(ang*13+1.7*np.sin(ang*5)+pos[...,1]*.5)*.55
    mud=np.clip((.8-pos[...,1])/.75,0,1)**1.4*(.5+.5*C.noise(pos,5))*(.75 if not leather else .5)
    col=col*(1+(.05 if leather else .09)*C.noise(pos,9,3)+.07*C.noise(pos,31,4))[...,None]
    col=col*(1+.17*np.clip(fo,-1,1))[...,None]*(.34+.66*np.clip(ao*1.3,0,1)**.9)[...,None]*(1+.10*C.noise(pos,1.7,5))[...,None];g=float(np.median(col[m])) if m.any() else 1
    col=np.clip(col/g*(.62 if not leather else .5),0,1);col=col*(1-mud[...,None])+np.float32([.16,.20,.25])*mud[...,None]
    PAGES[key]=used(p,dict(color=col*255,normal=C.mix_normals(weave(wv,'n',rep),bump(np.clip(128+fo*34,0,255),6)),rough=np.clip(np.full((S,S),105 if leather else 232,np.float32)+mud*60,0,250)))
def plain(p,key,wv,rep,S=512,rough=235,hem=0):
    if key in PAGES: return
    a,m=C.page(p,np.concatenate([p['v'],p['ao'][:,None]],1),S);w=weave(wv,'c',rep,S).mean(2);w=(w/w.mean())**1.6;ao=np.clip(np.where(m,a[...,3],1),0,1);n=C.noise(a[...,:3],3.1,2);st=weave(wv,'n',rep,S)
    c=.62*w*(1+.13*n+.09*C.noise(a[...,:3],11,5)+.08*C.noise(a[...,:3],37,6))*(.42+.58*np.clip(ao*1.3,0,1));PAGES[key]=dict(color=np.clip(np.repeat(c[...,None],3,2)*255,0,255),normal=st,rough=np.full((S,S),rough,np.float32))
def skin(p,key,sheet,J,box=None,stubble=0,seed=0): # the photograph: a little cooler, redder where blood is near
    if key in PAGES: return
    im=read(sheet).astype(np.float32)[...,:3];H=im.shape[0]
    im=cv2.resize(im[int(box[2]*H):int(box[3]*H),int(box[0]*H):int(box[1]*H)] if box else im,(N,N),interpolation=cv2.INTER_CUBIC if box else cv2.INTER_AREA)
    a,m=C.page(p,np.concatenate([p['v'],p['ao'][:,None]],1),N);pos,ao=a[...,:3],np.clip(np.where(m,a[...,3],1),0,1);g=im.mean(2);hi=g-cv2.GaussianBlur(g,(0,0),7);lin=np.clip(im/255,0,1)**1.28;me=lin.mean(2,keepdims=True);lin=me+(lin-me)*.78;lin*=np.float32([1.0,.94,.92])
    if box:
        E=J['EyeR'];r=np.random.default_rng(seed);k=r.uniform(.5,1.2);red=k*(np.exp(-((np.abs(pos[...,0])-.18)**2/.006+(pos[...,1]-E[1]+.18)**2/.010+(pos[...,2]-E[2])**2/.03))*.20+np.exp(-(pos[...,0]**2/.0025+(pos[...,1]-E[1]+.16)**2/.004+(pos[...,2]-E[2]+.10)**2/.02))*.26)
        lin*=1-red[...,None]*np.float32([.55,.48,.02])
        if stubble:
            st=cv2.filter2D(r.random((N,N)).astype(np.float32),-1,np.ones((5,1),np.float32)/5);st=(st-st.mean())/st.std();j=J['Jaw'];k=np.clip((E[1]-.20-pos[...,1])/.10,0,1)*np.clip((pos[...,1]-(E[1]-.68))/.1,0,1)*np.clip((.02-pos[...,2])/.12,0,1)*np.clip(.55+.3*st,0,1)*stubble;lin=lin*(1-k[...,None]*.6)+np.float32([.16,.15,.15])*k[...,None]*.6
        d=np.random.default_rng(seed+1);
        for _ in range(int(d.integers(0,26)) if d.random()<.4 else 0): # freckles
            x=np.array([d.uniform(-.24,.24),E[1]-d.uniform(.02,.24),E[2]-.05]);lin*=1-(.2*np.exp(-((pos-x)[...,:2]**2).sum(2)/.000025))[...,None]*np.float32([1,.8,.5])
    PAGES[key]=used(p,dict(color=lin*255*(.45+.55*np.clip(ao*1.35,0,1)**.8)[...,None],normal=bump(np.clip(128+hi*1.1,0,255),.7),rough=np.clip(160-hi*1.5,108,225)))
def hairpage(p,key,pic):
    if key in PAGES: return
    a=cv2.resize(read(pic),(N,N),interpolation=cv2.INTER_AREA);g=a[...,:3].astype(np.float32).mean(2)/255;al=a[...,3].astype(np.float32) if a.shape[2]==4 else np.full((N,N),255,np.float32);on=al>128;g=(g/max(.02,g[on].mean()))**.75
    q=C.page(p,np.concatenate([p['v'],p['ao'][:,None]],1),N)[0];c=np.clip(g[...,None]*np.ones(3,np.float32)*.55*(1+.12*C.noise(q[...,:3],9,2))[...,None],0,1)*255*(.4+.6*np.clip(q[...,3:4]*1.3,0,1))
    PAGES[key]=used(p,dict(color=np.dstack([c,np.clip(al*1.2,0,255)]),normal=bump(np.clip(g*90,0,255),.6),rough=np.full((N,N),150,np.float32)))
HAIR={'short1':'short01','short2':'short02','short3':'short03','short4':'short04','messy':'cortu_short_messy_hair','bob1':'bob01','bob2':'bob02','braid':'braid01','pony':'ponytail01','long':'long01','curl':'afro01','under':'toigo_curled_under_bob','blunt':'toigo_blunt_bob'}
BEARD={'full':'rehmanpolanski_beard_viking','short':'beard_short','goat':'beard_goatee'}
def RGB(h,k=.62,d=.80):
    c=[int(h[i:i+2],16)/255 for i in(1,3,5)];g=sum(c)/3;return tuple((g+(x-g)*k)*d+.015 for x in c)
def person(s):
    r=np.random.default_rng(zlib.crc32(s['id'].encode()));m=s['male'];T={}
    def th(n,a,b=None): x=r.normal(0,1)*a*(1 if m else .7);T[n+('-incr' if x>0 else '-decr')]=min(1,abs(x))
    for n,a in(('nose/nose-scale-horiz',.4),('nose/nose-scale-vert',.4),('nose/nose-hump',.45),('nose/nose-point-width',.4),('nose/nose-volume',.4),('nose/nose-scale-depth',.35),('chin/chin-width',.4),('chin/chin-height',.35),('chin/chin-prominent',.4),('chin/chin-bones',.4),('mouth/mouth-scale-horiz',.35),
        ('mouth/mouth-lowerlip-volume',.4),('mouth/mouth-upperlip-volume',.35),('forehead/forehead-scale-vert',.3),('head/head-scale-horiz',.25),('head/head-scale-vert',.3),('head/head-fat',.3),('head/head-age',.25)): th(n,a)
    for n,a in(('cheek/*-cheek-bones',.45),('cheek/*-cheek-volume',.4),('eyes/*-eye-scale',.25),('eyes/*-eye-bag',.35),('ears/*-ear-scale',.3),('ears/*-ear-wing',.4)): th(n,a)
    T['head/head-'+r.choice(['oval','round','square','rectangular','diamond','triangular'] if m else ['oval','round','oval','diamond'])]=float(r.uniform(.2,.6));T.update(s.get('face',{}))
    b=body(dict(male=m,age=s['age01'],muscle=s.get('muscle',.5),weight=s.get('weight',.5),height=s.get('tall',.5),race=s.get('race',{'caucasian':1}),targets=T,studs=s.get('studs',5.6)));J=b['joints']
    names=sorted(b['W'])+EXTRA;full=lambda w,nm:np.stack([w[:,nm.index(k)] if k in nm else np.zeros(len(w)) for k in names],1);P=[];tint={};hide=set()
    def put(item,mat=None,rgb=None,name=None):
        q=W_[item][0]
        if q.startswith('mh:'): f=fit(b,q[3:]);p=part(name or item,f['v'],f['f'],f['fuv'],f['uv'],full(f['W'],f['names']),names,mat or item);hide.update(f['hide'])
        else: f=wear(b,q);p=mk(name or item,f['v'],full(f['W'],f['names']),f['uv'],f['tri'],names,mat or item,f['src']);hide.update(int(x) for x in f['hide'])
        p['item']=item
        if item=='costume': p=clip(p,p['v'][:,1]-J['Hips'][1]-.15);p['item']=item # its own narrow skirt goes, a long one takes its place
        p['rgb']=rgb;P.append(p);return p
    top=None
    for item,rgb in s['wear']:
        p=put(item,rgb=RGB(rgb))
        if item in('boots','ladyboots','vboots'): # the boot bends over the ball of the foot
            for S in 'RL': f_=J['Foot'+S];b_=.165*(J['ThighR'][1]-f_[1]);k_=np.clip((f_[2]-b_+.07-p['v'][:,2])/.14,0,1)*np.clip((.42-p['v'][:,1])/.1,0,1);k_=k_*k_*(3-2*k_);t_=p['W'][:,names.index('Foot'+S)]*k_;p['W'][:,names.index('Foot'+S)]-=t_;p['W'][:,names.index('Toe'+S)]+=t_
        if item in('robe','suit','waist','dungaree','jumper','tunic','bodice','costume'): top=p
        if item in('robe','skirt'): # the hem swings with the skirt bones
            y=p['v'][:,1];d=np.clip((J['Hips'][1]-.2-y)/2.2,0,1);R=np.clip(p['v'][:,0]/1.2+.5,0,1);B=np.clip(p['v'][:,2]/.9+.5,0,1);arm=sum(p['W'][:,names.index(k)] for k in names if k[:5] in('Upper','Lower','HandL','HandR','Finge'));d=d*(arm<.2);p['W']*=(1-d)[:,None]
            for k,w in(('SkirtB',B),('SkirtFR',(1-B)*R),('SkirtFL',(1-B)*(1-R))): p['W'][:,names.index(k)]+=d*w
    # pull what is worn on top out over what is under it, so that no shirt comes through a skirt
    low=[p for p in P if p['item'] in('skirt','wool','breeches')]
    if top is not None and top['item'] in('jumper','tunic') and low: k=np.clip((J['Hips'][1]+.55-top['v'][:,1])/.3,0,1);top['v']=top['v']+top['n']*(k*.06)[:,None]
    if top is not None and top['item'] in('bodice','costume') and low: low[0]['v']=low[0]['v']+low[0]['n']*.045
    # skin: head, neck and hands only
    NK,HY=J['Neck'][1],J['HandR'][1];sel=[]
    for i,g in enumerate(b['g']):
        if g!='body': continue
        c=b['v'][b['faces'][i]].mean(0)
        if (c[1]>NK-((.50 if abs(c[0])<.17 else .30) if any(w[0] in('costume','waist') for w in s['wear']) else .17) and abs(c[0])<(.30 if c[1]<NK-.1 else .42)) or (abs(c[0])>.45 and c[1]<HY+.16 and c[1]>HY-1.1): sel.append(i)
    k=part('skin',b['v'],[b['faces'][i] for i in sel],[b['fuv'][i] for i in sel],b['uv'],full(np.stack([b['W'][q] for q in sorted(b['W'])],1),sorted(b['W'])),names,'skin')
    box=(.632,1.,.172,.858);c=mid(k,'uv');h=(c[:,0]>box[0])&(c[:,1]>box[2])&(c[:,1]<box[3]);hd=keep(k,h);hd['uv']=np.stack([(hd['uv'][:,0]-box[0])/(box[1]-box[0]),(hd['uv'][:,1]-box[2])/(box[3]-box[2])],1);hn=keep(k,~h)
    sheet=TX+f"skin_{s['skin']}_{'male' if m else 'female'}.jpg";st=s.get('stubble',0);sk=s['skin']+('_m' if m else '_f');hd.update(name='head',mat=f"head_{sk}_{s['id'] if st else int(r.integers(0,2))}",rgb=None);hn.update(name='hands',mat='hands_'+sk,rgb=None);P+=[hd,hn]
    f=fit(b,'eyes/high-poly');e=part('eyes',f['v'],f['f'],f['fuv'],f['uv'],full(f['W'],f['names']),names,'eyes_'+s['eye']);e=keep(e,~((e['uv'][e['i']].reshape(-1,3,2)>.87).all(1).all(1)));e['rgb']=None;P.append(e)
    HC=RGB(s['hair'][1],.8,.95);dark=lambda c,k:tuple(x*k for x in c)
    def strand(item,name,rgb):
        f=wear(b,item);p=mk(name,f['v'],full(f['W'],f['names']),f['uv'],f['tri'],names,name+'_'+item,f['src']);p['rgb']=rgb;p['pic']=TX+item+'.webp';P.append(p);return p
    strand('eyebrow%03d'%s.get('brow',1+int(r.integers(0,12))),'brow',dark(HC,.8))
    lash=strand('eyelashes01','lash',(.10,.08,.07))
    sv=b['v'][sorted(b['G']['body'])];hv=sv[sv[:,1]>J['EyeR'][1]+.12];cx,cz=0,(hv[:,2].min()+hv[:,2].max())/2;rx=np.abs(hv[:,0]).max();rz=(hv[:,2].max()-hv[:,2].min())/2;by=J['EyeR'][1]+.19;top_=sv[:,1].max()
    hat=s.get('hat')
    if s['hair'][0]!='bald' or hat: # the scalp gives way to what is on it
        k=np.clip((hd['v'][:,1]-by-.02)/.16,0,1)*np.clip((hd['v'][:,1]-by-.02)/.16+np.clip((hd['v'][:,2]-cz)/rz+.4,0,1),0,1);hd['v']=hd['v']-hd['n']*(k*(.10 if hat else .055))[:,None]
    if s['hair'][0]!='bald':
        hr=strand(HAIR[s['hair'][0]],'hair',HC)
        if hat and hat[0] not in('hood',): # what is under the hat stays under the hat
            c=mid(hr);u=hr['v'];k=np.clip((u[:,1]-by+.10)/.25,0,1);hr['v']=np.where((u[:,1]>by-.1)[:,None],np.stack([u[:,0]*(1-k*np.clip(1-rx*.96/np.maximum(np.hypot(u[:,0],(u[:,2]-cz)*rx/rz),.01),0,1)),u[:,1],cz+(u[:,2]-cz)*(1-k*np.clip(1-rx*.96/np.maximum(np.hypot(u[:,0],(u[:,2]-cz)*rx/rz),.01),0,1))],1),u);kk=keep(hr,mid(hr)[:,1]<by+.10);hr.clear();hr.update(kk)
        if hat and hat[0]=='hood': kk=keep(hr,(mid(hr)[:,1]<by-.02)&(mid(hr)[:,2]<cz+.05));hr.clear();hr.update(kk)
        if s['hair'][0] in('long','braid','pony'): k=np.clip((J['Jaw'][1]-hr['v'][:,1])/.5,0,1)*.7;hr['W']*=(1-k)[:,None];hr['W'][:,names.index('HairB')]+=k
    if s.get('beard'):
        bd=strand(BEARD[s['beard']],'beard',HC);L=s.get('bl',.5);v=bd['v'];t=np.clip((J['Jaw'][1]-.02-v[:,1])/.45,0,1);v[:,1]+=t*.3*(1-L);v[:,0]*=1-.2*t;v[:,2]+=.03*t;y=v[:,1];k=np.clip((J['Jaw'][1]-.1-y)/.35,0,1);bd['W']*=(1-k)[:,None];bd['W'][:,names.index('Beard1')]+=k
    if s.get('tash'): strand('rehmanpolanski_moustache_viking','tash',HC)
    if hat:
        if hat[0]=='hood':
            f=wear(b,'donitz_monk_robe_hood');p=mk('hat',f['v'],full(f['W'],f['names']),f['uv'],f['tri'],names,'hood',f['src'])
        else:
            q=1.10;CAP=hat[0]=='flat'
            if CAP: v,uv,t=EX.cap(rx*1.03,rz*1.03,r);v=v+np.array([cx,by+.03,cz+.01]);r.uniform();r.integers(99)
            else: v,uv,t=turned([(a*rx*q,y*rx) for a,y in HATS[hat[0]]],88,np.array([cx,by+.02,cz+.02]),1,rz/rx,tilt=float(r.uniform(-.14,.14)),wob={'wide':.035,'straw':.03,'flat':.03,'mob':.05}.get(hat[0],.006),seed=int(r.integers(99)))
            if hat[0]=='mob': # gathered on a band
                a=np.arctan2(v[:,0],-(v[:,2]-cz));k=np.clip((v[:,1]-by)/.05,-1,1);v[:,[0,2]]=np.array([cx,cz])+(v[:,[0,2]]-np.array([cx,cz]))*(1+.05*np.sin(a*17+np.sin(a*3)*2)*np.abs(k))[:,None]
            if 0: fr=np.clip((cz-v[:,2])/rz,0,1.3)*np.clip((v[:,1]-by+.02)/.05,0,1);v[:,2]-=.09*fr**2;v[:,1]-=.07*fr**2
            top_c=max(0,(top_-.0)-(by+.02+(.40 if CAP else max(y for _,y in HATS[hat[0]]))*rx)+.03);v[:,1]=np.where(v[:,1]>by+.03,by+.03+(v[:,1]-by-.03)*(1+top_c/(.44*rx)),v[:,1]) if CAP else v[:,1]+np.where(v[:,1]>by+.14,top_c,0);W=np.zeros((len(v),len(names)));W[:,names.index('Hat')]=1;p=mk('hat',v,W,uv,t,names,'flat' if CAP else 'hat_'+('straw' if hat[0]=='straw' else 'linen' if hat[0]=='mob' else 'felt'))
            if (p['n']*(p['v']-np.array([cx,by,cz]))).sum()<0: p['i']=p['i'].reshape(-1,3)[:,::-1].reshape(-1);p['n']=-p['n']
            if hat[0] in('top','bowler','wide','straw'): # the ribbon
                yb=[(1.055*rx*q,.055*rx),(1.06*rx*q,.24*rx)];v,uv,t=turned(yb,44,np.array([cx,by+.02,cz+.02]),1,rz/rx);v[:,[0,2]]=v[:,[0,2]]*1.0;W=np.zeros((len(v),len(names)));W[:,names.index('Hat')]=1;z=mk('band',v,W,uv,t,names,'ribbon')
                if (z['n']*(z['v']-np.array([cx,by,cz]))).sum()<0: z['i']=z['i'].reshape(-1,3)[:,::-1].reshape(-1);z['n']=-z['n']
                z['rgb']=RGB(s.get('band','#2a1d18'));P.append(z)
        p['rgb']=RGB(hat[1]);P.append(p)
    if any(p.get('item') in('bodice','dungaree') for p in P): # long sleeves for whoever has only half ones
        f_=[i for i,g in enumerate(b['g']) if g=='body' and abs(b['v'][b['faces'][i]].mean(0)[0])>.42 and HY+.02<b['v'][b['faces'][i]].mean(0)[1]<J['UpperArmR'][1]+.1]
        z=part('sleeve',b['v'],[b['faces'][i] for i in f_],[b['fuv'][i] for i in f_],b['uv'],full(np.stack([b['W'][q] for q in sorted(b['W'])],1),sorted(b['W'])),names,'sleeve');z=clip(z,z['v'][:,1]-HY-.10)
        y=z['v'][:,1];k=np.clip((y-HY-.1)/.12,0,1);el=J['LowerArmR'][1];z['v']=z['v']+z['n']*(.022+.045*k+.018*np.sin(y*19+z['v'][:,2]*9)*k-.05*np.clip((y-el-(.5 if s['wear'][0][0]!='dungaree' else .22))/.2,0,1))[:,None];z['rgb']=RGB(s['wear'][1][1]) if s['wear'][1][0]=='bodice' else RGB(s.get('shirt','#cfc6b4'));P.append(z)
    solid={'sleeve','suit','robe','waist','dungaree','jumper','wool','tunic','breeches','skirt','bodice','costume','boots','ladyboots','vboots','head','eyes','hat','band'}
    late=[p for p in P if p['name'] in('hat','band')];base=[p for p in P if p['name'] not in('hat','band')];C.shade(base,solid,rays=48);
    for p in base: # what another garment hides on one person is open on the next
        if p.get('item') in('jumper','tunic'): p['ao']=np.maximum(p['ao'],.75*np.clip((J['Hips'][1]+.7-p['v'][:,1])/.25,0,1))
        if p.get('item') in('skirt','breeches','wool','boots','ladyboots','vboots'): p['ao']=np.maximum(p['ao'],.72 if p['item']!='skirt' else .5+.4*np.clip((p['v'][:,1]-J['Hips'][1]+.4)/.4,0,1))
    for o in s.get('over',[]):
        if o[0]=='cloak':
            for p in C.cloak(b,J,part,names,top,hem=o[2] if len(o)>2 else 1.15,seed=int(r.integers(99))): p['rgb']=RGB(o[1]) if p['name']=='cloak' else dark(RGB(o[1]),.6) if p['name']=='lining' else (.75,.55,.28);P.append(p)
        under=next((p for p in P if p.get('item') in('skirt','robe','dungaree','costume')),top)
        if o[0]=='apron' and under.get('item') not in('skirt','robe'):
            hp=J['Hips'][1];nx,ny=25,41;Y=np.linspace(hp+1.05,J['ShinR'][1]-.05,ny);X=np.linspace(-1,1,nx);al=np.concatenate([p['v'] for p in P if p.get('item') and p['item'] not in('boots','vboots')]);al=al[np.abs(al[:,0])<.62];al=al[al[:,2]<.12];Z=np.zeros((ny,nx));V=[]
            for a,y in enumerate(Y):
                wd=.30 if y>hp+.38 else .30+.26*min(1,(hp+.38-y)/.18)
                for c_,x in enumerate(X*wd): q=al[(np.abs(al[:,1]-y)<.11)&(np.abs(al[:,0]-x)<.10)];Z[a,c_]=q[:,2].min() if len(q) else np.nan
            for a in range(ny):
                r_=Z[a];g_=~np.isnan(r_);Z[a]=np.interp(X,X[g_],r_[g_]) if g_.any() else Z[a-1]
                if Y[a]<hp-.1: Z[a]=np.minimum(Z[a],Z[a][[5,-6]].min()+.06*np.abs(X)) # hangs across the gap between the legs
            Z=cv2.GaussianBlur(Z.astype(np.float32),(0,0),1.6)-.10
            for a,y in enumerate(Y):
                wd=.30 if y>hp+.38 else .30+.26*min(1,(hp+.38-y)/.18)
                for c_,x in enumerate(X*wd): V.append([x,y,Z[a,c_]+.02*np.sin(x*17+y)*np.clip((hp-y)/1,0,1)])
            V=np.array(V);t=[];uv=np.array([[c_/(nx-1),a/(ny-1)] for a in range(ny) for c_ in range(nx)])
            for a in range(ny-1):
                for c_ in range(nx-1): q=a*nx+c_;t+=[[q,q+nx,q+1],[q+1,q+nx,q+nx+1]]
            W=np.zeros((len(V),len(names)));kc=np.clip((V[:,1]-hp-.3)/.6,0,1);kd=np.clip((hp+.1-V[:,1])/.7,0,.92);W[:,names.index('Hips')]=1-kc-kd;W[:,names.index('Chest')]=kc;rt=np.clip(V[:,0]*np.sign(J['ThighR'][0])/.36+.5,0,1);W[:,names.index('ThighR')]+=kd*rt;W[:,names.index('ThighL')]+=kd*(1-rt)
            p=mk('apron',V,W,uv,np.array(t),names,'bib')
            if p['n'][:,2].mean()>0: p['i']=p['i'].reshape(-1,3)[:,::-1].reshape(-1);p['n']=-p['n']
            p['ao']=np.ones(len(V));p['rgb']=RGB(o[1]);P.append(p);continue
        if o[0]=='apron':
            v=under['v'];y=v[:,1];hp=J['Hips'][1];wd=.36+.20*np.clip((hp+.3-y)/2,0,1);d=np.minimum.reduce([-under['n'][:,2]+.15,(wd-np.abs(v[:,0]))*2,(hp+.40-y)*2,(y-1.0-.10*(v[:,0]/.5)**2)*2]);p=shell(under,'apron','apron',d,lambda v:.060+.05*np.clip((v[:,1]-hp+.05)/.2,0,1),names);p['rgb']=RGB(o[1]);P.append(p)
        al=np.concatenate([p['v'] for p in P if p.get('item') and p['item'] not in('boots','vboots','ladyboots')]+[p['v'] for p in P if p['name'] in('sleeve','apron','bib')])
        ci,an_=names.index('Chest'),(J['UpperArmR'][0]>0)
        if o[0]=='shawl':
            sw,fr_,(ha_,hy_)=EX.shawl(J,al,NK,r);o_=np.argsort(ha_)
            for k_,p in enumerate(P): # what lies well under the shawl is left out: it can never show, or poke through
                if p.get('item') in('robe','skirt') or p['name'] in('head','hands','eyes') or not(p.get('item') or p['name']=='sleeve'): continue
                m_=mid(p);h_=np.interp(np.arctan2(m_[:,0],-m_[:,2]),ha_[o_],hy_[o_],period=2*np.pi);gone=(m_[:,1]>h_+.30)&~((m_[:,1]>J['UpperArmR'][1]+.10)&(np.abs(m_[:,0])<.36))
                it_=p.get('item');q_=keep(p,~gone);p.clear();p.update(q_)
            for nm,(v,uv,t) in zip(('shawl','fringe'),(sw,fr_)):
                W=np.zeros((len(v),len(names)));k=np.clip((np.abs(v[:,0])-.55)/.4,0,1)*np.clip((J['UpperArmR'][1]+.05-v[:,1])/.4,0,1)*.6;R=(v[:,0]>0)==an_;W[:,ci]=1-k;W[:,names.index('UpperArmR')]=k*R;W[:,names.index('UpperArmL')]=k*~R
                p=mk(nm,v,W,uv,t,names,'flat');p['ao']=np.ones(len(p['v']));p['rgb']=RGB(o[1]);P.append(p)
        if o[0]=='scarf':
            nk=sv[(np.abs(sv[:,1]-NK-.02)<.07)&(np.abs(sv[:,0])<.4)];v,uv,t=EX.scarf(dict(y=NK-.02,z=(nk[:,2].min()+nk[:,2].max())/2,rx=np.abs(nk[:,0]).max(),rz=(nk[:,2].max()-nk[:,2].min())/2),al,r)
            W=np.zeros((len(v),len(names)));k=np.clip((v[:,1]-NK+.25)/.25,0,1)*.5;W[:,names.index('Neck')]=k;W[:,ci]=1-k;p=mk('scarf',v,W,uv,t,names,'flat');p['ao']=np.ones(len(p['v']));p['rgb']=RGB(o[1]);P.append(p)
    new=[p for p in P if p['name'] in('hat','band','cloak','lining','clasp','scarf')]
    if new: C.shade(new,{p['name'] for p in new},rays=48)
    for p in P:
        if p['name'] in('shawl','apron'): p['ao']=np.clip(p['ao']*.6+.4,0,1)
    for p in P:
        k=p['mat']
        if p.get('item'): garment(p,p['item'],J)
        elif p['name']=='head': skin(p,k,sheet,J,box,st,int(r.integers(1e6)))
        elif p['name']=='hands': skin(p,k,sheet,J)
        elif p['name']=='eyes':
            if k not in PAGES: q=C.page(p,p['ao'][:,None],512)[0];ey=cv2.resize(read(TX+f"eye_{s['eye']}.jpg")[...,:3],(512,512)).astype(np.float32);PAGES[k]=used(p,dict(color=np.clip(ey*.9,0,255)*(.35+.65*np.clip(q*1.2,0,1)),normal=np.full((512,512,3),(255,127.5,127.5),np.float32),rough=np.full((512,512),24,np.float32)))
        elif 'pic' in p: hairpage(p,k,p['pic'])
        elif k in('hat_felt','cloak','lining','ribbon'): plain(p,k,'cloth',6 if k!='hat_felt' else 14,N if k in('cloak','lining') else 512)
        elif k=='hat_straw': plain(p,k,'wild_jute',5,rough=200)
        elif k=='hood': plain(p,k,'wild_canvas',7)
        elif k=='bib': plain(p,k,'cloth',5,rough=140)
        elif k=='sleeve': plain(p,k,'wild_canvas',10,N)
        elif k in('apron','hat_linen','shawl','scarf'): plain(p,k,{'shawl':'wild_canvas','scarf':'wild_canvas'}.get(k,'cloth'),{'shawl':5,'scarf':6}.get(k,8),N if k=='shawl' else 512)
        elif k=='clasp': PAGES.setdefault(k,dict(color=np.full((64,64,3),200,np.float32),normal=np.full((64,64,3),(255,127.5,127.5),np.float32),rough=np.full((64,64),92,np.float32),metal=235))
    P2=[]
    ties=['#5a2026','#22382c','#2a2f4a','#4a3a20','#3a2338']
    for p in P:
        it=p.get('item');sh=RGB(s.get('shirt','#cfc6b4'))
        if it=='suit': P2+=split(p,[('tie',RGB(s.get('tie',ties[int(r.integers(5))])),lambda u,v:(u>.742)&(v>.21)&(v<.5615)),('shirt',sh,lambda u,v:(u>.742)&(v<=.21))]);P2[-1]['rgb']=tuple(x*.72 for x in P2[-1]['rgb'])
        elif it=='waist': P2+=split(p,[('shirt',sh,SHIRTS),('trousers',RGB(s.get('trousers','#4c463e')),lambda u,v:(u<.60)&(v>.56))])
        elif it=='dungaree': P2+=split(p,[('shirt',sh,lambda u,v:(u>.33)&(u<.67)&(v<.335))])
        else: P2.append(p)
    P=[p for p in P2 if len(p['i'])]
    return P,skeleton(J)
def save(s,path=None):
    P,Q=person(s);M={}
    for p in P: # the tint is folded into a copy here (our own renderer); the game sets it on the piece
        q=PAGES[p['mat']];n=p['mat']+'|'+p['name']
        if p['rgb']: c=q['color'].copy();c[...,:3]*=np.float32(p['rgb'][::-1])/.62*1.0;M[n]={**q,'color':np.clip(c,0,255)}
        else: M[n]=q
        p['mat0'],p['mat']=p['mat'],n
    glb(path or f"{OUT}/{s['id']}.glb",P,M,Q,PAR);return P,Q
if __name__=='__main__':
    from folk import FOLK
    want=sys.argv[1:] or list(FOLK)
    for i in want: save({**FOLK[i],'id':i})
