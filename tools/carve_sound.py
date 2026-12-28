# python3 tools/carve_sound.py <film name> [out.wav]   |   python3 tools/carve_sound.py --each     Owner: carve. (numpy, scipy)
# The carving bench's sounds, made from noise and sine waves, laid under a film from tools/bench_film.luau. --each writes them to build/film/bench_<name>.wav for the sound build.
import sys,json,os,numpy as np
from scipy.signal import butter,sosfilt
from scipy.io import wavfile
SR=44100;rg=np.random.default_rng(3);T=lambda d:np.arange(int(d*SR))/SR;nz=lambda d:rg.normal(0,1,int(d*SR));root='build/film'
f=lambda x,lo,hi,o=2:sosfilt(butter(o,[lo/(SR/2),min(hi,SR*.48)/(SR/2)],'band',output='sos'),x)
modes=lambda d,fs,am,dc:sum(a*np.sin(2*np.pi*q*T(d)+rg.uniform(0,6))*np.exp(-T(d)/c) for q,a,c in zip(fs,am,dc))
def thud(d,a,b,c):t=T(d);return np.sin(2*np.pi*np.cumsum(b+(a-b)*np.exp(-t/.03))/SR)*np.exp(-t/c)
def bits(d,rate,lo,hi):x=np.zeros(int(d*SR));n=rg.poisson(rate*d);x[rg.integers(0,len(x),n)]=rg.normal(0,1,n)*6;return f(x,lo,hi)
def treadle():return thud(.4,120,52,.09)*.8+f(nz(.4),200,900)*np.exp(-T(.4)/.02)*.5+.25*modes(.4,[310,520],[1,.6],[.05,.04])
def pole():d=.42;t=T(d);h=np.sin(np.pi*t/d);w=np.sign(np.sin(2*np.pi*np.cumsum(46+26*t/d+3*np.sin(2*np.pi*9*t))/SR));return f(w,420,1500)*h*.35+f(nz(d),500,2600)*h**2*.12
def shave():d=.52;t=T(d);h=np.clip(t/.07,0,1)*np.clip((d-t)/.16,0,1);c=1900+900*np.sin(np.pi*t/d);r=f(nz(d),900,5200)*h*(1+.35*np.sin(2*np.pi*31*t));return r*.55+bits(d,260,1500,7000)*h*.35+f(nz(d),180,420)*h*.3
def knot():return thud(.35,210,80,.06)*1.1+bits(.35,300,800,5000)*np.exp(-T(.35)/.05)+modes(.35,[430,910,1650],[1,.7,.4],[.05,.03,.02])*.9
def chatter():
    y=np.zeros(int(.45*SR));p=0
    for i in range(9):
        a=modes(.06,[620,1380,2500],[1,.6,.3],[.012,.008,.006])*(1-i/11);k=int(p*SR);y[k:k+len(a)]+=a[:len(y)-k];p+=.04+.003*i
    return y
def shaved():return modes(1.1,[1318,1976,2637],[.6,.5,.35],[.35,.3,.22])*np.clip(T(1.1)/.01,0,1)*.5
def crack():d=.9;return f(nz(d),500,9000)*np.exp(-T(d)/.018)*2+bits(d,240,900,8000)*np.exp(-T(d)/.13)*1.1+thud(d,170,60,.1)*.9
def bolt():d=.8;t=T(d);return bits(d,900,1500,14000)*np.exp(-t/.12)+f(nz(d),60,300)*np.exp(-t/.25)*2
def strain():d=.7;t=T(d);return f(np.sign(np.sin(2*np.pi*np.cumsum(70+60*t/d+8*np.sin(40*t))/SR)),350,1800)*np.sin(np.pi*t/d)*.5
def ease():return f(nz(.5),300,1400)*np.sin(np.pi*T(.5)/.5)**2*.4
def shaving_snap():return bits(.18,700,2200,11000)*np.exp(-T(.18)/.03)+modes(.18,[2600,4100],[.5,.3],[.02,.012])
def shaving_drop():d=.5;t=T(d);return bits(d,90,1800,7000)*np.exp(-t/.2)*.5+f(nz(d),2500,8000)*np.exp(-t/.1)*.12
def blow():d=.95;t=T(d);return f(nz(d),350,3200)*(np.clip(t/.09,0,1)*np.exp(-np.maximum(0,t-.3)/.22))*.9
S={k:v for k,v in globals().items() if k in('treadle','pole','shave','knot','chatter','shaved','crack','bolt','strain','ease','shaving_snap','shaving_drop','blow')}
nrm=lambda y:y/max(1e-6,np.abs(y).max())
if sys.argv[1]=='--each':
    for k,v in S.items():wavfile.write(f'{root}/bench_{k}.wav',SR,(nrm(v())*.8*32767).astype(np.int16))
    print(len(S),'sounds');sys.exit()
n=sys.argv[1];F=json.load(open(f'{root}/{n}.json'));L=int(len(F['frames'])/F['fps']*SR)+SR;o=np.zeros(L);G=dict(treadle=.34,pole=.16,shave=.42,knot=.8,chatter=.4,shaved=.22,crack=1,bolt=.8,strain=.25,ease=.2,shaving_snap=.35,shaving_drop=.25,blow=.6)
for i,q in enumerate(F['frames']):
    for name,vol,pitch in (q['snd'] if isinstance(q['snd'],list) else []):
        y=nrm(S[name]());y=np.interp(np.arange(0,len(y),pitch),np.arange(len(y)),y);k=int(i/F['fps']*SR);y=y[:L-k];o[k:k+len(y)]+=y*vol*G[name]
o+=f(rg.normal(0,1,L),60,420)*.012+bits(L/SR+.01,3,300,2500)[:L]*.05 # the room: a candle, an old house
e=o.copy()
for d,g in((.021,.25),(.037,.18),(.061,.12)):k=int(d*SR);e[k:]+=o[:-k]*g
wavfile.write(sys.argv[2] if len(sys.argv)>2 else f'{root}/{n}.wav',SR,(np.tanh(e*1.1)*.85*32767).astype(np.int16));print('sound under',n)
