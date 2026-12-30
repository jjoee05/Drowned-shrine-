# python3 tools/trick_sound.py : build/film/tricks.wav for the film of tools/trick_film (copy its walk.json to tricks.json)
import json,re,subprocess,numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt
SR=44100;F=json.load(open('build/film/tricks.json'));fr=F['frames'];fps=F['fps'];D=len(fr)/fps;N=int(D*SR);out=np.zeros((N,2));S=open('src/shared/gen/Sounds.luau').read();rg=np.random.default_rng(4);C={}
def dec(f,a,d,ch=1):return np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss',str(a),'-t',str(d),'-i',f'assets/audio/{f}.ogg','-f','f32le','-ac',str(ch),'-ar',str(SR),'-'],stdout=subprocess.PIPE,check=True).stdout,np.float32).reshape(-1,ch)
def get(k,i=0):
    m=re.search(r'\t'+k+r' = \{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)',S) or re.search(r'\t'+k+'_'+str(i%2+1)+r' = \{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)',S)
    if not m:raise SystemExit('no sound '+k)
    if m[0] not in C:C[m[0]]=dec(m[1],m[2],m[3])[:,0]
    return C[m[0]]
def pit(y,p):return np.interp(np.arange(0,len(y)-1,p),np.arange(len(y)),y)
def put(y,t,v,pan=0):
    a=int(t*SR)
    if a>=N:return
    y=y[:N-a];out[a:a+len(y),0]+=y*v*(1-max(0,pan)*.5);out[a:a+len(y),1]+=y*v*(1+min(0,pan)*.5)
bp=lambda x,a,b:sosfilt(butter(2,[a/(SR/2),b/(SR/2)],'band',output='sos'),x)
def bed(k,vol): # a loop, its loudness given for every frame
    y=get(k);x=int(.4*SR);w=np.linspace(0,1,x);L=y[:-x].copy();L[:x]=L[:x]*w+y[-x:]*(1-w);y=np.tile(L,N//len(L)+1)[:N];g=np.interp(np.arange(N)/SR*fps,np.arange(len(vol)),vol);out[:]+=(y*g)[:,None]
def shave(d,q): # a long curl coming off: hiss that runs with the blade, ticking over the grain
    n=int(d*SR);t=np.arange(n)/n;sp=np.sin(np.pi*t)**.7;w=rg.standard_normal(n);y=bp(w,1300*q,5200*q)*.5+bp(w,420,1100)*.9
    k=np.clip(np.interp(np.arange(n),np.arange(0,n+400,400),rg.standard_normal(len(np.arange(0,n+400,400)))),-1,1.4);return y*sp*(.75+.45*k)*.32
MAP={'whoosh':('whoosh',.8),'release':('flick',.7),'catch':('knock_wood',.7),'perfect':('sparkle',1.1),'spark':('sparkle',.8),'raise':('paper',.35),'lower':('paper',.35)}
for i,(f,k,v,p) in enumerate(F['events']):
    t=f/fps
    if k=='hum':
        y=get('charge',0)[:int(1.0*SR)].copy();n=len(y);y*=np.sin(np.linspace(0,np.pi,n));put(pit(y,1.2),t,.35);continue
    put(pit(get(MAP[k][0],i),{'catch':1.35,'perfect':.95+.06*(i%7),'release':.95,'whoosh':1.15,'raise':1.3,'lower':1.2}.get(k,1)),t,v*MAP[k][1],.25)
bed('amb_fire',np.full(len(fr),.09))
m=dec('music1',94.87,D,2)[:N]*.32;m*=np.clip(np.arange(len(m))/SR/1.5,0,1)[:,None]*np.clip((D-np.arange(len(m))/SR)/2.5,0,1)[:,None];out[:len(m)]+=m
wavfile.write('build/film/tricks.wav',SR,(np.tanh(out*1.3)*31000).astype(np.int16));print(round(D,1),'s')
