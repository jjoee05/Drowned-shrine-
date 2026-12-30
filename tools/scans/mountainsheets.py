# wild_snow and wild_ash (people chat, 30 Dec). Poly Haven, CC0: snow_02 (its footprints taken out), snow_03's fine crust in the relief, burned_ground_01. python3 tools/scans/mountainsheets.py after fetch.sh
import cv2,numpy as np,os
S='/tmp/src/';O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/textures/')
rd=lambda n,k:cv2.imread(f'{S}{n}/1k/{n}_{k}_1k.jpg').astype(np.float32)/255
def wrap(a,s): t=np.tile(a,(3,3,1) if a.ndim==3 else (3,3));h=a.shape[0];return cv2.GaussianBlur(t,(0,0),s)[h:2*h,h:2*h]
def save(n,c,nn,r):
    cv2.imwrite(O+f'wild_{n}_c.jpg',(np.clip(c,0,1)*255).astype(np.uint8),[1,91]);v=nn*2-1;v/=np.linalg.norm(v,axis=2,keepdims=True);cv2.imwrite(O+f'wild_{n}_n.jpg',((v*.5+.5)*255).astype(np.uint8),[1,91])
    cv2.imwrite(O+f'wild_{n}_r.jpg',cv2.resize((np.clip(r,.05,1)*255).astype(np.uint8),(512,512),interpolation=cv2.INTER_AREA),[1,86])
c=rd('snow_02','diff');nn=rd('snow_02','nor_gl');r=rd('snow_02','rough')[...,0]
g=c.mean(2);hole=wrap((g<wrap(g,30)-.035).astype(np.float32),9)[...,None]*3;hole=np.clip(hole,0,1);b=np.roll(c,(370,430),(0,1));bn=np.roll(nn,(370,430),(0,1)) # what is not snow is painted over with snow from elsewhere on the sheet
c=c*(1-hole)+(c.mean((0,1))*.96+(b-wrap(b,12))*.6)*hole;nn=nn*(1-hole)+np.float32([1,.5,.5])*hole
c=np.clip(c*1.16,0,1);c=c*np.float32([1.03,1.0,.975]) # a touch of evening blue in it
v=rd('snow_03','nor_gl');v=v-wrap(v,22);nn=nn+v*.34;c=c*(1+(v[...,1:2]+v[...,2:3])*.16)
save('snow',c,nn,np.clip(r*.8+.12,0,1))
c=rd('burned_ground_01','diff');g=c@np.float32([.11,.59,.30]);c=(g[...,None]+(c-g[...,None])*.6)*.8
save('ash',c,rd('burned_ground_01','nor_gl'),rd('burned_ground_01','rough')[...,0]*.35+.62) # dry
save('shingle',rd('low_tide_rocks','diff')*.92,rd('low_tide_rocks','nor_gl'),rd('low_tide_rocks','rough')[...,0])
