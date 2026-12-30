# python3 tools/ui_sound.py <name> : build/film/<name>.wav for a film made by tools/ui_film.luau or hands_film: the game's own finished sounds (gen/Sounds.luau, assets/audio), laid where the game played them
import sys,json,re,subprocess,numpy as np
from scipy.io import wavfile
SR=44100;n=sys.argv[1];F=json.load(open(f'build/film/{n}.json'));fps=F['fps'];L=len(F['frames']);out=np.zeros((int((L/fps+2)*SR),2));S=open('src/shared/gen/Sounds.luau').read();cache={}
def get(k,i=0):
    m=re.search(r'\t'+k+r' = \{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)',S) or re.search(r'\t'+k+'_'+str(i%2+1)+r' = \{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)',S)
    if not m:print('no sound',k);return None
    if m[0] not in cache:cache[m[0]]=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-ss',m[2],'-t',m[3],'-i',f'assets/audio/{m[1]}.ogg','-f','f32le','-ac','1','-ar',str(SR),'-'],stdout=subprocess.PIPE).stdout,np.float32)
    return cache[m[0]]
MAP={'cloth':('paper',.25),'touch':('ui_move',.5),'lift':('whoosh',.3),'roll':('creak',.12),'whoosh':('whoosh',.8),'spark':('sparkle',.9),'land':('step_wood',.7)}
ev=[(i,x[0],1.) for i,f in enumerate(F['frames']) if isinstance(f.get('snd'),list) for x in f['snd']] if n!='hands' else [(e[0],MAP[e[1]][0],MAP[e[1]][1]) for e in F['events']]
last={}
for j,(i,k,v) in enumerate(ev):
    if k.endswith('_loop'):
        if k in last:continue
        last[k]=1;y=get(k)
        if y is not None:y=np.tile(y,8)[:int(9*SR)]*.35;y[-SR//2:]*=np.linspace(1,0,SR//2)
    else:y=get(k,j)
    if y is None:continue
    a=int(i/fps*SR);y=y[:len(out)-a];out[a:a+len(y)]+=y[:,None]*v
wavfile.write(f'build/film/{n}.wav',SR,(np.tanh(out)*30000).astype(np.int16));print(n,round(L/fps,1),'s',len(ev),'sounds, peak',round(float(abs(out).max()),2))
