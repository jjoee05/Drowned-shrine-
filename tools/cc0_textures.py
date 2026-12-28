# How assets/textures was made. Needs blobless clones of github.com/zuujis-cc0/polyhaven-textures-* in /tmp/cc0 (CC0 photographs from Poly Haven). Owner: inside.
# photo → neutral surface: colour becomes a multiplier round a light grey so that every piece keeps its own colour; normal (GL) and roughness as they are
import subprocess,glob,os,cv2,numpy as np
OUT='/home/claude/drowned-shrine-/assets/textures/';os.makedirs(OUT,exist_ok=True)
#  material: source, studs a tile, size, keep hue, contrast, mean, roughness shift
T={'wood':('kitchen_wood',4,1024,.35,.62,.76,0),'planks':('weathered_planks',6,1024,.35,1.0,.74,0),'metal':('green_metal_rust',4,512,.1,.9,.82,-.12),'iron':('rust_coarse_01',4,512,.15,.55,.74,0),
'brick':('brick_wall_006',7,1024,.3,.9,.72,0),'slate':('rock_surface',6,1024,.4,1.1,.76,0),'stone':('worn_rock_natural_01',7,1024,.35,.9,.76,0),'rock':('rock_face_03',9,1024,.4,.9,.74,0),'basalt':('dark_rock',9,512,.3,.5,.74,0),
'sandstone':('sandstone_cracks',7,512,.4,.9,.76,0),'shingles':('roof_slates_02',7,1024,.35,.85,.74,0),'plaster':('clay_plaster',8,1024,.35,1.2,.82,0),'concrete':('white_plaster_rough_01',7,512,.3,.8,.78,0),
'cloth':('rough_linen',1.6,512,.1,1.0,.82,0),'leather':('brown_leather',2.4,512,.3,1.1,.78,0),'cobbles':('cobblestone_05',9,1024,.35,.85,.74,0),'grass':('forrest_ground_01',8,1024,.2,.8,.76,0),'ground':('brown_mud_leaves_01',8,512,.2,.8,.76,0)}
idx={}
for d in glob.glob('/tmp/cc0/polyhaven-textures-*'):
    for l in subprocess.run(['git','-C',d,'ls-tree','-r','--name-only','HEAD'],capture_output=True,text=True).stdout.split('\n'):
        if '/1k/' in l: idx[os.path.basename(l)[:-4]]=(d,l)
def get(n,k,fl=1):
    q=[x for x in idx if x.startswith(n+'_'+k) and x.endswith('_1k')]
    if not q: print('missing',n,k); return None
    d,l=idx[q[0]]; return cv2.imdecode(np.frombuffer(subprocess.run(['git','-C',d,'show','HEAD:'+l],capture_output=True).stdout,np.uint8),fl)
cred=[];tot=0
for m,(src,studs,n,hue,con,mean,rs) in T.items():
    c=get(src,'diff');c=c if c is not None else (get(src,'col') if get(src,'col') is not None else get(src,'albedo'))
    if c is None: continue
    c=(c.astype(np.float32)/255)**2.2
    # take out blotches larger than a third of the tile, or they show as a repeat
    sm=cv2.resize(c,(64,64),interpolation=cv2.INTER_AREA);sm=cv2.GaussianBlur(np.tile(sm,(3,3,1)),(0,0),11)[64:128,64:128];lo=cv2.resize(sm,(c.shape[1],c.shape[0]),interpolation=cv2.INTER_CUBIC)
    q=c/np.maximum(lo*.6+c.mean((0,1))*.4,1e-3); g=q@np.float32([.07,.72,.21]); q=g[...,None]+(q-g[...,None])*hue
    q=np.clip(q,.02,9)**con; q*=(mean**2.2)/q.mean(); q=np.where(q>.75,.75+.25*(1-np.exp(-(q-.75)/.25)),q)
    r=get(src,'rough',0);nm=get(src,'nor_gl')
    if m=='wood': # the grain runs along U, as in art/lib/uv.mjs; a turned normal map turns its x and y too
        q=np.rot90(q);r=np.rot90(r).copy();nm=np.rot90(nm).copy();x,y=nm[...,2].copy(),nm[...,1].copy();nm[...,2],nm[...,1]=255-y,x
    def save(k,a,s,ql):
        global tot
        a=cv2.resize(a,(s,s),interpolation=cv2.INTER_AREA);p=f'{OUT}{m}_{k}.jpg';cv2.imwrite(p,a,[1,ql]);tot+=os.path.getsize(p)
    save('c',np.ascontiguousarray((np.clip(q,0,1)**(1/2.2)*255+.5).astype(np.uint8)),n,90);save('n',nm,n,92)
    save('r',np.clip(r.astype(np.float32)+rs*255,20,255).astype(np.uint8),512,88)
    cred.append(f'assets/textures/{m}_*.jpg | https://polyhaven.com/a/{src} (copy: github.com/zuujis-cc0) | CC0, recoloured to a neutral multiplier')
open('/home/claude/drowned-shrine-/assets/CREDITS.md','w').write('\n'.join(['# Where outside files come from','file | where from | licence','---|---|---']+cred)+'\n')
print(len(cred),'sets',round(tot/1e6,1),'MB')
