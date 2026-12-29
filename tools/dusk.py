"""python3 tools/dusk.py : the dusk sky (assets/images/sky_*.png) and the rooms behind lit windows (room_*.png). Owner: people chat (light).
Sky: worked out, not photographed: scattering colours by height, thin cloud lit from under by the last of the sun. The four sides meet whatever way round Roblox hangs them: their edges are the same columns, and cloud ends below the lid.
Rooms: our own shop, drawn by tools/demo with its photographed surfaces, seen out of focus through old glass, with a curtain each side. No words, nobody in them."""
import numpy as np,cv2,sys,glob
N=1024
def noise(shape,fx,fy,seed,per=None,o=5):
    r=np.random.default_rng(seed);h,w=shape;out=np.zeros(shape,np.float32);a=1;t=0
    for k in range(o):
        X,Y=max(1,int(fx*2**k)),max(2,int(fy*2**k));g=r.random((Y+2,X)).astype(np.float32);u=np.arange(w)/w*X;v=np.arange(h)/h*Y;i=u.astype(int);j=v.astype(int);f=u-i;q=v-j;f=f*f*(3-2*f);q=(q*q*(3-2*q))[:,None]
        A=g[j][:,i%X]*(1-f)+g[j][:,(i+1)%X]*f;B=g[j+1][:,i%X]*(1-f)+g[j+1][:,(i+1)%X]*f;out+=a*(A*(1-q)+B*q);t+=a;a*=.52
    return out/t
KEY=[(-90,(12,13,18)),(-6,(17,19,27)),(-.5,(48,42,50)),(0,(150,102,88)),(3,(168,112,92)),(7,(122,92,100)),(13,(82,78,108)),(24,(50,62,102)),(42,(30,42,82)),(65,(19,28,62)),(90,(14,21,50))]
def grad(e): x=[k for k,_ in KEY];return np.stack([np.interp(e,x,[c[i] for _,c in KEY]) for i in range(3)],-1).astype(np.float32)
c=(np.arange(N)+.5)/N*2-1;X,Y=np.meshgrid(c,-c);az=np.degrees(np.arctan(X));el=np.degrees(np.arctan2(Y,np.sqrt(1+X*X)))
def sample(img,az,el): # img: columns = 90 degrees of turn (it repeats), rows = height 45..-5
    u=((az+45)/90*N).astype(np.float32)%N;v=((45-el)/50*N).astype(np.float32);return cv2.remap(np.concatenate([img,img[:,:2]],1),u,np.clip(v,0,N-1),cv2.INTER_LINEAR)
def clouds(seed):
    n=noise((N,N),3,9,seed)+.35*noise((N,N),9,40,seed+1);n=(n-n.mean())/n.std();return n
common=clouds(5);w=np.cos(np.radians(az*2))**2
for i,name in enumerate(('ft','lf','bk','rt')):
    n=sample(common,az,el)*(1-w)+sample(clouds(20+i*7),az,el)*w;n/=np.sqrt((1-w)**2+w**2)
    band=np.clip((el-.5)/4,0,1)*np.clip((33-el)/12,0,1);d=1/(1+np.exp(-(n-.45)*2.6))*band
    up=sample(np.roll(common,18,0),az,el-0)*(1-w)+sample(np.roll(clouds(20+i*7),18,0),az,el)*w;edge=np.clip((n-up)*1.1+.25,0,1) # the under side, facing the light
    im=grad(el);warm=np.exp(-np.clip(el,0,90)/9)[...,None];lit=np.float32([196,120,92])*warm+np.float32([92,84,112])*(1-warm);dark=np.float32([44,44,66])+np.float32([30,12,8])*warm
    im=im*(1-.62*d[...,None])+(lit*edge[...,None]+dark*(1-edge[...,None]))*.62*d[...,None]
    im+=np.random.default_rng(i).normal(0,.8,im.shape);cv2.imwrite(f'assets/images/sky_{name}.png',np.clip(im,0,255).astype(np.uint8)[...,::-1],[16,9])
e=np.degrees(np.arctan2(1,np.sqrt(X*X+Y*Y)));cv2.imwrite('assets/images/sky_up.png',np.clip(grad(e)+np.random.default_rng(9).normal(0,.8,(N,N,3)),0,255).astype(np.uint8)[...,::-1],[16,9]);cv2.imwrite('assets/images/sky_dn.png',np.clip(grad(-e),0,255).astype(np.uint8)[...,::-1])
for i,f in enumerate(sorted(glob.glob('/tmp/v_[abcd].png'))):
    im=cv2.imread(f).astype(np.float32)/255;im=cv2.resize(im,(288,412),interpolation=cv2.INTER_AREA);im=cv2.GaussianBlur(im,(0,0),2.6)**1.05
    g=im.mean(2,keepdims=True);im=(g*.45+im*.55)*np.float32([.50,.80,1.14]);im=im/np.percentile(im,97)*.80
    r=np.random.default_rng(i);x=np.linspace(0,1,288);y=np.linspace(0,1,412)[:,None];wd=.20+.05*r.random();s=np.clip(1-x/wd,0,1)+np.clip(1-(1-x)/wd,0,1);on=np.clip((s+.10*np.sin(y*3.1)*(s>0))*9,0,1)*(s>0) # curtains, drawn back
    fx=np.where(x<.5,x/wd,(1-x)/wd);fold=.60+.30*np.cos(fx*np.pi*2*(4.2+r.random())+.5*np.sin(y*2.2+i))**3+.06*np.sin(fx*31+i);cl=np.float32([.13,.27,.50])*fold[...,None]*(.80+.35*(1-y))[...,None]*(.55+.45*np.clip(fx*1.1,0,1))[...,None];im=im*(1-on[...,None])+cl*on[...,None]
    v=1-.35*((x-.5)**2*2.2+(y-.45)**2*1.6);wob=cv2.GaussianBlur(r.normal(0,1,(412,288)).astype(np.float32),(0,0),14);wob/=wob.std();mx,my=np.meshgrid(np.arange(288,dtype=np.float32),np.arange(412,dtype=np.float32));im=cv2.remap(im.astype(np.float32),mx+wob*.9,my+np.roll(wob,40,0)*.9,cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)*v[...,None] # old glass
    cv2.imwrite(f'assets/images/room_{"abcd"[i]}.png',np.clip(im*255,0,255).astype(np.uint8))
