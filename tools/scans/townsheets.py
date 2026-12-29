# The photo sheets of the TOWN: assets/textures/town_<sheet>_c|n|r.jpg, and the true height and the stone-by-stone map of each, art/scans/height_town_<sheet>.bin and label_town_<sheet>.bin (256 x 256 bytes).
# Owner: ground chat (the street, from 28 Dec 20:19). tools/scans/fetch.sh first, then: python3 tools/scans/townsheets.py [out folder]
# Real colours, the scan's own shade baked in, OpenGL normals, CC0 (Poly Haven). LOOK AT EVERY SHEET FULL SIZE for printed marks before an upload.
import os,cv2,numpy as np
from scipy import ndimage as nd
HERE=os.path.dirname(os.path.abspath(__file__))
exec(compile(open(HERE+'/sheets.py').read().split('# ── floors')[0].replace('__file__',repr(HERE+'/sheets.py')),'sheets','exec'))
SC=HERE+'/../../art/scans/'
def even(c,k): # a blotch bigger than a third of the picture shows as a repeat
    lo=cv2.resize(cv2.GaussianBlur(np.tile(cv2.resize(c,(64,64),interpolation=cv2.INTER_AREA),(3,3,1)),(0,0),9)[64:128,64:128],(c.shape[1],c.shape[0]),interpolation=cv2.INTER_CUBIC);return np.clip(c*(1-k+k*c.mean((0,1))/np.maximum(lo,1e-3)),0,1)
