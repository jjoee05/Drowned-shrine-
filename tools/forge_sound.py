#!/usr/bin/env python3
# python3 tools/forge_sound.py <script>   build/film/<script>.json -> build/film/<script>.wav     Owner: forge.
# Every furnace sound, made from noise and sine waves, laid under the review film where ForgeShow asked for it. `--each` writes them one by one to build/film/snd/ for the sound designer.
import sys,json,os,numpy as np
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
SR=44100;rg=np.random.default_rng(5);root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','build','film')
T=lambda d:np.arange(int(d*SR))/SR
nz=lambda d:rg.standard_normal(int(d*SR))
def bp(x,a,b,o=2):return sosfilt(butter(o,[a/(SR/2),min(b,SR*.49)/(SR/2)],'band',output='sos'),x)
def lp(x,f,o=2):return sosfilt(butter(o,f/(SR/2),output='sos'),x)
def hp(x,f,o=2):return sosfilt(butter(o,f/(SR/2),'high',output='sos'),x)
def sweep(x,f0,f1,q=1.5,n=24): # band noise whose pitch slides
    L=len(x);y=np.zeros(L);h=L//n+1
    for i in range(n):
        f=f0*(f1/f0)**(i/(n-1));w=np.zeros(L);a,b=max(0,(i-1)*h),min(L,(i+2)*h);w[a:b]=np.hanning(b-a);y+=bp(x,f/q,f*q)*w
    return y
def modes(d,fs,am,dc):t=T(d);return sum(a*np.sin(2*np.pi*f*t+rg.uniform(0,6))*np.exp(-t/c) for f,a,c in zip(fs,am,dc))
def env(d,a,r):t=T(d);return np.clip(t/a,0,1)*np.clip((d-t)/r,0,1)
def thud(d,f0,f1,dc):t=T(d);f=f1+(f0-f1)*np.exp(-t/.03);return np.sin(2*np.pi*np.cumsum(f)/SR)*np.exp(-t/dc)
def crackle(d,rate,lo=900,hi=7000):
    y=np.zeros(int(d*SR));
    for _ in range(rg.poisson(rate*d)):
        i=rg.integers(0,len(y)-900);n=rg.integers(60,900);y[i:i+n]+=rg.standard_normal(n)*np.exp(-np.arange(n)/(n*.18))*rg.uniform(.1,1)**2
    return bp(y,lo,hi)
def bellows():t=T(.62);a=sweep(nz(.62),240,900,1.9)*np.sin(np.pi*np.clip(t/.3,0,1))**1.2;b=sweep(nz(.62),700,300,1.7)*np.sin(np.pi*np.clip((t-.28)/.34,0,1))*.35;c=lp(nz(.62),130)*np.exp(-((t-.13)/.08)**2)*2.4;lea=bp(nz(.62),1500,3400)*(np.sin(2*np.pi*31*t)>.7)*np.exp(-((t-.42)/.09)**2)*.12;return a*1.5+b+c+lea
def door_open():t=T(.8);f=260+90*np.sin(2*np.pi*2.2*t)+60*t;s=np.sign(np.sin(2*np.pi*np.cumsum(f)/SR+2*np.sin(2*np.pi*37*t)));return bp(s,500,2600)*env(.8,.05,.3)*.22+np.pad(clang(.4)*.25,(0,int(.4*SR)))[:len(t)]
def clang(k=1.):return modes(1.1,[186,311,437,623,911,1377,2050],[1,.8,.7,.5,.4,.3,.2],[.32,.28,.2,.16,.1,.07,.05])*k
def door_slam():a=clang(.55);b=np.zeros(len(a));t=thud(.5,150,46,.16)*1.5;b[:len(t)]+=t;n=lp(nz(.12),2600)*np.exp(-T(.12)/.018);b[:len(n)]+=n*1.1;r=rattle()*.5;i=int(.06*SR);b[i:i+len(r)]+=r[:len(b)-i];return a+b
def rattle():
    y=np.zeros(int(.42*SR));
    for i in range(9):
        k=int((i*.04+rg.uniform(0,.012))*SR);m=modes(.09,[1210+rg.uniform(-90,90),2480,3900],[1,.6,.4],[.02,.013,.008])*np.exp(-i*.2);y[k:k+len(m)]+=m[:len(y)-k]
    return y*.5
def iron_ring():return modes(1.6,[742,1187,2011,2968,4120],[1,.6,.5,.3,.2],[.7,.5,.34,.2,.12])*.32
def clink():
    y=np.zeros(int(.7*SR))
    for i,f in enumerate([2310,2870,2050,3340]):
        k=int((.02+i*.075+rg.uniform(0,.02))*SR);m=modes(.3,[f,f*1.63,f*2.4],[1,.5,.3],[.09,.05,.03])*rg.uniform(.4,1);y[k:k+len(m)]+=m[:len(y)-k]
    return y*.35
