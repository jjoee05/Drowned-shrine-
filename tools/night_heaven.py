"""python3 tools/night_heaven.py : the sky of a clear night (assets/images/nsky_*.png). Owner: nights. Worked out, not photographed: no words, no marks, nobody.
The dusk sky (tools/dusk.py) has the sunset all round its horizon: right over the town, wrong at midnight. This one: stars of every size, thin high cloud with the moon in it, and a pale cold band where the air is thickest.
The sides meet whichever way round Roblox hangs them (their edges are the same columns) and cloud ends below the lid. The moon herself is not in it: Missions/_moon hangs her where each place wants her."""
import numpy as np,cv2
N=1024
def noise(w,h,fx,fy,seed,o=6): # repeats across
    r=np.random.default_rng(seed);out=np.zeros((h,w),np.float32);a=1;t=0
    for k in range(o):
        X,Y=max(1,int(fx*2**k)),max(2,int(fy*2**k));g=r.random((Y+2,X)).astype(np.float32);u=np.arange(w)/w*X;v=np.arange(h)/h*Y;i=u.astype(int);j=v.astype(int);f=u-i;q=v-j;f=f*f*(3-2*f);q=(q*q*(3-2*q))[:,None]
        A=g[j][:,i%X]*(1-f)+g[j][:,(i+1)%X]*f;B=g[j+1][:,i%X]*(1-f)+g[j+1][:,(i+1)%X]*f;out+=a*(A*(1-q)+B*q);t+=a;a*=.55
    return out/t
KEY=[(-90,(7,10,17)),(-8,(12,17,28)),(-1,(38,48,68)),(0,(92,108,138)),(2,(90,107,139)),(6,(66,83,117)),(13,(44,58,92)),(24,(28,39,70)),(42,(17,25,50)),(65,(11,16,36)),(90,(8,12,29))]
def grad(e): x=[k for k,_ in KEY];return np.stack([np.interp(e,x,[c[i] for _,c in KEY]) for i in range(3)],-1).astype(np.float32)
c=(np.arange(N)+.5)/N*2-1;X,Y=np.meshgrid(c,-c);az=np.degrees(np.arctan(X));el=np.degrees(np.arctan2(Y,np.sqrt(1+X*X)))
def sample(img,el): # rows: how far off on a flat sheet of cloud, so that it packs together toward the horizon as real cloud does
    u=((az+45)/90*N).astype(np.float32);v=(1/(np.sin(np.radians(np.clip(el,0,90)))+.09)-1/1.09)/(1/.09-1/1.09)
    return cv2.remap(np.concatenate([img,img[:,:2]],1),np.clip(u,0,N),(v**.62*(2*N-1)).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE)
def sheet(s):
    n=noise(N,2*N,3,16,s)+.45*noise(N,2*N,2,5,s+1);return (n-n.mean())/n.std()
def stars(seed,n,fade):
    r=np.random.default_rng(seed);im=np.zeros((N,N,3),np.float32)
    for _ in range(n):
        x,y=r.uniform(3,N-4,2);b=min(1,.13/(r.random()+.02)**.72*.6);s=.55+.55*b;hue=r.choice(3,p=[.55,.3,.15]);col=np.float32([(226,234,255),(255,255,250),(255,226,190)][hue]);i,j=int(x),int(y)
        g=np.exp(-((np.arange(i-3,i+4)-x)[None]**2+(np.arange(j-3,j+4)-y)[:,None]**2)/(2*s*s));im[j-3:j+4,i-3:i+4]+=(g*b*fade[j,i])[...,None]*col
    return im
common=sheet(5);w=np.cos(np.radians(az*2))**2
for i,name in enumerate(('ft','lf','bk','rt')):
    own=sheet(40+i*7);n=(sample(common,el)*(1-w)+sample(own,el)*w)/np.sqrt((1-w)**2+w**2)
    up=(sample(common,el+1.1)*(1-w)+sample(own,el+1.1)*w)/np.sqrt((1-w)**2+w**2)
    d=np.clip((n-.25)/1.5,0,1);d=d*d*(3-2*d)*np.clip((el-.3)/5,0,1)*np.clip((36-el)/18,0,1)*(.45+.55*w) # thinner at the corners, which are all four the same
    edge=np.clip((n-up)*.9+.34,0,1)[...,None];im=grad(el)
    im+=stars(i+3,2300,np.clip((el-3)/22,0,1)*(1-.93*np.clip(d*1.5,0,1)))*.92
    lo=np.exp(-np.clip(el,0,90)/10)[...,None];lit=np.float32([96,112,146])*(1-lo)+np.float32([112,128,158])*lo;dark=np.float32([22,30,52])*(1-lo)+np.float32([44,56,84])*lo
    im=im*(1-.66*d[...,None])+(lit*edge+dark*(1-edge))*.66*d[...,None]
    im+=np.random.default_rng(i).normal(0,.7,im.shape);cv2.imwrite(f'assets/images/nsky_{name}.png',np.clip(im,0,255).astype(np.uint8)[...,::-1],[16,9])
e=np.degrees(np.arctan2(1,np.sqrt(X*X+Y*Y)));im=grad(e)+stars(21,3000,np.ones((N,N)))*.92;cv2.imwrite('assets/images/nsky_up.png',np.clip(im+np.random.default_rng(9).normal(0,.7,im.shape),0,255).astype(np.uint8)[...,::-1],[16,9])
cv2.imwrite('assets/images/nsky_dn.png',np.clip(grad(-e),0,255).astype(np.uint8)[...,::-1],[16,9])
