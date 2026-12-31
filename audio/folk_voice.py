#!/usr/bin/env python3
"""python3 audio/folk_voice.py : the made-up language of the townspeople -> assets/audio/folk.ogg + src/shared/FolkWords.luau.
Six throats (low man, man, old man, woman, old woman, youth), four ways of speaking (plain, bright, hard, soft), whole words that go on, come down or go up, and a laugh, a hum, a sigh and a huff each.
Everything is computed (audio/folk_voice.c): no recordings, nothing downloaded. Same input, same output. client/FolkVoice puts the words together. Owner: characters."""
import os,sys,ctypes,subprocess,zlib
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));sys.path.insert(0,'audio')
import numpy as np
from scipy import signal
from scipy.io import wavfile
SR=44100;os.makedirs('build/audio',exist_ok=True);SO='/tmp/folk_voice.so'
if not os.path.exists(SO) or os.path.getmtime(SO)<os.path.getmtime('audio/folk_voice.c'): subprocess.check_call(['gcc','-O3','-shared','-fPIC','audio/folk_voice.c','-o',SO,'-lm'])
L=ctypes.CDLL(SO);L.speak.argtypes=[ctypes.c_void_p,ctypes.c_int]+[ctypes.c_double]*3+[ctypes.c_uint,ctypes.c_void_p,ctypes.c_int]
V=dict(a=(740,1180,2500),e=(520,1820,2520),i=(300,2220,2950),o=(520,900,2450),u=(330,980,2300),E=(480,1450,2450),A=(660,1650,2430)) # E = the lazy vowel
DI={'ai':'ai','ou':'ou','oi':'oi','ei':'ei','au':'au'}
# consonants: kind, F1 F2 F3 at the narrow place, ms, hiss centre / width / level
K=dict(b=('stop',200,850,2150,62,700,900,.5),d=('stop',210,1720,2650,55,3900,2200,.6),g=('stop',210,1950,2350,62,1900,900,.7),p=('hard',220,850,2150,85,800,1000,.6),t=('hard',220,1750,2700,85,4300,2400,.9),k=('hard',220,1900,2350,90,2000,1000,1.),
       m=('nose',260,1000,2200,70),n=('nose',260,1550,2500,62),l=('glide',350,1150,2750,62),r=('glide',340,1180,1650,66),w=('glide',300,680,2250,66),y=('glide',280,2150,2950,62),h=('air',0,0,0,70),
       s=('hiss',300,1650,2600,95,6200,2600,.34),S=('hiss',300,1800,2500,100,3100,1500,.42),z=('buzz',260,1650,2600,75,5600,2600,.17),v=('buzz',260,1050,2200,62,4200,4500,.07),f=('hiss',300,1050,2200,85,5000,6000,.09))
K['j']=('stop',230,1850,2550,70,3000,1500,.9)
VOICE=dict(low=dict(f0=92,k=.94,oq=.58,br=.10,rough=.10,tilt=2300,wob=0),man=dict(f0=118,k=1.0,oq=.60,br=.12,rough=.05,tilt=2700,wob=0),oldman=dict(f0=128,k=.98,oq=.62,br=.24,rough=.26,tilt=2300,wob=.022),
           woman=dict(f0=205,k=1.15,oq=.66,br=.17,rough=.03,tilt=3000,wob=0),oldwoman=dict(f0=188,k=1.12,oq=.64,br=.27,rough=.20,tilt=2700,wob=.026),youth=dict(f0=262,k=1.26,oq=.66,br=.15,rough=.03,tilt=3500,wob=0))
TONE=dict(plain=dict(f0=1,rng=1,t=1,db=0,br=1,oq=0,tilt=1,F2=1,rough=0),bright=dict(f0=1.16,rng=1.7,t=.93,db=.5,br=.9,oq=.02,tilt=1.25,F2=1.06,rough=0),hard=dict(f0=1.10,rng=1.25,t=.86,db=2.,br=.55,oq=-.15,tilt=1.75,F2=1.0,rough=.13),soft=dict(f0=.95,rng=.6,t=1.13,db=-4,br=3.0,oq=.14,tilt=.6,F2=.98,rough=0))
# the words. Capital vowel after ' = the beat of the word. Read aloud by the maker for anything that sounds like a real or a rude word
GO="bo-r'i|t'al-wen|S'u-la|n'im-bE|ra-d'ou-wi|v'e-lE|m'u-ri|y'e|lo-w'a-ni|g'an-dE|p'ei-lo|mE-r'e|t'o-vi|wE-l'i-mE|b'au-rE|n'E|d'a-lo|kE-l'u-ni|h'ei-mE|z'o-li|m'i-ro|t'e-bi-lE|r'u-mEn|w'o-dE|l'e-ga|y'o-rin|b'i-lE|gE-d'o-ra|n'a-vi|S'e-mo".split('|')
END="mE-l'o|t'i-ran|bo-l'e|d'u-ma|wE-n'ai|r'o-bE|kE-l'a|v'i-dEn|y'a-mo|lE-g'u|n'e-ro|b'a-wi".split('|')
ASK="n'e-li|t'u-wE|k'o-ri|m'e|w'a-lE|yE-n'o|d'i-ro|b'e-lEn|lo-m'i|r'a-li".split('|')
def tones(s): return s.replace('|','')
def syl(w):
    out=[]
    for q in w.split('-'):
        on=q.find("'");b=on>=0;q=q.replace("'",'');i=0;c=''
        while i<len(q) and q[i] in K: c+=q[i];i+=1
        v=q[i:i+2] if q[i:i+2] in DI else q[i:i+1];out.append((c,v,q[i+len(v):],b))
    if not any(o[3] for o in out): out[0]=out[0][:3]+(True,)
    return out
