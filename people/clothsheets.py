"""The weave laid over the painted clothes: python3 people/clothsheets.py -> assets/textures/cloth_{tweed,felt,linen,knit}_{c,n,r}.jpg. Grey only: the wearer's colour comes from the shape. Tweed, felt and linen are Poly Haven scans (CC0,
copies at github.com/zuujis-cc0: poly_wool_herringbone, caban, rough_linen); the knitting is drawn here, stitch by stitch. No words, no marks. Owner: people chat."""
import numpy as np,cv2
N=512;S='/tmp/src/';O='assets/textures/cloth_';r=np.random.default_rng(4)
def soft(sig,s): z=np.random.default_rng(s).normal(size=(N,N)).astype(np.float32);k=np.tile(z,(3,3));k=cv2.GaussianBlur(k,(0,0),sig)[N:2*N,N:2*N];return k/k.std()
def nrm(h,k): h=np.tile(h,(3,3));x=cv2.Sobel(h,cv2.CV_32F,1,0,ksize=3)*-k;y=cv2.Sobel(h,cv2.CV_32F,0,1,ksize=3)*k;l=np.sqrt(x*x+y*y+1);n=np.dstack([1/l,y/l,x/l])[N:2*N,N:2*N];return n
def out(name,g,h,k,rough,rv):
    g=g/g.mean()*.80;cv2.imwrite(O+name+'_c.jpg',np.clip(np.repeat(g[...,None],3,2)*255,0,255),[1,90]);cv2.imwrite(O+name+'_n.jpg',np.clip(nrm(h.astype(np.float32),k)*127.5+127.5,0,255),[1,92]);cv2.imwrite(O+name+'_r.jpg',cv2.resize(np.clip(rough+rv*(g-.8),0,255),(256,256),interpolation=cv2.INTER_AREA),[1,88])
def scan(d):
    f=lambda k,q=0:cv2.resize(cv2.imread(f'{S}{d}/1k/{d}_{k}_1k.jpg',q),(N,N),interpolation=cv2.INTER_AREA).astype(np.float32)/255
    g=f('diff');h=f('disp');flat=lambda z:z-cv2.GaussianBlur(np.tile(z,(3,3)),(0,0),40)[N:2*N,N:2*N];return 1+flat(g)/g.mean(),flat(h)/max(1e-4,flat(h).std())
g,h=scan('poly_wool_herringbone');out('tweed',np.clip(1+(g-1)*1.9+.035*soft(14,1)+.05*np.clip(soft(1.2,2)-1.9,0,3),.2,1.6),h*.5+soft(9,3)*.8+soft(26,4)*1.6,.16,228,-60)
g,h=scan('caban');out('felt',np.clip(1+(g-1)*2.4+.04*soft(10,5)+.03*soft(2.2,6),.3,1.5),h*.35+soft(3,7)*.35+soft(24,8)*1.6,.15,238,-40)
g,h=scan('rough_linen');out('linen',np.clip(1+(g-1)*2.4+.03*soft(16,9),.3,1.5),h*.5+soft(13,10)*1.3+soft(30,11)*1.6,.17,214,-70)
# knitting: columns of little v's
C,Rw=16,20;y,x=np.mgrid[0:N,0:N].astype(np.float32);cx=x/N*C;ry=y/N*Rw;fx=(cx%1)-.5;side=np.abs(fx);v=(ry-side*1.15)%1;leg=np.exp(-((side-.25)/.17)**2);h=leg*(.45+.55*np.sin(np.pi*v)**.7);yarn=.5+.5*np.sin((v*2.2+side*5)*np.pi*2)
h=h+.10*yarn*leg+.05*soft(1.3,12);out('knit',np.clip(.70+.34*np.clip(h,0,1)+.025*soft(11,13)+.03*soft(1.5,14),.1,1.4),h*2.0+soft(20,15)*.6,.42,234,-50)
