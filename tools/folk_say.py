"""python3 tools/folk_say.py <out.mp3> : eight people say one line each, put together exactly as client/Voices does it. Needs build/audio/folk.wav (audio/folk_voice.py). Owner: characters."""
import json,subprocess,sys,numpy as np
from scipy.io import wavfile
subprocess.check_call(['/home/claude/bin/lune','run','tools/folk_say','/tmp/folk_say.json']);sr,x=wavfile.read('build/audio/folk.wav');x=x/32768.;o=[np.zeros(sr//4)]
for p in json.load(open('/tmp/folk_say.json')):
    y=np.zeros(int((p['len']+.6)*sr))
    for w in p['words']:
        a=x[int(w['start']*sr):int((w['start']+w['raw'])*sr)];n=int(len(a)/w['pitch']);k=np.interp(np.arange(n)/n,[0,1],[w['from'],w['to']])*w['pitch'];q=np.interp(np.clip(np.cumsum(k),0,len(a)-1),np.arange(len(a)),a)*w['vol'];s=int(w['at']*sr);q=q[:len(y)-s];y[s:s+len(q)]+=q
    o.append(y)
y=np.concatenate(o);wavfile.write('/tmp/folk_say.wav',sr,(np.clip(y*1.5,-1,1)*32767).astype(np.int16));subprocess.check_call(['ffmpeg','-v','error','-y','-i','/tmp/folk_say.wav','-b:a','128k',sys.argv[1]]);print(sys.argv[1],round(len(y)/sr,1),'s')
