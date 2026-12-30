# The moon of the nights, baked once: seas, craters and rays of our own dice, lit as a moon nearly full is lit. Nobody's photograph. Owner: nights.
# python3 tools/moon_bake.py  → assets/images/night_moon.png (1024 square, clear round it)
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image
N=1024;r=np.random.default_rng(12)
y,x=np.mgrid[0:N,0:N].astype(np.float32);u=(x/(N-1)-.5)*2.03;v=(.5-y/(N-1))*2.03;d2=u*u+v*v;z=np.sqrt(np.clip(1-d2,0,1));P=np.dstack([u,v,z]);inside=d2<1
def noise(f,s):
    q=P*f+s;i=np.floor(q).astype(int);t=q-i;t=t*t*(3-2*t)
    def h(a,b,c):
        k=(a*374761393+b*668265263+c*1274126177+s*9176)&0x7fffffff;k=((k^(k>>13))*1274126177)&0x7fffffff;return ((k^(k>>16))&0xffff)/65535.
    o=0
    for a in(0,1):
        for b in(0,1):
            for c in(0,1):o=o+h(i[...,0]+a,i[...,1]+b,i[...,2]+c)*np.abs(1-a-t[...,0])*np.abs(1-b-t[...,1])*np.abs(1-c-t[...,2])
    return o
def fb(f,o,s):return sum(noise(f*2.03**k,s+k*7)*.52**k for k in range(o))/sum(.52**k for k in range(o))
def ss(a,b,t):t=np.clip((t-a)/(b-a),0,1);return t*t*(3-2*t)
# seas: a few great round basins that ran together, up and to the left, with ragged shores
sea=np.zeros((N,N),np.float32);w=(fb(3.2,6,3)-.5)*1.15+(fb(14,4,9)-.5)*.3
for(a,b,R)in[(-.42,.42,.36),(.1,.42,.2),(.3,.2,.2),(.52,.05,.17),(-.55,.0,.34),(-.3,-.18,.24),(-.42,-.42,.17),(.68,.3,.1),(.5,-.2,.1),(-.05,.62,.12)]:
    c=np.array([a,b,np.sqrt(max(0,1-a*a-b*b))]);D=np.sqrt(((P-c)**2).sum(2));sea=np.maximum(sea,1-ss(R*.7,R*1.12,D+w*(.05+R*.75)))
sea*=.72+.5*fb(4,4,40)
h=.012*fb(9,6,80)*(1-.75*sea);alb=.80+.16*(fb(6,6,60)-.5)-.36*sea+.05*(fb(60,3,90)-.5)
def crater(c,R,deep,ray=0):
    global h,alb
    D=np.sqrt(((P-c)**2).sum(2))/R;m=D<2.6
    if m.sum()<4 and ray==0:return
    t=D[m];wall=np.where(t<1,-(1-t**2.4)*.55+.0,0)+np.exp(-((t-1)/.17)**2)*.42*(t<1)+np.exp(-((t-1)/.45)**2)*.42*(t>=1)
    h[m]+=wall*R*deep*(1-.45*sea[m]);
    if R>.045:h[m]+=np.exp(-(t/.16)**2)*R*deep*.3
    if ray:
        e1=np.cross(c,[0,1,0]);e1/=np.linalg.norm(e1);e2=np.cross(c,e1);q=P-c;an=np.arctan2(q@e2,q@e1);s=int(ray*977)
        k=np.random.default_rng(s);st=sum(np.exp(-((np.angle(np.exp(1j*(an-k.uniform(-np.pi,np.pi))))/k.uniform(.025,.09))**2))*k.uniform(.4,1) for _ in range(17))
        alb+=.2*ray*np.clip(st*(.6+.8*fb(16,3,s%97)),0,1.2)*np.exp(-D/(5.5))*(D>.9)+.15*ray*np.exp(-(D/1.5)**2)
for i in range(1500):
    c=r.normal(size=3);c[2]=abs(c[2]);c/=np.linalg.norm(c);R=.0065*r.random()**(-.52)
    if R>.085:R=.06
    s=sea[int(np.clip((.5-c[1]/2.03)*(N-1),0,N-1)),int(np.clip((c[0]/2.03+.5)*(N-1),0,N-1))]
    if s>.35 and r.random()<.8:continue
    crater(c,R,.30*r.uniform(.6,1.1))
for a,b,R,ra in[(-.12,-.68,.062,1.),(-.34,.16,.05,.75),(-.6,.13,.028,.6),(.35,-.52,.04,.35),(-.62,.4,.022,.6),(.72,-.42,.03,.5)]:crater(np.array([a,b,np.sqrt(1-a*a-b*b)]),R,.3,ra)
gy,gx=np.gradient(h*N/2.03);n=P+np.dstack([-gx,gy,np.zeros_like(gx)])*.9;n/=np.linalg.norm(n,axis=2,keepdims=True)+1e-6
L=np.array([.24,.20,.95]);L/=np.linalg.norm(L);lam=np.clip(n@L,0,1);flat=np.clip(P@L,0,1)
lit=(lam/np.maximum(.25,lam*.5+.5*np.maximum(z,.05))*.62+.25*ss(0,.25,flat))  # dusty: no dark edge where it is lit
c=np.clip(alb*lit*1.12,0,1)[...,None]*np.array([1.,.972,.905])+np.array([.004,.006,.014])
A=np.clip((1-np.sqrt(d2))*N/2.03/1.6,0,1);c=np.clip(c,0,1)**(1/1.25)
Image.fromarray((np.dstack([c,A])*255).astype(np.uint8)).save('assets/images/night_moon.png',optimize=True)
b=Image.new('RGBA',(N,N),(20,27,50,255));b.alpha_composite(Image.open('assets/images/night_moon.png'));b.convert('RGB').resize((640,640),3).save('build/shots/moon.jpg',quality=90)