def say(word,voice,tone,how,seed):
    """how: 'go' the word is on its way somewhere, 'end' it comes down, 'ask' it goes up"""
    r=np.random.default_rng(zlib.crc32(f'{word}{voice}{tone}{how}{seed}'.encode()));o,m=VOICE[voice],TONE[tone];S=syl(word);k=o['k'];X=dict(t=[0.],F=[],av=[0.],br=[0.],hs=[0.],hf=[4000.],hb=[2000.],nas=[0.],op=[0.])
    ev=[] # (ms, F1,F2,F3, voice, breath, hiss, hissF, hissB, nose, open)
    t=12.;FV=lambda v:np.array(V[v],float)*[1,m['F2'],1];first=FV(DI.get(S[0][1],S[0][1])[0]);
    def add(dt,F,av,br=0,hs=0,hf=4000,hb=2000,ns=0,op=0.):
        nonlocal t;t+=dt;ev.append((t,*F,av,br,hs,hf,hb,ns,op))
    add(0,first,0);beats=[]
    for n,(c,v,coda,beat) in enumerate(S):
        two=DI.get(v,v);A=FV(two[0]);B=FV(two[-1]);last=n==len(S)-1
        for q in c:
            z=K[q];d=z[4]*m['t']*(1.1 if n==0 else .9)*r.uniform(.92,1.08);F=np.array(z[1:4],float) if z[1] else A
            if z[0]=='stop': add(22,F,.32);add(d*.55,F,.10);add(4,F,.12,hs=z[7],hf=z[5],hb=z[6]);add(9,F*.7+A*.3,.45,hs=z[7]*.25,hf=z[5],hb=z[6],op=.2)
            elif z[0]=='hard': add(20,F,.12);add(d*.55,F,0);add(4,F,0,hs=z[7],hf=z[5],hb=z[6]);add(24*m['t'],F*.5+A*.5,.05,.9,z[7]*.12,z[5],z[6],op=.35);add(8,F*.2+A*.8,.5,.5,op=.5)
            elif z[0]=='nose': add(20,F,.55,ns=1);add(d,F,.58,ns=1,op=.03);add(12,F*.4+A*.6,.8,ns=.5,op=.3)
            elif z[0]=='glide': add(24,F,.62,op=.18);add(d*.55,F,.66,op=.2);add(26,F*.35+A*.65,.88,op=.5)
            elif z[0]=='air': add(16,A,.12,.7,op=.4);add(d*.6,A,.12,.9,op=.45);add(14,A,.7,.4,op=.6)
            elif z[0]=='hiss': add(22,F,0,.1,z[7],z[5],z[6],op=.1);add(d*.7,F,0,.1,z[7],z[5],z[6],op=.1);add(18,F*.5+A*.5,.45,.2,z[7]*.1,z[5],z[6],op=.35)
            elif z[0]=='buzz': add(20,F,.45,.1,z[7],z[5],z[6],op=.1);add(d*.6,F,.45,.1,z[7],z[5],z[6],op=.1);add(16,F*.5+A*.5,.8,op=.4)
        L0=(112 if beat else 66)*m['t']*r.uniform(.93,1.08)*(1.45 if last and how!='go' else 1)*(1.25 if len(two)>1 else 1);pw=1. if beat else .74;w=lambda F:float(np.clip((F[0]-240)/480,.18,1))*(1 if beat else .75)
        if v=='E': pw*=.92
        add(14,A,pw,op=w(A));beats.append((t+L0*.35,beat));add(L0*.55,A*.75+B*.25,pw,op=w(A));add(L0*.45,A*.12+B*.88,pw*.92,op=w(B)*.95)
        if coda: z=K[coda];F=np.array(z[1:4],float);add(30,F*.8+B*.2,.6,ns=1. if z[0]=='nose' else 0,op=.1);add(34*m['t'],F,.52,ns=1. if z[0]=='nose' else 0,op=.05)
    F=ev[-1][1:4];add(55 if how=='go' else 85,F,0,.25 if tone=='soft' else .06,ns=ev[-1][9],op=.02);add(20,F,0)
    E=np.array(ev);n=int(t)+4;x=np.arange(n);g=lambda c:np.interp(x,E[:,0],E[:,c]);sm=lambda y,ms:signal.convolve(np.pad(y,ms,mode='edge'),np.hanning(ms*2+1)/ms,'same')[ms:-ms]
    # the tune
    f=np.zeros(n);R0=m['rng'];tt=x/n
    for bt,b in beats: f+=(1.9 if b else .5)*R0*np.exp(-((x-bt)/(75 if b else 50))**2)
    if how=='go': f+=(.5-tt)*1.0*R0
    if how=='end': f+=-4.6*max(R0,.8)*np.clip((tt-.25)/.75,0,1)**1.2
    if how=='ask': f+=-1.2*np.exp(-((tt-.42)/.2)**2)+7.2*max(R0,.8)**.6*np.clip((tt-.45)/.55,0,1)**1.5
    wob=o['wob']*np.sin(2*np.pi*5.3*x/1000+r.uniform(0,6));f0=o['f0']*m['f0']*2**(f/12)*(1+wob+.006*sm(r.standard_normal(n),28)*5)
    creak=np.clip((tt-.7)/.3,0,1)*(.12 if how=='end' and voice in('low','man','oldman') else 0)
    av=sm(g(4),7);T=np.stack([f0,av*(1+wob*2),sm(g(5),8)+av*o['br']*m['br'],sm(g(6),3)*np.where(sm(g(6),25)>.16,.5,.27),g(7),g(8),sm(g(1),11)*k**.8,sm(g(2),12)*k,sm(g(3),12)*k,np.full(n,75+60*o['br']*m['br']),sm(g(9),7),np.full(n,np.clip(o['oq']+m['oq'],.36,.86)),np.full(n,o['tilt']*m['tilt']),np.full(n,o['rough']+m['rough'])+creak])
    y=np.zeros(int(n*SR/1000));T=np.ascontiguousarray(T);L.speak(T.ctypes.data,n,SR,3500*k,4400*k,zlib.crc32(word.encode())&0xffffffff,y.ctypes.data,len(y));return y,sm(g(10),10),len(S)
