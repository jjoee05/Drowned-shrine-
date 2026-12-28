# The photo sheets of the ground and the growing things: assets/textures/wild_<sheet>_c|n|r.jpg. Owner: ground chat. Run tools/scans/fetch.sh first.
#   python3 tools/scans/sheets.py [out folder]
# These are REAL colours, not grey multipliers: a piece with a `skin` is drawn in the photograph's own colour. Every map is OpenGL (Y up), as Roblox wants.
import cv2,glob,json,os,sys,numpy as np
OUT=(sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/textures'))+'/'
S='/tmp/src/'
def one(m,res,*keys):
    for k in keys:
        f=glob.glob(f'{S}{m}/{res}/**/*_{k}*.jpg',recursive=True)
        if f: return cv2.imread(sorted(f)[0]).astype(np.float32)/255
def maps(m,res='1k'):
    c=one(m,res,'diff','diffuse');n=one(m,res,'nor_gl');a=one(m,res,'arm')
    ao=a[...,2] if a is not None else (one(m,res,'ao')[...,0] if one(m,res,'ao') is not None else np.ones(c.shape[:2],np.float32))
    r=one(m,res,'rough')[...,0] if one(m,res,'rough') is not None else a[...,1]
    return c*(.35+.65*ao[...,None]),n,r,ao
def hexc(h): return np.float32([int(h[i:i+2],16)/255 for i in(5,3,1)])
def grade(c,mul=1,sat=1,tint='#ffffff',gamma=1):
    g=(c@np.float32([.11,.59,.30]))[...,None];return np.clip(((g+(c-g)*sat)**gamma)*mul*hexc(tint),0,1)
def ramp(c,cols,con=1.5): # a leaf's veins and blotches kept, its colour changed: dark, middle, light
    g=c@np.float32([.11,.59,.30]);lo,hi=np.percentile(g,[4,96]);t=np.clip((g-lo)/(hi-lo+1e-4),0,1)
    big=cv2.GaussianBlur(t,(0,0),t.shape[1]/9);t=np.clip(big+(t-big)*con,0,1)[...,None]
    a,b,d=[hexc(h) for h in cols];return np.where(t<.5,a+(b-a)*t*2,b+(d-b)*(t*2-1))
class Sheet:
    def __init__(s,n=1024): s.c=np.zeros((n,n,3),np.float32);s.n=np.tile(np.float32([1,.5,.5]),(n,n,1));s.r=np.ones((n,n),np.float32)*.8
    def put(s,x,y,w,h,c,n,r):
        f=lambda a:cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA);s.c[y:y+h,x:x+w]=f(c);s.n[y:y+h,x:x+w]=f(n);s.r[y:y+h,x:x+w]=f(r)
    def save(s,name,q=91):
        cv2.imwrite(f'{OUT}wild_{name}_c.jpg',(np.clip(s.c,0,1)*255+.5).astype(np.uint8),[1,q])
        v=s.n*2-1;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-4);cv2.imwrite(f'{OUT}wild_{name}_n.jpg',((v*.5+.5)*255+.5).astype(np.uint8),[1,q])
        cv2.imwrite(f'{OUT}wild_{name}_r.jpg',cv2.resize((np.clip(s.r,.05,1)*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA),[1,86])
def crop(M,b): h=M[0].shape[0]/1000;x0,y0,x1,y1=[int(v*h) for v in b];return [a[y0:y1,x0:x1] for a in M]
# ── floors: whole tiling photographs ──
for n,src,g in(('moss','forest_leaves_02',dict(mul=.62,sat=.72,tint='#f2f4e4',gamma=1.12)),('leaf','forest_leaves_03',dict(mul=1.05,sat=.95)),('mud','mud_forest',dict(mul=1.3,sat=.72,tint='#f6f4ec')),('road','forest_ground_04',dict(mul=.7,sat=.85,tint='#fbf0e2',gamma=1.1)),
  ('oak','bark_brown_02',dict(mul=.78,sat=.85)),('pine','pine_bark',dict(mul=.72,sat=.8))):
    if not glob.glob(S+src+'/1k'): print('missing',src);continue
    c,nn,r,ao=maps(src);k=Sheet()
    if n not in('oak','pine'): # a blotch bigger than a third of the tile would show as a repeat: evened out by half
        lo=cv2.resize(cv2.GaussianBlur(np.tile(cv2.resize(c,(64,64),interpolation=cv2.INTER_AREA),(3,3,1)),(0,0),9)[64:128,64:128],(1024,1024),interpolation=cv2.INTER_CUBIC);c=c*(.45+.55*c.mean((0,1))/np.maximum(lo,1e-3))
    c=np.clip(c,0,1);k.put(0,0,1024,1024,grade(c,**g),nn,r*(.8 if n=='mud' else 1));k.save(n,90)
# ── the leaf sheet: fallen leaves (top half), fern, grass, moss, bark of twigs (bottom half). Cells are listed in art/scans/leafsheet.json as [x,y,w,h] of 1024 ──
k=Sheet();A=maps('shrub_01','2k');W=maps('weed_plant_02','2k');cell={}
B=(440,10,695,365);D=(195,415,475,775);E=(705,390,935,715);F=(10,595,255,905)
def leaf(name,i,M,b,cols=None,rough=0,**g):
    c,n,r,ao=crop(M,b);x,y=i%4*256,i//4*256
    if cols: c=ramp(c,cols)*(.55+.45*ao[...,None])
    k.put(x,y,256,256,grade(c,**g),n,np.clip(r+rough,.1,1));cell[name]=[x,y,256,256]
leaf('tan',0,A,D,('#3a2616','#86603a','#c39d6c'));leaf('russet',1,A,B,('#2c140b','#7a3d1e','#ad6a38'));leaf('dark',2,A,E,('#120c08','#33241a','#574231'),-.3);leaf('ochre',3,A,F,None,0,mul=.85,sat=.8,tint='#ffe2b4')
leaf('rust',4,W,(0,115,255,582),None,0,mul=1,sat=.85);leaf('brown',5,A,D,('#24160d','#5d4028','#92703f'));leaf('green',6,A,B,None,0,mul=.72,sat=.8);leaf('pale',7,A,F,('#5a4a36','#9c8460','#cdb88c'))
FE=maps('fern_02','2k')
for i,(n,b) in enumerate((('fern_a',(80,110,230,860)),('fern_b',(500,510,620,900)))): c,nn,r,_=crop(FE,b);k.put(i*128,512,128,512,grade(c,mul=1.05,sat=.8),nn,r);cell[n]=[i*128,512,128,512]
G=maps('grass_medium_02','2k')
def straight(b,flip=False): # a photographed blade pulled straight and filled to its edges, so that a plain strip of mesh can wear it
    c,nn,r,_=crop(G,b);m=c.max(2)>.12;R=[]
    for y in range(c.shape[0]):
        xs=np.flatnonzero(m[y])
        if len(xs)<5: continue
        run=np.split(xs,np.flatnonzero(np.diff(xs)>2)+1);xs=max(run,key=len);a,z=xs[0]+1,max(xs[0]+3,xs[-1]-1);t=np.linspace(a,z,48).astype(np.float32)[None];q=np.full_like(t,y);R.append([cv2.remap(v,t,q,cv2.INTER_LINEAR) for v in(c,nn,r)])
    return [np.concatenate([q[i] for q in R]) for i in range(3)]
for i,(n,b,g) in enumerate((('blade_a',(905,190,965,900),dict(mul=.42,sat=1.15,tint='#eef4d8')),('blade_b',(140,280,185,790),dict(mul=.38,sat=1.2,tint='#eef4d8')),('blade_c',(355,260,410,700),dict(mul=.36,sat=1.1,tint='#eef4d8')),('blade_dry',(795,265,850,600),dict(mul=.40,sat=1.0,tint='#fff0d8')),('blade_dead',(460,360,500,740),dict(mul=.34,sat=.95)))):
    c,nn,r=straight(b);k.put(256+i*48,512,48,512,grade(c,**g),nn,r);cell[n]=[256+i*48,512,48,512]
T=maps('dry_branches_medium_01');c,nn,r,_=crop(T,(270,30,345,980));k.put(496,512,64,512,grade(c,mul=1,sat=1.1),nn,r);cell['twig']=[496,512,64,512]
c,nn,r,_=crop(T,(560,30,630,980));k.put(560,512,64,512,grade(c,mul=1.1,sat=1.1),nn,r);cell['twig_b']=[560,512,64,512]
# moss seen from above: eleven hundred photographed sprigs laid over one another, lowest darkest; wraps round, so it tiles
mc=one('moss_01','2k','diff');mn=one('moss_01','2k','nor_gl');h=mc.shape[0]/1000;rg=np.random.default_rng(5);N=384;mo=np.full((N,N,3),.03,np.float32);mm=np.tile(np.float32([1,.5,.5]),(N,N,1));mh=np.zeros((N,N),np.float32)
spr=[(50,80,170,260),(640,140,780,330),(830,160,930,330),(40,630,190,840),(250,640,410,900),(470,610,610,890),(720,640,880,880)]
for i in range(1100):
    t=i/1100;b=spr[rg.integers(len(spr))];x0,y0,x1,y1=[int(v*h) for v in b];s=mc[y0:y1,x0:x1];an=rg.uniform(0,360);sc=rg.uniform(46,74)/(y1-y0);w=80;m=cv2.getRotationMatrix2D(((x1-x0)/2,(y1-y0)/2),an,sc);m[:,2]+=w/2-np.float32([(x1-x0)/2,(y1-y0)/2])
    p=cv2.warpAffine(s,m,(w,w),flags=cv2.INTER_AREA);a=np.clip((p.max(2)-.10)/.08,0,1)[...,None];ys=(np.arange(w)+rg.integers(N))%N;xs=(np.arange(w)+rg.integers(N))%N;ix=np.ix_(ys,xs)
    lit=.22+.95*t**1.4;mo[ix]=mo[ix]*(1-a)+p*lit*rg.uniform(.85,1.15)*a;mh[ix]=mh[ix]*(1-a[...,0])+(t+.3*p.max(2))*a[...,0]
gx=np.roll(mh,-1,1)-np.roll(mh,1,1);gy=np.roll(mh,-1,0)-np.roll(mh,1,0);v=np.dstack([np.ones_like(gx),gy*1.6,-gx*1.6]);v/=np.linalg.norm(v,axis=2,keepdims=True)
k.put(640,512,384,384,grade(mo,mul=.86,sat=.62,tint='#f4f6e2'),v*.5+.5,np.full((N,N),.95,np.float32));cell['moss']=[640,512,384,384]
P=maps('periwinkle_plant','2k');c,nn,r,ao=crop(P,(145,430,300,700));k.put(640,896,128,128,grade(ramp(c,('#2b1c12','#6d4a2c','#a67f4e')),mul=1),nn,r);cell['small']=[640,896,128,128]
for n_ in('tan','russet','dark','ochre','rust','brown','green','pale'): # the leaves were scanned waxy: as they were, lamplight made foil of them
    x_,y_,w_,h_=[int(v) for v in cell[n_]];k.r[y_:y_+h_,x_:x_+w_]=.46+.5*k.r[y_:y_+h_,x_:x_+w_]
k.save('leaves',92);json.dump(cell,open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../art/scans/leafsheet.json'),'w'))
# ── stones, and wood ──
for n,m,g in(('stone','rock_moss_set_02',dict(mul=.95,sat=.9)),('boulder','mossy_rock',dict(mul=.85,sat=.75))): c,nn,r,ao=maps(m);k=Sheet();k.put(0,0,1024,1024,grade(c,**g),nn,r);k.save(n)
k=Sheet()
for i,(m,g) in enumerate((('root_cluster_01',dict(mul=.8,sat=.75)),('tree_stump_01',dict(mul=.85,sat=.85)),('dry_branches_medium_01',dict(mul=1,sat=1)),('bark_debris_01',dict(mul=.8,sat=.8)))): c,nn,r,ao=maps(m);k.put(i%2*512,i//2*512,512,512,grade(c,**g),nn,r)
k.save('wood')
# ── the true height of each floor, 256 x 256 bytes, so that art/models/_wild.mjs can raise the ground where the photograph says it is raised ──
for n,src in(('moss','forest_leaves_02'),('leaf','forest_leaves_03'),('mud','mud_forest'),('road','forest_ground_04')):
    d=one(src,'1k','disp')[...,0];d=cv2.resize(d,(256,256),interpolation=cv2.INTER_AREA);lo,hi=np.percentile(d,[1,99]);(np.clip((d-lo)/(hi-lo),0,1)*255).astype(np.uint8).tofile(os.path.join(os.path.dirname(os.path.abspath(__file__)),f'../../art/scans/height_{n}.bin'))