def out(n,c,nn,r):
    k=Sheet();k.put(0,0,1024,1024,np.clip(c,0,1),nn,r)
    global OUT
    cv2.imwrite(f'{OUT}town_{n}_c.jpg',(np.clip(k.c,0,1)*255+.5).astype(np.uint8),[1,90]);v=k.n*2-1;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-4);cv2.imwrite(f'{OUT}town_{n}_n.jpg',((v*.5+.5)*255+.5).astype(np.uint8),[1,90]);cv2.imwrite(f'{OUT}town_{n}_r.jpg',cv2.resize((np.clip(k.r,.05,1)*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA),[1,86])
def height(n,src,flat=0): # flat: how much of the slow rise and fall to take out, so that the stones stand level with one another
    d=one(src,'1k','disp')[...,0];d=cv2.resize(d,(256,256),interpolation=cv2.INTER_AREA)
    if flat: b=cv2.GaussianBlur(np.tile(d,(3,3)),(0,0),16)[256:512,256:512];d=d-b*flat
    lo,hi=np.percentile(d,[1,99]);d=np.clip((d-lo)/(hi-lo),0,1);(d*255).astype(np.uint8).tofile(SC+f'height_town_{n}.bin');return d
def labels(n,c): # which stone each point belongs to, 0 = joint: stones are bright, the mossy joints between them dark. Wraps round
    g=cv2.resize(c@np.float32([.11,.59,.30])-.35*np.clip(c[...,1]-c[...,2],0,1),(256,256),interpolation=cv2.INTER_AREA);t=np.tile(g,(3,3));f=cv2.GaussianBlur(t,(0,0),1.3);m=f>cv2.GaussianBlur(t,(0,0),13)*.86;m=nd.binary_fill_holes(nd.binary_opening(m,iterations=2))
    e=cv2.GaussianBlur(nd.distance_transform_edt(m).astype(np.float32),(0,0),1.6);pk=(nd.maximum_filter(e,17)==e)&(e>3);mk,_=nd.label(nd.binary_dilation(pk,iterations=2));_,ij=nd.distance_transform_edt(mk==0,return_indices=True);w=np.where(m,mk[ij[0],ij[1]],0);c=w[256:512,256:512];par={}
    def f_(a):
        while par.get(a,a)!=a:a=par[a]
        return a
    for a,b in list(zip(c[:,0],w[256:512,512]))+list(zip(c[0],w[512,256:512])): # the same stone met on both sides of the picture's edge has one number
        if a and b and f_(int(a))!=f_(int(b)): par[f_(int(b))]=f_(int(a))
    u=np.vectorize(f_)(c);ids={v:i%250+1 for i,v in enumerate(sorted(set(u.ravel())-{0}))};o=np.vectorize(lambda v:ids.get(v,0))(u).astype(np.uint8);o.tofile(SC+f'label_town_{n}.bin');print(n,len(ids),'stones, joints',round((o==0).mean(),2))
# the lane: mossy setts, wet after rain: darker, and smooth where water lies between them
c,n,r,ao=maps('cobblestone_floor_04');d=height('cobble','cobblestone_floor_04',.85);labels('cobble',c);D=cv2.resize(d,(1024,1024),interpolation=cv2.INTER_CUBIC);
def lake(seed,cells=5): # soft noise that wraps: where the rain has stood longest
    g=np.random.default_rng(seed).random((cells,cells)).astype(np.float32);return cv2.resize(np.tile(g,(3,3)),(3072,3072),interpolation=cv2.INTER_CUBIC)[1024:2048,1024:2048]
W=np.clip((.445+.30*(lake(4)-.5)+.12*(lake(9,17)-.5)-D)/.16,0,1);W=cv2.GaussianBlur(W,(0,0),1.5)[...,None] # 1 = under water: black, flat and shining. The crowns of the stones are only damp
flatn=np.float32([1,.5,.5]);n=n*(1-W*.88)+flatn*W*.88;c=grade(even(c,.5),mul=.72,sat=.72,tint='#f2f1ee',gamma=1.12)*(1-W*.55);damp=np.clip((lake(21,3)-.45)*2.2,0,1)
out('cobble',c,n,np.clip(r*(.72+.26*D)-.22*damp,.34,.92)*(1-W[...,0])+.07*W[...,0])
for nm,src,g in(('lime','white_rough_plaster',dict(mul=.92,sat=.8,tint='#fff2dc',gamma=1.1)),('ochre','rough_plaster_broken',dict(mul=1.22,sat=.55,tint='#fff8f0')),('worn','damaged_plaster',dict(mul=1.12,sat=.7,tint='#fff6ea'))): c,n,r,ao=maps(src);height(nm,src);out(nm,grade(even(c,.35),**g),n,r)
c,n,r,ao=maps('mixed_brick_wall');d=height('brick','mixed_brick_wall',.7);g=c.max(2);w=np.clip((cv2.GaussianBlur(g,(0,0),2)-.55)/.12,0,1)[...,None];c=c*(1-w*.55);out('brick',grade(even(c,.4),mul=.9,sat=.8),n,r)
c,n,r,ao=maps('castle_brick_01');d=height('stone','castle_brick_01',.7);out('stone',grade(even(c,.4),mul=.8,sat=.42,tint='#f6f3ee'),n,r)
c,n,r,ao=maps('roof_slates_02');out('roof',grade(even(c,.45),mul=1.15,sat=.45),n,r) # for roofs too far off or too odd to be laid tile by tile
# cut stone with no joints in it: eight faces, 512 x 256 each. Upper four: the chiselled fronts of old sandstone blocks; lower four: paving worn flat by feet. All one grey, so that they can stand in one wall
k=Sheet();A=maps('old_sandstone_02');P=maps('stone_pavers');q=lambda M,b:crop(M[:3],[v*1000 for v in b])
GR=dict(sat=.22,tint='#f3f0ea')
def face(M,b,mul):
    c,n,r=q(M,b);g=(c@np.float32([.11,.59,.30]));lo=cv2.GaussianBlur(g,(0,0),45)[...,None];return grade(c*(.45+.55*g.mean()/np.maximum(lo,.05)),mul=mul/max(g.mean(),.05),**GR),n,r
for i,b in enumerate(((.245,.215,.745,.385),(.13,.415,.63,.585),(.35,.625,.85,.775),(.36,.03,.78,.18))): c,n,r=face(A,b,.33);k.put(i%2*512,i//2*256,512,256,c,n,np.clip(r*.95,.45,1))
for i,b in enumerate(((.135,.02,.44,.235),(.47,.02,.775,.235),(.13,.53,.42,.735),(.30,.27,.60,.48))): c,n,r=face(P,b,.36);k.put(i%2*512,512+i//2*256,512,256,c,n,np.clip(r*.62,.28,.85))
out('slab',k.c,k.n,k.r)
# old paint: the photograph of painted boards with its blue taken out, so that the shop's own colour can go on; where the paint has gone the wood stays brown
c,n,r,ao=maps('blue_painted_planks');hsv=cv2.cvtColor(np.clip(c,0,1).astype(np.float32),cv2.COLOR_BGR2HSV);bare=1-np.clip((hsv[...,1]-.10)/.12,0,1)*((hsv[...,0]>150)&(hsv[...,0]<260));bare=cv2.GaussianBlur(bare.astype(np.float32),(0,0),1.2)[...,None];g=(c@np.float32([.11,.59,.30]))[...,None];lo=cv2.GaussianBlur(g[...,0],(0,0),14)[...,None];g=np.clip(g/np.maximum(lo,.05),.3,1.5)*.66;bare=bare*np.clip((cv2.GaussianBlur(bare[...,0],(0,0),7)[...,None]-.55)*2.2,0,.7);c=np.clip(g*(1-bare)+np.clip(g*.5,0,1)*np.float32([.6,.8,1])*bare,0,1);c,r=np.ascontiguousarray(np.rot90(c)),np.ascontiguousarray(np.rot90(r));n=np.rot90(n).copy();x,y=n[...,2].copy(),n[...,1].copy();n[...,2],n[...,1]=1-y,x;out('paint',c,n,np.clip(r*.8,0,1)) # the grain runs up the picture, as in the other woods
# the two scanned street lamps, side by side
k=Sheet()
for i,m in enumerate(('street_lamp_01','street_lamp_02')):
    d=f'{S}{m}/1k/textures/';fs=os.listdir(d);p=lambda s:[f for f in fs if s in f and 'glass' not in f and 'bulb' not in f][0];c=cv2.imread(d+p('diff')).astype(np.float32)/255;nn=cv2.imread(d+p('nor_gl')).astype(np.float32)/255;a=[f for f in fs if 'arm' in f and 'glass' not in f] or [f for f in fs if 'rough' in f];r=cv2.imread(d+a[0]).astype(np.float32)/255;k.put(i*512,0,512,1024,c*1.6+.012,nn,r[...,1])
out('lamp',k.c,k.n,k.r)
