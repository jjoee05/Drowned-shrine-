#!/usr/bin/env python3
# python3 tools/bench_sound.py <name> [--each]   build/film/<name>.json -> <name>.wav     Owner: bench.
# The pole lathe's own voice, made from noise and sine waves: foot, pole, cord, shaving, knot, crack. --each writes them one by one to build/film/snd/ for the sound designer.
import sys,json,os,numpy as np
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
SR=44100;rg=np.random.default_rng(11);root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','build','film')
T=lambda d:np.arange(int(d*SR))/SR
nz=lambda d:rg.standard_normal(int(d*SR))
def bp(x,a,b,o=2):return sosfilt(butter(o,[a/(SR/2),min(b,SR*.49)/(SR/2)],'band',output='sos'),x)
def lp(x,f,o=2):return sosfilt(butter(o,f/(SR/2),output='sos'),x)
def knock(fs,dec,d=.35,bright=.3):
    t=T(d);x=sum(a*np.sin(2*np.pi*f*t+p)*np.exp(-t*k) for f,a,k,p in[(f,1/(i+1)**.7,dec*(1+i*.6),i) for i,f in enumerate(fs)]);return x+bright*bp(nz(d),900,5000)*np.exp(-t*140)
def thump():return .8*knock([74,131,212],22,.4,.12)+.25*lp(nz(.4),240)*np.exp(-T(.4)*18)
def creak(p=1.):
    d=.42+.2*rg.random();t=T(d);f=(62+38*np.sin(np.pi*t/d)**2)*p*(1+.04*lp(rg.standard_normal(len(t)),30)*12);ph=np.cumsum(f)/SR;x=np.zeros(len(t));ix=np.nonzero(np.diff(np.floor(ph))>0)[0];x[ix]=.6+.4*rg.random(len(ix))
    return sum(a*bp(x,f0*.9,f0*1.1) for f0,a in[(310*p,5),(690*p,4),(1240*p,3)])*np.sin(np.pi*t/d)**.7
def chop():return .7*knock([190,410,770],38,.3,.8)
def crack():
    t=T(.6);x=.9*knock([120,340,905],24,.6,1.2)
    for _ in range(9):
        i=int(rg.random()*.22*SR);c=bp(nz(.03),1200,8000)*np.exp(-T(.03)*160);x[i:i+len(c)]+=c*rg.random()*1.3
    return x
def chime(f):t=T(.9);return .22*sum(a*np.sin(2*np.pi*f*m*t)*np.exp(-t*k) for m,a,k in[(1,1,5),(2.76,.4,9),(5.4,.15,16)])
MAKE={'thump':thump,'creak':creak,'chop':chop,'crack':crack}
if '--each' in sys.argv:
    os.makedirs(root+'/snd',exist_ok=True)
    for k,f in MAKE.items():
        x=f();wavfile.write(f'{root}/snd/bench_{k}.wav',SR,(x/np.max(np.abs(x))*.8*32767).astype(np.int16))
name=sys.argv[1];F=json.load(open(f'{root}/{name}.json'));fps=F['fps'];fr=F['frames'];N=int(len(fr)/fps*SR)+SR;out=np.zeros(N)
def add(x,t,v=1.):
    i=int(t*SR);j=min(N,i+len(x));out[i:j]+=v*x[:j-i]
tt=np.arange(len(fr))/fps;ts=np.arange(N)/SR;g=lambda f:np.interp(ts,tt,[f(q['b']) for q in fr],right=0)
k=np.array([q['b']['k'] for q in fr]);om=np.abs(np.gradient(k))*fps;w=lp(np.interp(ts,tt,om,right=0),12)
# the wood going round in its centres, and the cord running over it
ph=np.cumsum(np.maximum(w,0)*30)/SR;rum=lp(nz(N/SR+.1)[:N],190)*2.2+.35*np.sin(2*np.pi*ph*2)+.2*np.sin(2*np.pi*ph*4.02)
out+=.16*rum*np.clip(w/2.2,0,1)
out+=.05*bp(nz(N/SR+.1)[:N],500,1700)*np.clip(w/2.6,0,1.2)*(1+.6*np.sin(2*np.pi*ph*7))
# the shaving: a dry tearing hiss, deeper cut = lower and louder, beating with the turning wood
cut=lp(g(lambda b:1. if b['peel'] else 0.),40);dep=g(lambda b:1-b['edge']);h=nz(N/SR+.1)[:N]
out+=cut*(.10+.22*dep)*(bp(h,2600,8200)*(1-.5*dep)+bp(h,900,2600)*(.5+dep))*(.65+.35*np.sin(2*np.pi*ph*2))
st=0
for i,q in enumerate(fr):
    t=i/fps;b=q['b']
    if b['beat'] and b['fin']<1:add(thump(),t,.5)
    if b['beat'] and (b['strain']>.3 or rg.random()<.45) and b['fin']<1:add(creak(1+.35*b['strain']),t+.75,.10+.35*b['strain'])
    for s in q['snd'] if isinstance(q['snd'],list) else []:
        s=s[0]
        if s=='wood_crack':add(chop(),t,.75)
        elif s=='crack':add(crack(),t,1.)
        elif s in('combo','perfect','good','sparkle','chime'):add(chime(740 if s!='perfect' else 988),t,.5)
        elif s=='ui_stamp':add(knock([90,170],26,.4,.7),t,.8)
r=lp(nz(N/SR+.1)[:N],500)*.006;out+=r
d=int(.031*SR);e=out.copy()
for m,v in[(1,.16),(2.3,.1),(3.7,.06)]:e[int(d*m):]+=v*lp(out,2600)[:N-int(d*m)]
e=np.tanh(e*1.5);wavfile.write(f'{root}/{name}.wav',SR,(e/np.max(np.abs(e))*.85*32767).astype(np.int16));print(name+'.wav',round(N/SR,1),'s',sorted({s[0] for q in fr if isinstance(q['snd'],list) for s in q['snd']}))