def noise(kind,voice,seed):
    """a laugh, a hum, a sigh, a huff"""
    if kind=='laugh':
        ys,ms=[],[]
        for i in range(4): y,mo,_=say("h'a" if voice not in('oldwoman','youth') else "h'e",voice,'bright','go',i);n=int((.17 if i<3 else .22)*SR);y=y[:n]*.86**i;y[-600:]*=np.linspace(1,0,600);ys.append(signal.resample(y,int(len(y)*(1+.035*i))));ms.append(mo[:int(len(ys[-1])/SR*1000)])
        return np.concatenate(ys),np.concatenate(ms),4
    if kind=='hum': return say("m'm",voice,'plain','ask',seed) if 0 else hum(voice)
    if kind=='sigh': y,mo,_=say("h'a",voice,'soft','end',seed);return y,mo,1
    if kind=='huff': y,mo,_=say("h'E-m",voice,'hard','end',seed) if 0 else say("p'E",voice,'hard','end',seed);return y,mo,1
def hum(voice):
    o=VOICE[voice];n=360;x=np.arange(n);e=np.clip(np.minimum(x/60,(n-x)/110),0,1);f0=o['f0']*2**((-1.5*np.exp(-((x-130)/70)**2)+4.5*np.clip((x-150)/200,0,1)**1.4)/12);T=np.stack([f0,e*.7,e*.05,0*e,0*e+4000,0*e+2000,0*e+260,0*e+1000*o['k'],0*e+2200*o['k'],0*e+90,0*e+1,0*e+o['oq'],0*e+o['tilt'],0*e+o['rough']]);T=np.ascontiguousarray(T);y=np.zeros(int(n*SR/1000));L.speak(T.ctypes.data,n,SR,3500,4400,7,y.ctypes.data,len(y));return y,e*.04,1