def coal():return crackle(.5,90,500,5000)*np.exp(-T(.5)/.16)*1.6+lp(nz(.5),400)*np.exp(-T(.5)/.05)
def creak():t=T(.35);return bp(np.sign(np.sin(2*np.pi*(90+30*t)*t*3)),600,2000)*env(.35,.04,.2)*.18
def cough():
    y=np.zeros(int(1.*SR))
    for i,(s,p) in enumerate([(0,1),(.24,.8),(.5,1.15)]):
        d=.26;t=T(d);v=bp(np.sign(np.sin(2*np.pi*np.cumsum(92*p*(1-.5*t))/SR))+.9*nz(d),190,1100)*np.exp(-t/.07);k=int(s*SR);y[k:k+len(v)]+=v*(1-.2*i)
    return y*1.1+lp(nz(1.),500)*env(1.,.05,.7)*.3
def inhale():d=.5;t=T(d);return sweep(nz(d),300,2600,1.6)*(t/d)**2*2.2
def glug():d=.28;t=T(d);f=170+240*t/d*1.4;return np.sin(2*np.pi*np.cumsum(f)/SR)*np.sin(np.pi*t/d)**2*.8+.2*bp(nz(d),700,2000)*np.sin(np.pi*t/d)**4
def gulp():d=.3;t=T(d);f=np.interp(t,[0,.07,.16,d],[95,210,70,52]);return np.sin(2*np.pi*np.cumsum(f)/SR)*np.interp(t,[0,.02,.18,d],[0,1,.8,0])*1.2+np.pad(thud(.2,120,50,.07),(0,int(.1*SR)))[:len(t)]*.8
def tick():return modes(.25,[3150,5200],[1,.5],[.03,.015])*.5
def ptoo(): # the whole point: a pressed-lip pop, a cannon behind it, a brassy whistle going up and away
    d=1.5;t=T(d);y=np.zeros(len(t));p=thud(.5,420,48,.12)*2.;y[:len(p)]+=p;n=hp(nz(.09),900)*np.exp(-T(.09)/.014)*1.5;y[:len(n)]+=n;y+=sweep(nz(d),2600,300,1.8)*np.exp(-t/.16)*1.8
    w=np.sin(2*np.pi*np.cumsum(620+1300*np.clip(t/.5,0,1)-700*np.clip((t-.5)/.7,0,1)+30*np.sin(2*np.pi*13*t))/SR)*np.clip(t/.05,0,1)*np.exp(-t/.45)*.2;c=clang(.35);y[:len(c)]+=c;return y+w
def brand():d=3.;t=T(d);return hp(nz(d),2300)*(np.exp(-t/.25)*.9+.26*np.exp(-t/1.6))*(1+.4*lp(nz(d),14)*6)+crackle(d,45,1500,9000)*np.exp(-t/1.2)*1.1+np.pad(thud(.2,190,90,.05),(0,len(t)-int(.2*SR)))
def brand_off():d=.6;t=T(d);return hp(nz(d),2800)*np.sin(np.pi*t/d)*np.exp(-t/.2)*.6
def pour():
    d=1.7;t=T(d);y=np.zeros(len(t))
    for i in range(46):
        k=int(rg.uniform(.02,1.45)*SR);f=rg.uniform(420,1300)*(1+.35*k/len(t));e=T(.07);m=np.sin(2*np.pi*(f*e+f*3*e*e))*np.sin(np.pi*e/.07)**2*rg.uniform(.2,.7);y[k:k+len(m)]+=m[:len(y)-k]
    return y*.6+modes(d,[523,784,1046.5],[.12,.1,.08],[1.2,1.,.8])*np.clip(t/.5,0,1)
def quench():d=2.;t=T(d);return hp(nz(d),1500)*(np.clip(t/.03,0,1)*np.exp(-t/.5))*1.1+lp(nz(d),900)*np.exp(-t/.12)*1.+sum(np.pad(glug()*.5,(int(q*SR),0))[:len(t)] if int(q*SR)+int(.28*SR)>=len(t) else np.pad(glug()*.5,(int(q*SR),len(t)-int(q*SR)-int(.28*SR))) for q in(.1,.26,.45,.7))
def bloom():
    d=2.6;y=np.zeros(int(d*SR))
    for i,f in enumerate([523.25,659.25,783.99,1046.5,1318.5]):
        k=int(i*.055*SR);m=modes(d-.3,[f,f*2.01,f*3.02],[1,.35,.14],[1.,.6,.3])*np.clip(T(d-.3)/.006,0,1);m=m[:len(y)-k];y[k:k+len(m)]+=m*.2
    return y+hp(nz(d),6000)*np.exp(-T(d)/.5)*.05
