import sys;sys.path.insert(0,'people')
from make import *
import pickle
P,J=pickle.load(open('/tmp/wz/p.pkl','rb'));P={p['name']:p for p in P};M={}
R=lambda v,n=1024: np.full((n,n),v,np.uint8)
def read(p): return cv2.imread(p,-1)
W=WARD
# the head gets a page of its own out of the 2048 skin; the rest keeps the whole picture
sk=read(SK+'skin_old_caucasian_male.jpg').astype(np.float32);u0,u1,v0,v1=.632,1.,.172,.858
s=P.pop('skin');c=s['uv'][s['i']].reshape(-1,3,2).mean(1);h=(c[:,0]>u0)&(c[:,1]>v0)&(c[:,1]<v1)
def sub(p,keep,name,mat,box=None):
    t=p['i'].reshape(-1,3)[keep];u,inv=np.unique(t,return_inverse=True);q={**p,'name':name,'mat':mat,'v':p['v'][u],'n':p['n'][u],'uv':p['uv'][u].copy(),'W':p['W'][u],'i':inv.reshape(-1)}
    if box: q['uv'][:,0]=(q['uv'][:,0]-box[0])/(box[1]-box[0]);q['uv'][:,1]=(q['uv'][:,1]-box[2])/(box[3]-box[2])
    return q
P['head']=sub(s,h,'head','head',(u0,u1,v0,v1));P['hands']=sub(s,~h,'hands','hands')
hd=cv2.resize(sk[int(v0*2048):int(v1*2048),int(u0*2048):int(u1*2048)],(1024,1024),interpolation=cv2.INTER_CUBIC)
def flesh(im,k=1.6):
    g=cv2.cvtColor(np.clip(im,0,255).astype(np.uint8),cv2.COLOR_BGR2GRAY);hi=g.astype(np.float32)-cv2.GaussianBlur(g.astype(np.float32),(0,0),9);im=(im/255)**1.25*255*np.float32([.80,.86,.95])
    return dict(color=im,normal=bump(np.clip(128+hi,0,255),k),rough=np.clip(132-hi*1.2,70,220).astype(np.uint8))
M['head']=flesh(hd);M['hands']=flesh(cv2.resize(sk,(1024,1024),interpolation=cv2.INTER_AREA))
su=read(W+'/outfit/toigo_male_suit_tie_and_jacket/Suit-tie-Jacket-diff.webp')[...,:3].astype(np.float32);lum=su.mean(2);sat=su.max(2)-su.min(2)
tw=photo('poly_wool_herringbone','diff');tn=photo('poly_wool_herringbone','nor_gl');N=1024
cl=tile(tw,N,9);col=tint(cl.astype(np.uint8),(.235,.185,.135),1.2);nor=tile(tn,N,9).astype(np.float32)
white=(lum>150)&(sat<60);tie=(sat>70);li=photo('rough_linen','diff');lin=tint(tile(li,N,8).astype(np.uint8),(.80,.76,.66),.8)
col[white]=lin[white];col[tie]=(su*.55)[tie]*np.float32([.7,.6,.75]);M['suit']=dict(color=col,normal=nor,rough=np.where(white,200,np.where(tie,120,228)).astype(np.uint8))
def hair(path,rgb,con=1.0,lift=1.,k=2):
    a=read(path);g=a[...,:3].astype(np.float32).mean(2)/255;al=a[...,3];g=(g/max(g[al>128].mean(),.01))**con;c=np.clip(g[...,None]*np.float32(rgb)[::-1]*255,0,255);A=np.clip(al.astype(np.float32)*lift,0,255);return dict(color=np.dstack([c,A]),normal=bump(np.clip(g*110,0,255),k),rough=R(120,a.shape[0]))
M['beard']=hair(W+'/facial_hair/beard_viking/BeardViking.webp',(.44,.41,.37),.55,1.4);M['tash']=hair(W+'/facial_hair/moustache_viking/MoustacheViking.webp',(.44,.41,.37),.55,1.4)
M['hair']=hair(W+'/hair/short02/short02_diffuse.webp',(.38,.35,.31),1,1.2);M['brow']=hair(W+'/eyebrows/eyebrow006/eyebrow006.webp',(.30,.26,.22),1,1.2)
ey=read(SK+'eye_grey.jpg').astype(np.float32);M['eyes']=dict(color=cv2.resize(ey,(512,512)),normal=np.full((512,512,3),(255,128,128),np.float32),rough=R(28,512))
bo=read(W+'/shoes/toigo_ankle_boots_male/BootsAnkleM.webp')[...,:3].astype(np.float32);M['shoes']=dict(color=bo*.8,normal=read(W+'/shoes/toigo_ankle_boots_male/BootsAnkle-norm.webp')[...,:3].astype(np.float32),rough=R(110,bo.shape[0]))
glb('/tmp/wz/gent.glb',list(P.values()),M,skeleton(J),PAR)
