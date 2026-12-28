# python3 tools/craft_sound.py > build/film/craft.wav. Sound for the craft film, made from the same frames as the picture. Numpy only.
import json,numpy as np,wave,sys
SR=44100;rng=np.random.default_rng(4);B='build/film/'
def noise(n):return rng.standard_normal(n)
def band(x,lo,hi):
    f=np.fft.rfft(x);k=np.fft.rfftfreq(len(x),1/SR);f*=(1/(1+(lo/np.maximum(k,1))**4))*(1/(1+(k/hi)**4));return np.fft.irfft(f,len(x))
def env(v,n):return np.interp(np.arange(n)/SR,np.arange(len(v))/24,v)
def smooth(v,k=3):return np.convolve(v,np.ones(k)/k,'same')
def add(o,x,t,g=1):
    i=int(t*SR);j=min(len(o),i+len(x))
    if i<len(o):o[i:j]+=x[:j-i]*g
def hit(f,d,l=.4,n=.3):
    t=np.arange(int(l*SR))/SR;return (np.sin(2*np.pi*f*t*(1-.12*np.minimum(1,t/.1)))+n*band(noise(len(t)),200,1400))*np.exp(-t/d)
def bell(f,l=2.4,g=1):
    t=np.arange(int(l*SR))/SR;return g*sum(a*np.sin(2*np.pi*f*m*t+p)*np.exp(-t*(1.5+m*.9)) for m,a,p in((1,1,0),(2.01,.45,1),(2.99,.22,2),(4.2,.12,0),(5.4,.07,1)))
fr=json.load(open(B+'craft_bench.json'))['frames'];n=int(len(fr)/24*SR);a=np.zeros(n)
s=[f['snd'][0] for f in fr];on=smooth([q[1] for q in s]);ped=np.array([q[2] for q in s]);vel=np.abs(np.gradient(ped))
near=env(smooth([{1:.45,2:.4,3:1,4:.85}[q[3]] for q in s],5),n)
t=np.arange(n)/SR;flut=.6+.4*np.abs(np.sin(2*np.pi*31*t+3*np.sin(2*np.pi*1.7*t)))
a+=band(noise(n),900,5200)*env(on,n)*flut*.26*near;a+=band(noise(n),180,620)*env(on,n)*.22*near           # the gouge: hiss and body
a+=band(noise(n),90,420)*env(smooth(vel)*9,n)*.16*near                                                       # wood and cord turning
P=1.35;T0=[0,76/24,136/24,352/24]
for si,t0 in enumerate(T0):
    end=(T0+[len(fr)/24])[si+1];k=t0
    while k<end-.2:
        c=np.arange(int(.34*SR))/SR;creak=np.sign(np.sin(2*np.pi*(62+38*c/.34+6*np.sin(c*40))*c))*np.exp(-((c-.15)/.09)**2);add(a,band(creak,260,1500),k+.05,.07)
        add(a,hit(74,.07),k+.56*P,.20 if si!=1 else .42);k+=P
cf=json.load(open(B+'craft_core.json'))['frames'];m=int(len(cf)/24*SR);b=np.zeros(m);tb=np.arange(m)/SR
bo=env(smooth([f['snd'][0][1] for f in cf]),m);b+=band(noise(m),500,2600)*bo*(.35+.65*np.maximum(0,np.sin(2*np.pi*1.51*tb))**2)*.3;b+=band(np.sign(np.sin(2*np.pi*88*tb)),200,900)*bo*(np.sin(2*np.pi*1.51*tb)>.6)*.05
dep=env([f['snd'][0][2] for f in cf],m);act=np.clip((tb-4)/.4,0,1)*np.clip((9.25-tb)/.05,0,1);ph=2*np.pi*np.cumsum(110+190*dep)/SR
b+=(np.sin(ph)+.5*np.sin(2*ph+1)+.25*np.sin(3.01*ph))*act*(.03+.05*dep)*(1+.4*np.sin(2*np.pi*13*tb));b+=band(noise(m),1500,7000)*act*(rng.random(m)>.9994).astype(float)*0
for _ in range(70):add(b,band(noise(900),1500,9000)*np.exp(-np.arange(900)/120),4.2+rng.random()*4.9,.12+.2*rng.random())
add(b,hit(46,.28,1.4,.5),9.2,.75);[add(b,bell(f),9.22+i*.05,.13) for i,f in enumerate((587,880,1175,1760))]
w=wave.open(B+'full.wav');q=np.frombuffer(w.readframes(w.getnframes()),np.int16).astype(float)/32768;q=q.reshape(-1,w.getnchannels()).mean(1);r=w.getframerate();q=np.interp(np.arange(int(len(q)*SR/r))/SR,np.arange(len(q))/r,q)
cut=lambda i,j:q[int(i/24*SR):int(j/24*SR)].copy()
def hand(l,ev):
    x=np.zeros(int(l*SR));[add(x,y,tt,g) for y,tt,g in ev];return x
def whoosh(l=.6):
    c=np.arange(int(l*SR))/SR;return band(noise(len(c)),300,2600)*np.exp(-((c-l*.5)/(l*.18))**2)
f_=hand(88/24,[(band(noise(9000),300,1500)*np.hanning(9000),.1,.10),(whoosh(.5),1.3,.08)]);g_=hand(85/24,[(whoosh(.55),2.55,.5),(whoosh(.4),3.0,.4),(bell(1175),3.1,.10),(bell(1760),3.22,.08),(bell(880),3.3,.09)])
seg=[a,b,cut(60,118),cut(238,284),cut(300,512),f_,g_];X=.33
out=np.zeros(int((sum(len(z) for z in seg)/SR-X*6+.02)*SR)+SR);p=0
for z in seg:
    k=int(X*SR);z=z.copy();z[:k]*=np.linspace(0,1,k);z[-k:]*=np.linspace(1,0,k);j=min(len(out),p+len(z));out[p:j]+=z[:j-p];p+=len(z)-k
L=p/SR;tt=np.arange(len(out))/SR
# hearth in the corner and a slow music box under it all
out+=band(noise(len(out)),60,300)*.012*(1+.4*np.sin(tt*1.3));
for _ in range(int(L*2.2)):add(out,band(noise(500),900,6000)*np.exp(-np.arange(500)/60),rng.random()*L,.05*rng.random())
mus=np.zeros(len(out));ch=[(220,262,330),(175,220,262),(196,247,294),(165,208,247)]
for i in range(int(L/3.4)+1):
    c=ch[i%4];t0=i*3.4
    x=np.arange(int(4.4*SR))/SR;add(mus,sum(np.sin(2*np.pi*f/2*x*(1+.0008*k))+.3*np.sin(2*np.pi*f*x) for k,f in enumerate(c))*np.sin(np.pi*x/4.4)**1.2,t0,.018)
    for k,(d,o_) in enumerate(((0,2),(.85,4),(1.7,2),(2.55,4))):add(mus,bell(c[(k+i)%3]*o_,1.8),t0+d,.022)
out+=mus;fade=np.clip((L-tt)/1.6,0,1)*np.clip(tt/.5,0,1);out*=fade;out=np.tanh(out*1.25/max(.2,np.percentile(np.abs(out),99.7)) *.62)*.9
o=wave.open(B+'craft.wav','w');o.setnchannels(1);o.setsampwidth(2);o.setframerate(SR);o.writeframes((out[:int(L*SR)]*32767).astype(np.int16).tobytes());print('sound',round(L,2))