def wood_set():return modes(.3,[340,720,1150],[1,.5,.3],[.045,.03,.02])*.8
ALL={k:v for k,v in list(globals().items()) if k in 'bellows door_open door_slam rattle iron_ring clink coal creak cough inhale glug gulp tick ptoo brand brand_off pour quench bloom wood_set'.split()}
def norm(y):return y/max(1e-6,np.abs(y).max())
GAIN=dict(bellows=.42,door_open=.3,door_slam=.85,rattle=.35,iron_ring=.34,clink=.3,coal=.35,creak=.3,cough=.6,inhale=.45,glug=.42,gulp=.65,tick=.22,ptoo=1.,brand=.55,brand_off=.3,pour=.45,quench=.6,bloom=.6,wood_set=.4)
if '--each' in sys.argv:
    os.makedirs(root+'/snd',exist_ok=True)
    for k,f in ALL.items():wavfile.write(f'{root}/snd/{k}.wav',SR,(norm(f())*GAIN[k]*32000).astype(np.int16))
    print(len(ALL),'sounds');sys.exit()
name=sys.argv[1];F=json.load(open(f'{root}/{name}.json'));fps=F['fps'];N=int(len(F['frames'])/fps*SR)+SR//2;out=np.zeros((N,2))
def lay(y,t,g,pan=0.):
    i=int(t*SR);y=y[:max(0,N-i)];out[i:i+len(y),0]+=y*g*np.sqrt(.5-.5*pan)*1.4;out[i:i+len(y),1]+=y*g*np.sqrt(.5+.5*pan)*1.4
def pitch(y,p):return np.interp(np.arange(0,len(y),p),np.arange(len(y)),y)
for i,f in enumerate(F['frames']):
    s=f['snd'] if isinstance(f['snd'],list) else []
    for n,v,p in s:
        if n not in ALL:print('no sound',n);continue
        lay(pitch(norm(ALL[n]()),p*rg.uniform(.97,1.03)),i/fps,GAIN[n]*v,{'bellows':.35,'quench':-.6}.get(n,0))
for t0,a in F.get('acts',[]): # the finished wand: the game's own fanfare, out of the finished sound files
    if a=='label':
        import re,subprocess;S=open(root+'/../../src/shared/gen/Sounds.luau').read()
        for n,o,g in(('paper_1',0,.8),('reveal_good',.15,1.5),('wax_seal',.7,.9)):
            m=re.search(r'\t'+n+r' = \{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)',S);y=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss',m[2],'-t',m[3],'-i',f'{root}/../../assets/audio/{m[1]}.ogg','-f','f32le','-ac','1','-ar',str(SR),'-'],stdout=subprocess.PIPE).stdout,np.float32).astype(float);lay(y,t0+o,g)
# the fire itself follows the coals; a room of low air under everything
c=np.interp(np.arange(N)/SR,np.arange(len(F['frames']))/fps,[f.get('coal',.4) for f in F['frames']]);d=(N+4)/SR
fire=lp(nz(d),260)[:N]*.5*c**1.6+bp(nz(d),300,1100)[:N]*.10*c**2+crackle(d,16)[:N]*.5*np.clip(c,.3,1.2)
hum=sum(np.sin(2*np.pi*f*np.arange(N)/SR+p) for f,p in((55,0),(82.4,1),(110,2)))*.018*np.clip(c-.3,0,1.2)
mute=np.interp(np.arange(N)/SR,np.arange(len(F['frames']))/fps,[.12 if f.get('act')=='hush' else 1 for f in F['frames']])
out+=(np.stack([np.roll(fire,0),np.roll(fire,331)],1)*.55+hum[:,None])*mute[:,None]
# a small stone room
wet=np.zeros_like(out)
for dly,g in((.023,.3),(.037,.24),(.053,.2),(.079,.15),(.113,.11),(.171,.07)):
    k=int(dly*SR);wet[k:,0]+=out[:-k,1]*g;wet[k:,1]+=out[:-k,0]*g
out+=np.stack([lp(wet[:,0],3200),lp(wet[:,1],3200)],1)
out=np.tanh(out*1.25)*.85;wavfile.write(f'{root}/{name}.wav',SR,(np.clip(out,-1,1)*32000).astype(np.int16));print(f'{root}/{name}.wav',round(d,1),'s peak',round(float(np.abs(out).max()),2))
