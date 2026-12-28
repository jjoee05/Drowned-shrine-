# The photo sheets of scanned OBJECTS and of the wood, cloth and rope things are made of: assets/textures/wild_<sheet>_c|n|r.jpg. Owner: old PM chat.
#   tools/scans/fetch.sh first, then: python3 tools/scans/propsheets.py [out folder]
# kit_a, kit_b, kit_c: four objects a sheet, each in its quarter (art/scans/props.json says which). plank, beam, board, jute, canvas, lichen: whole tiling photographs.
# Same rules as tools/scans/sheets.py: real colours, the scan's own shade baked in, OpenGL normals. EVERY sheet is looked at full size for printed marks before it is committed.
import cv2,glob,json,os,sys,numpy as np
OUT=(sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/textures'))+'/'
S='/tmp/src/'
def img(m,*keys,pre=''):
    for k in keys:
        f=[x for x in glob.glob(f'{S}{m}/1k/**/*{pre}*_{k}_1k.jpg',recursive=True)]
        if f: return cv2.imread(sorted(f,key=len)[0])
def maps(m,pre='',cpre=None):
    c=img(m,'diff','albedo',pre=cpre if cpre is not None else pre).astype(np.float32)/255;n=img(m,'nor_gl',pre=pre);a=img(m,'arm',pre=pre)
    n=n.astype(np.float32)/255 if n is not None else np.tile(np.float32([1,.5,.5]),(*c.shape[:2],1))
    a=a.astype(np.float32)/255 if a is not None else np.tile(np.float32([0,.8,1]),(*c.shape[:2],1))  # BGR = metal, rough, ao
    return c*(.4+.6*a[...,2:3]),n,a[...,1]
def grade(c,mul=1,sat=1,tint=(1,1,1),gamma=1):
    g=(c@np.float32([.11,.59,.30]))[...,None];return np.clip(((g+(c-g)*sat)**gamma)*mul*np.float32(tint[::-1]),0,1)
def save(name,c,n,r,q=92):
    cv2.imwrite(f'{OUT}wild_{name}_c.jpg',(np.clip(c,0,1)*255+.5).astype(np.uint8),[1,q])
    v=n*2-1;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-4);cv2.imwrite(f'{OUT}wild_{name}_n.jpg',((v*.5+.5)*255+.5).astype(np.uint8),[1,q])
    cv2.imwrite(f'{OUT}wild_{name}_r.jpg',cv2.resize((np.clip(r,.05,1)*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA),[1,86]);print('wild_'+name)
KIT={'kit_a':[('wooden_crate_01',{},{}),('wine_barrel_01',{},{}),('wooden_bucket_01',{},{}),('stone_fire_pit',{},dict(mul=.8,sat=.8))],
     'kit_b':[('wooden_axe',{},{}),('Lantern_01',dict(pre='brass'),dict(mul=1.15)),('painted_wooden_stool',{},dict(mul=.8,sat=.9,tint=(1,.95,.86))),('brass_pot_01',{},dict(mul=.62,sat=.8,tint=(.9,.84,.74)))],
     'kit_c':[('wicker_basket_01',{},{}),('painted_wooden_bench',{},dict(mul=.95,sat=.85)),('planter_pot_clay',{},dict(mul=.9,sat=.8)),('gothic_statue',{},dict(mul=1.1,sat=.7))]}
for name,rows in KIT.items():
    C=np.zeros((1024,1024,3),np.float32);N=np.tile(np.float32([1,.5,.5]),(1024,1024,1));R=np.ones((1024,1024),np.float32)*.8
    for i,(m,kw,g) in enumerate(rows):
        c,n,r=maps(m,**kw);x,y=i%2*512,i//2*512;f=lambda a:cv2.resize(a,(512,512),interpolation=cv2.INTER_AREA)
        C[y:y+512,x:x+512]=f(grade(c,**g));N[y:y+512,x:x+512]=f(n);R[y:y+512,x:x+512]=f(r)
    save(name,C,N,R)
for name,m,g in(('plank','weathered_planks',dict(mul=1.05,sat=.9)),('beam','rough_wood',dict(mul=.9,sat=.9,tint=(1,.97,.92))),('board','old_planks_02',dict(mul=1,sat=.9)),
  ('jute','hessian_380',dict(mul=.95,sat=.8,tint=(1,.96,.88))),('canvas','rough_linen',dict(mul=1.12,sat=0,tint=(1,.94,.82))),('lichen','lichen_rock',dict(mul=1.25,sat=.7,tint=(1,.98,.92)))):
    c,n,r=maps(m);save(name,grade(c,**g),n,r,90)
# ── THE TOWN'S GROUND (art/models/town_ground.mjs): setts with their real relief, flagstones. Wet lies in the joints: the roughness sheet is low where the stone is low ──
def disp(m):
    f=sorted(glob.glob(f'{S}{m}/1k/**/*_disp_1k.*',recursive=True));d=cv2.imread(f[0],cv2.IMREAD_UNCHANGED).astype(np.float32)
    if d.ndim==3: d=d[...,0]
    lo,hi=np.percentile(d,[3,97]);return np.clip((d-lo)/(hi-lo+1e-6),0,1)
if glob.glob(S+'cobblestone_floor_04/1k'):
    c,n,r=maps('cobblestone_floor_04');h=disp('cobblestone_floor_04');hs=cv2.GaussianBlur(h,(0,0),3)
    wet=1-np.clip((hs-.25)/.4,0,1)                                   # 1 in the joints and the hollows, 0 on the crowns
    c=grade(c,mul=.8,sat=.78,tint=(1,.97,.92))*(1-.38*wet[...,None]) # wet stone is darker
    save('setts',c,n,np.clip(r*(1-.8*wet)+.06,.08,1),90)
    cv2.resize((h*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA).tofile(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../art/scans/relief_setts.bin'))
if glob.glob(S+'rock_surface/1k'):
    c,n,r=maps('rock_surface');save('flag',grade(c,mul=1.25,sat=.45,tint=(1,.97,.9)),n,np.clip(r*.8,.1,1),90)
if glob.glob(S+'rust_coarse_01/1k'):  # old iron: drains, lamp posts, hinges, railings
    c,n,r=maps('rust_coarse_01');save('iron',grade(c,mul=.42,sat=.45,tint=(.95,.97,1)),n,np.clip(r*.75,.15,1),90)
