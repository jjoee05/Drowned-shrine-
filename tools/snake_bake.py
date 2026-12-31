# A water snake's underside: broad belly plates down the middle, each lapping the next, rows of keeled scales up both flanks, stained green by old water. By our own dice, nobody's photograph. Owner: nights.
# python3 tools/snake_bake.py → assets/textures/wild_snake_{c,n,r}.jpg, 512 square. Across (U) it is the whole belly from flank to flank; along (V) it repeats
import numpy as np
from scipy.ndimage import gaussian_filter,map_coordinates
from PIL import Image
N=512;r=np.random.default_rng(23);wrap=dict(mode='wrap')
def sm(s):q=gaussian_filter(r.standard_normal((N,N)),s,**wrap);return q/q.std()
def st(a,b,x):t=np.clip((x-a)/(b-a),0,1);return t*t*(3-2*t)
yy,xx=np.mgrid[0:N,0:N].astype(float);u=xx/N;v=yy/N
c=(u-.5)*2 # -1..1 across
wob=.0035*sm(14)
# plates: four to a tile, the free edge bowed
P=4;pv=v*P+.34*c*c+P*wob;pi=np.floor(pv);pf=pv-pi
edge=np.exp(-((1-pf)/.045)**2)+.8*np.exp(-(pf/.05)**2);hp=.35+.75*pf-.9*st(.93,1,pf)
hp+=.05*np.sin(u*190+3*sm(20))*st(.1,.5,pf) # fine growth lines
rnd=r.random(P);tone=rnd[(pi%P).astype(int)]
# flank scales: offset rows, a keel down each
S=9;SU=13;row=np.floor(v*S*1.0);best=np.full((N,N),-9.);hs=np.zeros((N,N));idx=np.zeros((N,N))
uu=u+.6*wob
for k in(1,0,-1):
    q=np.floor(v*S)+k;off=(q%2)*.5;cu=np.floor(uu*SU-off)+.5+off;du=(uu*SU-cu);dv=(v*S-q) # 0 root .. up to 1.8 tip
    L=1.65;w=.62*np.sqrt(np.clip(1-((dv-.62)/1.05)**2,0,1))+1e-3;ins=(abs(du)<w)&(dv>-.1)&(dv<L)
    h=(.25+.55*dv)-.55*(du/w)**2+.30*np.exp(-(du/.07)**2)
    m=ins&(best<h);best=np.where(m,h,best);idx=np.where(m,(q%S)*31+cu*7,idx)
hs=np.maximum(best,-.3);sid=np.modf(np.sin(idx*12.9898)*43758.5)[0];sid=abs(sid)
belly=st(.60,.52,abs(c)+.02*np.sin(pf*np.pi))
h=hs*(1-belly)+hp*belly
seam=np.exp(-((abs(c)-.56)/.018)**2);h-=.35*seam
stain=.6*sm(30)+.5*sm(11)+.25*sm(4)
def C(s):return np.array([int(s[i:i+2],16)for i in(1,3,5)])/255
mix=lambda a,b,t:a*(1-t[...,None])+b*t[...,None]
gb=gaussian_filter(h,5,**wrap);cav=np.clip((h-gb)*1.6+.5,0,1)
flank=mix(C('#1f3a33'),C('#4d7d69'),np.clip(.28+.5*sid+.12*stain,0,1));flank=mix(flank,C('#8a6a34'),st(.75,.95,sid)*.7) # a bronze one here and there
plate=mix(C('#8f8458'),C('#cdbf90'),np.clip(.35+.5*tone+.18*stain,0,1));plate=mix(plate,C('#4d7f69'),np.clip(st(.18,.6,abs(c))*.85+st(.5,1.6,stain)*.55,0,.92))
plate=mix(plate,C('#31473a'),np.clip(edge*.75,0,1)*np.ones((N,N)))
col=mix(flank,plate,belly)*(.42+.85*cav)[...,None]
col*=(1+.035*sm(.8))[...,None]
Image.fromarray((np.clip(col,0,1)*255).astype(np.uint8)).save('assets/textures/wild_snake_c.jpg',quality=92)
g=gaussian_filter(h,.9,**wrap)*5+.06*sm(1.2);dy=(np.roll(g,-1,0)-np.roll(g,1,0))/2;dx=(np.roll(g,-1,1)-np.roll(g,1,1))/2;n=np.dstack([-dx*1.6,dy*1.6,np.ones((N,N))]);n/=np.linalg.norm(n,axis=2,keepdims=True)
Image.fromarray(((n*.5+.5)*255).astype(np.uint8)).save('assets/textures/wild_snake_n.jpg',quality=93)
ro=np.clip(.26+.06*stain+.28*(1-cav)-.05*belly,.14,.85);Image.fromarray((np.dstack([ro]*3)*255).astype(np.uint8)).save('assets/textures/wild_snake_r.jpg',quality=88)
