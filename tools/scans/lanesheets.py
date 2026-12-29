# The photo sheets of what stands in the SHOP WINDOWS of Lantern Lane: assets/textures/lane_kit_a|b|c_c|n|r|m.jpg, four scanned objects each (art/scans/lane.json says which quarter). Owner: surfaces chat (talk/surface2.md).
#   tools/scans/fetch.sh first, then: python3 tools/scans/lanesheets.py
# The scan's own shade baked in, OpenGL normals. No words, marks, makers' names or faces: every sheet is looked at full size before it is committed.
import cv2,glob,os,numpy as np
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/textures')+'/';S='/tmp/src/';L3=np.float32([.11,.59,.30]);CLEAN={}
def img(m,*keys,pre=''):
    for k in keys:
        f=[x for x in glob.glob(f'{S}{m}/1k/**/*.jpg',recursive=True) if os.path.basename(x)==f'{pre or m}_{k}_1k.jpg']
        if f: return cv2.imread(f[0]).astype(np.float32)/255
def maps(m,pre=None,ao=.6):
    pre=pre or m;c=img(m,'diff','col','albedo','coll1',pre=pre);n=img(m,'nor_gl',pre=pre);a=img(m,'arm',pre=pre)
    if a is None:
        r=img(m,'rough','roughness',pre=pre);a=np.ones_like(c);a[...,0]=0;a[...,1]=r[...,0] if r is not None else .7
    for x0,y0,x1,y1 in CLEAN.get(m,[]):
        k=np.zeros(c.shape[:2],np.uint8);g=cv2.cvtColor((c*255).astype(np.uint8),cv2.COLOR_BGR2GRAY)[y0:y1,x0:x1].astype(np.float32);hi=np.abs(g-cv2.GaussianBlur(g,(0,0),14))>9
        k[y0:y1,x0:x1]=np.maximum(k[y0:y1,x0:x1],cv2.dilate(hi.astype(np.uint8)*255,np.ones((7,7)))) if x1-x0>90 or y1-y0>60 else 255;c=cv2.inpaint((c*255).astype(np.uint8),k,5,cv2.INPAINT_TELEA).astype(np.float32)/255;n[k>0]=[1,.5,.5]
    if c.shape[:2]!=(1024,1024): c,n,a=[cv2.resize(q,(1024,1024),interpolation=cv2.INTER_CUBIC) for q in(c,n,a)]
    return c*(1-ao+ao*a[...,2:3]),n,a[...,1],a[...,0]
def grade(c,mul=1,sat=1,tint=(1,1,1),gamma=1):
    g=(c@L3)[...,None];return np.clip(((g+(c-g)*sat)**gamma)*mul*np.float32(tint[::-1]),0,1)
KIT={'a':[('antique_ceramic_vase_01',dict(mul=.72,sat=.7,tint=(1,.98,.93))),('brass_vase_02',dict(mul=.62,sat=1,tint=(1,.9,.68))),('croissant',dict(mul=.86,sat=.85)),('hamburger_buns',dict(mul=.78,sat=1,tint=(1,.86,.66)))],
     'b':[('bull_head',dict(mul=1.5,sat=.8)),('spinning_wheel_01',dict(mul=.9,sat=.6,tint=(1,.92,.8))),('yellow_onion',dict(mul=.85,sat=.8)),('wicker_basket_02',dict(mul=.72,sat=.75))],
     'c':[('vintage_wooden_drawer_01',dict(mul=.72,sat=.75,tint=(1,.97,.92))),('metal_jug',dict(mul=.72,sat=.7)),('wooden_bowl_01',dict(mul=.95,sat=.75)),('wooden_cutting_board',dict(mul=.8,sat=.85))]}
f=lambda a:cv2.resize(a,(512,512),interpolation=cv2.INTER_AREA);u8=lambda a:(np.clip(a,0,1)*255+.5).astype(np.uint8)
for name,rows in KIT.items():
    C=np.zeros((1024,1024,3),np.float32);N=np.tile(np.float32([1,.5,.5]),(1024,1024,1));R=np.ones((1024,1024),np.float32)*.8;M=np.zeros((1024,1024),np.float32)
    for i,(m,g) in enumerate(rows):
        c,n,r,me=maps(m);x,y=i%2*512,i//2*512;C[y:y+512,x:x+512]=f(grade(c,**g));N[y:y+512,x:x+512]=f(n);R[y:y+512,x:x+512]=f(r);M[y:y+512,x:x+512]=f(me)
    v=N*2-1;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-4);p=f'{OUT}lane_kit_{name}_'
    cv2.imwrite(p+'c.jpg',u8(C),[1,92]);cv2.imwrite(p+'n.jpg',u8(v*.5+.5),[1,92]);cv2.imwrite(p+'r.jpg',f(u8(np.clip(R,.12,1))),[1,88]);cv2.imwrite(p+'m.jpg',cv2.resize(u8(M),(256,256),interpolation=cv2.INTER_AREA),[1,88]);print('lane_kit_'+name,M.max())
