# python3 tools/walk_sound.py : build/film/walk.wav for walk_film: the game's own sounds where CraftWalk asks for them, the blade's long shave, the fire as near as the eye is, and the day's music underneath
import json,re,subprocess,numpy as np
from scipy.io import wavfile
from scipy.signal import butter,sosfilt
SR=44100;F=json.load(open('build/film/walk.json'));fr=F['frames'];fps=F['fps'];D=len(fr)/fps;N=int(D*SR);out=np.zeros((N,2));S=open('src/shared/gen/Sounds.luau').read();rg=np.random.default_rng(4);C={}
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
MAP={'step':('step_wood',.55),'carve':('carve',.5),'roll':('creak_soft',.35),'land':('knock_wood',.45),'cloth':('paper',.3),'ember':('sparkle',.35),'bloom':('forge_bloom',.8),'seal':('bench_thump',.8),'bellows':('forge_bellows',.9),'iron':('forge_iron_ring',.45),'brand':('forge_brand',1),'hiss':('forge_brand_off',.7),'quench':('forge_quench',1),'touch':('ui_move',.4),'lift':('whoosh',.35),'whoosh':('whoosh',1),'spark':('sparkle',1),'light':('candle',.8)}
was=None;n=0
for i,(f,k,v,p) in enumerate(F['events']):
    if was and was[1]==k and f-was[0]<3:continue
    was=(f,k);t=f/fps
    if k=='hum':continue
    y=get(MAP[k][0],n);n+=1;put(pit(y,p),t,v*MAP[k][1],{'carve':.15,'bellows':.3,'quench':.4}.get(k,0))
    if k=='carve':put(shave(1.6 if v>.5 else .82,p),t+.05,v*.9,.1)
st=np.array([f['st'] for f in fr]);T=np.array([f['t'] for f in fr]);hump=lambda a,b,r:np.clip((T-a)/r,0,1)*np.clip((b-T)/r,0,1)
bed('amb_fire',.06+.5*np.clip(1-abs(st-2)/1.1,0,1)**1.5)
bed('core_loop',.32*hump(24.8,30.6,.9));bed('rune_loop',.2*hump(43.9,50.5,.7))
for a in np.arange(15.2,17.0,.62):put(shave(.7,.45),a,.16)
m=dec('music1',94.87,D,2)[:N]*.3;m*=np.clip(np.arange(len(m))/SR/2,0,1)[:,None]*np.clip((D-np.arange(len(m))/SR)/3,0,1)[:,None];out[:len(m)]+=m
out*=np.clip((D-np.arange(N)/SR)/1.2,0,1)[:,None]
pk=abs(out).max();wavfile.write('build/film/walk.wav',SR,(np.tanh(out*min(1.3,1.1/pk*1.2))*31000).astype(np.int16));print(round(D,1),'s, peak',round(float(pk),2))
