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
# seas: lava that found the low ground. Not basins drawn one by one: one height for the whole face, broad hollows and rough country, and everything under one line is flooded. So the shores have bays, capes and islands
Q=P.copy()
for a in range(3):P[...,a]=Q[...,a]+.17*(fb(2.6,4,500+a*31)-.5)*2+.045*(fb(11,4,700+a*17)-.5)*2 # the country is bent before it is flooded
low=np.zeros((N,N),np.float32)
for(a,b,R,k)in[(-.45,.4,.40,1.),(.08,.44,.25,.95),(.33,.2,.25,.95),(.5,.02,.2,.85),(-.6,-.02,.42,.9),(-.25,-.2,.27,.8),(-.42,-.42,.2,.8),(.7,.3,.12,.95),(.42,-.16,.13,.7),(-.05,.7,.3,.42),(-.15,.1,.3,.45),(.2,.33,.2,.6)]:
    c=np.array([a,b,np.sqrt(max(0,1-a*a-b*b))]);D=np.sqrt(((P-c)**2).sum(2));low+=k*np.exp(-(D/R)**2*1.05)
P[:]=Q
rough=fb(4.2,6,3)-.5;fine=fb(17,5,9)-.5
rid=np.exp(-((fb(2.1,3,61)-.5)/.045)**2)*ss(.42,.6,fb(3,3,90)) # old mountains that stood out of the flood, and part one sea from the next
F=low*.84+rough*1.05+fine*.36-rid*.16
sea=ss(.66,.80,F);thin=ss(.50,.84,F) # a hard shore with a paler shelf outside it
sea=np.clip(.82*sea+.18*thin,0,1)*(.62+.6*ss(.25,.75,fb(3.4,5,40)))*(.9+.2*fb(26,3,44))
h=.021*fb(9,7,80)*(1-.75*sea);alb=.80+.16*(fb(6,6,60)-.5)-.36*sea+.05*(fb(60,3,90)-.5)
def crater(c,R,deep,ray=0):
    global h,alb
    D=np.sqrt(((P-c)**2).sum(2))/R;m=D<2.6
    if m.sum()<4 and ray==0:return
    t=D[m];wall=np.where(t<1,-(1-t**2.4)*.55+.0,0)+np.exp(-((t-1)/.17)**2)*.42*(t<1)+np.exp(-((t-1)/.45)**2)*.42*(t>=1)
    h[m]+=wall*R*deep*(1-.45*sea[m]);
    if R>.045:h[m]+=np.exp(-(t/.16)**2)*R*deep*.3
    if ray:
        e1=np.cross(c,[0,1,0]);e1/=np.linalg.norm(e1);e2=np.cross(c,e1);q=P-c;an=np.arctan2(q@e2,q@e1);s=int(ray*977)
        k=np.random.default_rng(s);st=sum(np.exp(-((np.angle(np.exp(1j*(an-k.uniform(-np.pi,np.pi))))/k.uniform(.02,.16))**2))*k.uniform(.15,1)*np.exp(-(D/k.uniform(3,13))**2) for _ in range(15))
        alb+=.17*ray*np.clip(st*(1.7*fb(13,4,s%97)-.25),0,1.1)*(D>.9)+.15*ray*np.exp(-(D/1.5)**2)
for i in range(3200):
    c=r.normal(size=3);c[2]=abs(c[2]);c/=np.linalg.norm(c);R=.0052*r.random()**(-.5)
    if R>.085:R=.06
    s=sea[int(np.clip((.5-c[1]/2.03)*(N-1),0,N-1)),int(np.clip((c[0]/2.03+.5)*(N-1),0,N-1))]
    if s>.35 and r.random()<.8:continue
    crater(c,R,.30*r.uniform(.6,1.1))
for a,b,R,ra in[(-.12,-.68,.062,1.),(-.34,.16,.05,1.),(-.6,.13,.032,.9),(.35,-.52,.04,.35),(-.62,.4,.026,.8),(.12,.27,.02,.55),(.1,-.12,.024,.5),(.72,-.42,.03,.5)]:crater(np.array([a,b,np.sqrt(1-a*a-b*b)]),R,.3,ra)
gy,gx=np.gradient(h*N/2.03);n=P+np.dstack([-gx,gy,np.zeros_like(gx)])*.9;n/=np.linalg.norm(n,axis=2,keepdims=True)+1e-6
L=np.array([.24,.20,.95]);L/=np.linalg.norm(L);lam=np.clip(n@L,0,1);flat=np.clip(P@L,0,1)
lit=(lam/np.maximum(.25,lam*.5+.5*np.maximum(z,.05))*.62+.25*ss(0,.25,flat))  # dusty: no dark edge where it is lit
c=np.clip(alb*lit*1.12,0,1)[...,None]*np.array([1.,.972,.905])+np.array([.004,.006,.014])
A=np.clip((1-np.sqrt(d2))*N/2.03/1.6,0,1);c=np.clip(c,0,1)**(1/1.25)
Image.fromarray((np.dstack([c,A])*255).astype(np.uint8)).save('assets/images/night_moon.png',optimize=True)
b=Image.new('RGBA',(N,N),(20,27,50,255));b.alpha_composite(Image.open('assets/images/night_moon.png'));b.convert('RGB').resize((640,640),3).save('build/shots/moon.jpg',quality=90)
