# The photo sheet of SMALL THINGS: assets/textures/surf_bits_c|n|r|m.jpg, sixteen real materials, 256 x 256 each (art/models/surf_*.mjs, art/lib/bits.mjs). Owner: surfaces chat (29 Dec).
# tools/scans/fetch.sh first, then: python3 tools/scans/surfsheets.py [out folder]. CC0 (Poly Haven). LOOK AT EVERY SHEET FULL SIZE for printed marks before an upload.
import os,cv2,numpy as np,glob
HERE=os.path.dirname(os.path.abspath(__file__))
exec(compile(open(HERE+'/sheets.py').read().split('# ── floors')[0].replace('__file__',repr(HERE+'/sheets.py')),'sheets','exec'))
lum=lambda c:c@np.float32([.11,.59,.30])
def flat(c,k): # the slow light and dark of a whole object taken out, its grain kept
    g=lum(c);lo=cv2.GaussianBlur(g,(0,0),c.shape[1]/5);return c*((1-k)+k*g.mean()/np.maximum(lo,.04))[...,None]
def to(c,mean,sat,con=1): # brought to one brightness; con = how strong its marks stay
    g=lum(c)[...,None];c=g+(c-g)*sat;m=lum(c).mean();return np.clip(mean*(1+(c/max(m,.02)-1)*con),0,1)
def rgh(r,lo,hi): a,b=np.percentile(r,[3,97]);return lo+(hi-lo)*np.clip((r-a)/max(b-a,.02),0,1)
def gob():
    f=lambda k:cv2.imread(glob.glob(f'{S}brass_goblets/1k/**/brass_goblet_02_{k}*',recursive=True)[0]).astype(np.float32)/255
    a=f('arm') if glob.glob(f'{S}brass_goblets/1k/**/brass_goblet_02_arm*',recursive=True) else None;return f('diff'),f('nor_gl'),(a[...,1] if a is not None else f('rough')[...,0]),None
k=Sheet();M=np.zeros((1024,1024),np.float32)
def cell(i,name,src,box,mean,sat,con,ro,fl=.6,metal=0,tint='#ffffff'):
    c,n,r=crop(src[:3],box);x,y=i%4*256,i//4*256;c=to(flat(c,fl),mean,sat,con)*hexc(tint);k.put(x,y,256,256,np.clip(c,0,1),n,rgh(r,*ro));M[y:y+256,x:x+256]=metal*np.clip(1.25-k.r[y:y+256,x:x+256],0,1);print(i,name,[round(float(v),2) for v in k.c[y:y+256,x:x+256].mean((0,1))[::-1]])
pl,ru,gr,lw,wo,ve,th=[maps(n) for n in('metal_plate_02','rusty_metal_04','green_metal_rust','leather_white','poly_wool_herringbone','velour_velvet','thatch_roof_angled')];G=gob();P=maps('brass_pan_01');C=maps('ceramic_vase_04')
cell(0,'iron: forged, black',pl,(340,160,500,320),.20,.5,1.25,(.38,.8),metal=.7)
cell(1,'rust: old iron',ru,(520,420,880,780),.25,.75,1,(.6,.95),metal=.2)
cell(2,'brass: rubbed, black in the hollows',G,(15,775,760,945),.50,.62,1.25,(.24,.62),fl=.2,metal=.9,tint='#f6e4ba')
cell(3,'brass: gone brown',P,(105,500,490,887),.34,.62,1.2,(.35,.75),metal=.8,tint='#f0dcb4')
cell(4,'leather',lw,(0,0,330,330),.74,.3,2.2,(.42,.78),metal=0)
cell(5,'paper: stained',C,(20,365,415,950),.66,1.15,1.3,(.82,.98),fl=.0,tint='#fff4da')
cell(6,'glaze',C,(460,340,770,950),.76,.4,1.3,(.10,.34),fl=.3)
cell(7,'wool, herringbone',wo,(0,0,420,420),.72,.2,1.5,(.86,1),fl=.3)
cell(8,'felt',ve,(0,0,500,500),.72,0,1.8,(.88,1),fl=.5)
cell(9,'straw',th,(100,100,420,420),.60,1.3,1.2,(.8,1),fl=.3,tint='#ffe9b8')
cell(10,'painted iron, chipped',gr,(100,0,500,400),.70,.10,1.6,(.30,.7),fl=.2)
cell(11,'wax and horn',C,(460,340,770,950),.80,.5,.7,(.42,.6),fl=.5,tint='#fff3da')
cell(12,'cork and crust',maps('rough_plaster_broken'),(60,60,360,360),.68,.35,1.5,(.8,1),fl=.6)
cell(13,'fur, feather and hair',th,(480,300,980,800),.62,.12,1.5,(.7,.95),fl=.4)
cell(14,'pewter and tin',pl,(500,170,655,325),.46,.12,1.2,(.28,.66),metal=.75)
cell(15,'glass, dusty',C,(460,340,770,950),.82,.1,.8,(.08,.42),fl=.4)
O=OUT;cv2.imwrite(O+'surf_bits_c.jpg',(k.c*255+.5).astype(np.uint8),[1,92]);v=k.n*2-1;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-4);cv2.imwrite(O+'surf_bits_n.jpg',((v*.5+.5)*255+.5).astype(np.uint8),[1,92])
cv2.imwrite(O+'surf_bits_r.jpg',cv2.resize((np.clip(k.r,.05,1)*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA),[1,88]);cv2.imwrite(O+'surf_bits_m.jpg',cv2.resize((np.clip(M,0,1)*255).astype(np.uint8),(256,256),interpolation=cv2.INTER_AREA),[1,88])