hp=signal.butter(2,75/(SR/2),'high',output='sos');air=signal.butter(1,2200/(SR/2),'high',output='sos')
def finish(y,db):
    y=signal.sosfilt(hp,y);y=y+signal.sosfilt(air,y)*1.0;b=int(.03*SR);e=np.sqrt(np.convolve(y*y,np.ones(b)/b,'same'));loud=np.sqrt(np.mean(e[e>e.max()*.35]**2));y=y/max(loud,1e-9)*10**((-19+db)/20);y=np.tanh(y/.8)*.8
    a=np.abs(y);i=np.nonzero(a>a.max()*.004)[0];s=max(0,i[0]-60);z=min(len(y),i[-1]+300);y=y[s:z].copy();y[:60]*=np.linspace(0,1,60);q=min(700,len(y)//4);y[-q:]*=np.linspace(1,0,q)**1.5;return y,s
def clap(i):
    """one clap of two hands: the slap of the skin (two or three knocks within a millisecond and a half), the pocket of air between the palms ringing for a hundredth of a second, and the road giving a little of it back"""
    r=np.random.default_rng(900+i);n=int(.16*SR);x=np.arange(n)/SR;y=np.zeros(n);f0=[1050,1320,860,1580,1180,980][i];cup=[.9,.6,1.2,.45,.8,1.][i]
    for d,g in ((0,1),(r.uniform(.0004,.0009),.6),(r.uniform(.001,.0017),.35)):
        t=np.maximum(x-d,0);on=x>=d;w=r.standard_normal(n)
        y+=g*on*(signal.sosfilt(signal.butter(2,[1800/(SR/2),7200/(SR/2)],'band',output='sos'),w)*np.exp(-t/.0028)*.9+signal.sosfilt(signal.butter(2,[f0*.72/(SR/2),f0*1.35/(SR/2)],'band',output='sos'),w)*np.exp(-t/.0085)*2.2*cup+np.sin(2*np.pi*f0*.31*t)*np.exp(-t/.006)*.25*cup)
    z=y.copy()
    for d,g in ((.011,.16),(.019,.12),(.031,.09),(.047,.05)): k=int(d*SR);z[k:]+=signal.lfilter([.45],[1,-.55],y[:-k])*g
    return z*np.minimum(1,(n-np.arange(n))/2000)
STEP=30;D='0123456789abcdefghijklmnopqrstuvwxyz'
def mouth(m,s,n):
    m=m[int(s/SR*1000):];return ''.join(D[int(np.clip((m[min(i,len(m)-1)] if len(m) else 0)*35,0,35))] for i in range(0,int(n/SR*1000)+STEP,STEP))
if __name__=='__main__':
    parts=[np.zeros(int(.1*SR))];at=len(parts[0]);LUA=[];tot=0;GAP=int(.05*SR);loud={}
    def put(y,m,ns,db):
        global at,tot;y,s=finish(y,db);a=at;parts.append(y);parts.append(np.zeros(GAP));at+=len(y)+GAP;tot+=1;return '{ %.4f, %.4f, %d, "%s" }'%(a/SR,len(y)/SR,ns,mouth(m,s,len(y)))
    for vi,v in enumerate(VOICE):
        r=np.random.default_rng(100+vi);go,en,ak=r.permutation(GO)[:10],r.permutation(END)[:3],r.permutation(ASK)[:3];LUA.append(f'\t{v} = {{')
        for tn in TONE: LUA.append(f'\t\t{tn} = {{');[LUA.append(f'\t\t\t{how} = {{ '+', '.join(put(*say(w,v,tn,'end' if how=='fin' else how,0),TONE[tn]['db']) for w in ws)+' },') for how,ws in(('go',go),('fin',en),('ask',ak))];LUA.append('\t\t},')
        LUA.append('\t\tsounds = { '+', '.join(f'{q} = '+put(*noise(q,v,1),-3 if q in('sigh','hum') else 0) for q in('laugh','hum','sigh','huff'))+' },');LUA.append('\t},')
    C=[]
    for i in range(6): y=clap(i);y=y/np.abs(y).max()*.62;C.append('{ %.4f, %.4f }'%(at/SR,len(y)/SR));parts+=[y,np.zeros(GAP)];at+=len(y)+GAP
    x=np.concatenate(parts);wavfile.write('build/audio/folk.wav',SR,(np.clip(x,-1,1)*32767).astype(np.int16))
    subprocess.check_call(['ffmpeg','-v','error','-y','-i','build/audio/folk.wav','-c:a','libvorbis','-q:a','4','-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact','assets/audio/folk.ogg'])
    open('src/shared/FolkWords.luau','w').write('\n'.join(['--!nocheck','-- GENERATED by audio/folk_voice.py. Do not edit. The words of the made-up language in assets/audio/folk.ogg: { start, length, syllables, how far the mouth is open every 30 ms (0..9a..z) }.','return { file = "folk", step = 0.03, voices = {']+LUA+['}, claps = { '+', '.join(C)+' } }','']))
    print(tot,'words and noises,',round(len(x)/SR,1),'s,',os.path.getsize('assets/audio/folk.ogg')//1024,'KB')
