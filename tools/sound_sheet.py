#!/usr/bin/env python3
"""python3 tools/sound_sheet.py out.jpg [name,name..]  -> the finished sounds as spectrograms (left to right time, low notes at the bottom), read back out of assets/audio through gen/Sounds.luau, with checks. Owner: furnace chat."""
import re,sys,os,subprocess,numpy as np
from scipy import signal
from PIL import Image,ImageDraw
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));S=open('src/shared/gen/Sounds.luau').read();SR=44100;C={}
def rd(f):
    if f not in C:C[f]=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'assets/audio/{f}.ogg','-f','f32le','-ac','1','-ar',str(SR),'-'],stdout=subprocess.PIPE).stdout,np.float32)
    return C[f]
R={m[0]:(m[1],float(m[2]),float(m[3]),'loop = true' in m[4]) for m in re.findall(r'(\w+) = \{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)([^}]*)\}',S[S.index('regions'):])}
bad=0;info={}
for n,(f,a,l,lp) in R.items():
    x=rd(f)[int(a*SR):int((a+l)*SR)];pk=np.abs(x).max();F=np.abs(np.fft.rfft(x))**2;fr=np.fft.rfftfreq(len(x),1/SR);cen=(F*fr).sum()/F.sum();sub=F[fr<40].sum()/F.sum();info[n]=(l,pk,cen)
    msg=[]
    if len(x)<l*SR-9:msg.append('cut short')
    if pk>.985:msg.append(f'clips {pk:.2f}')
    if pk<.01:msg.append('silent')
    if sub>.35:msg.append(f'{sub*100:.0f}% too low to hear')
    if not lp and abs(x[0])>.12*pk:msg.append('clicks at the start')
    if not lp and np.abs(x[-60:]).max()>.05*pk:msg.append('cut off at the end')
    if lp and abs(x[0]-x[-1])>6*np.abs(np.diff(x)).mean()+.02*pk:msg.append('seam')
    if F[fr>250].sum()/F.sum()<.08:msg.append('a phone will not play it')
    if msg:bad+=1;print(n,', '.join(msg))
print(len(R),'sounds,',bad,'to look at')
if len(sys.argv)>1:
    pick=sys.argv[2].split(',') if len(sys.argv)>2 else list(R)[:60];W,H,N=240,130,6;im=Image.new('RGB',(W*N,H*((len(pick)+N-1)//N)));d=ImageDraw.Draw(im)
    for i,n in enumerate(pick):
        f,a,l,lp=R[n];x=rd(f)[int(a*SR):int((a+l)*SR)];_,_,Z=signal.spectrogram(x,SR,nperseg=1024,noverlap=max(0,1024-max(24,len(x)//(W-10))));Z=10*np.log10(Z+1e-12);Z=np.clip((Z-Z.max()+70)/70,0,1);k=np.geomspace(2,len(Z)-1,H-18).astype(int)[::-1];Z=Z[k]
        c=np.stack([np.clip(Z*2.2,0,1),np.clip(Z*2-.7,0,1),np.clip(.35*np.sin(Z*3.1)+np.clip(Z*4-3,0,1),0,1)],-1);p=Image.fromarray((c*255).astype('uint8')).resize((W-6,H-18));X,Y=i%N*W,i//N*H;im.paste(p,(X+2,Y+15));d.text((X+4,Y+2),f'{n}  {l:.2f}s  {info[n][2]:.0f} Hz',fill='white')
    im.save(sys.argv[1],quality=85)
