#!/usr/bin/env python3
"""python3 audio/jig.py : Fitch Larkin's jig ("The Lame Heron", our own tune) -> assets/audio/jig.ogg. A fiddle, a lute, a hand drum and a tambourine, all computed (audio/dsp.py): no recordings, nobody's melody. 6/8, one bar a second.
Four taps of the foot (2 s), 24 bars, one last stroke. What the player claps to it: Shared/Jig. Owner: characters."""
import os,sys,subprocess
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));sys.path.insert(0,'audio')
import numpy as np,dsp
from dsp import SR
from scipy.io import wavfile
E=1/6;N=dict(C=0,D=2,E=4,F=6,G=7,A=9,B=11) # in G: every F is sharp
m=lambda s:12*(int(s[-1])+1)+N[s[0]]
A="G4 B4 D5 G5 D5 B4|A4 C5 E5 D5 C5 A4|G4 B4 D5 G5 F5 E5|D5:2 B4 A4:3|G4 B4 D5 G5 D5 B4|C5 E5 G5 E5 D5 C5|B4 D5 B4 A4 C5 F4|G4:3 G4:2 D4"
A2=A.replace("G4:3 G4:2 D4","G4:3 B4 C5 A4").replace("D5:2 B4 A4:3","D5 C5 B4 A4:3")
B="D5 G5 G5 B5 G5 D5|E5 G5 E5 D5 B4 G4|A4 C5 A4 E5 C5 A4|F4 A4 D5 C5 B4 A4|G5 B5 G5 F5 A5 F5|E5 G5 E5 D5 E5 D5|C5 B4 A4 D5 C5 F4|G4:3 B4 A4 G4"
CH="G G A D G E G D G G C C G D G G|G G A D G E G D G G C C G D G G|G G C G A A D D G D C G A D G G".replace('|',' ').split()
TRI=dict(G=(43,55,59,62),A=(45,57,60,64),D=(38,54,57,62),E=(40,55,59,64),C=(48,55,60,64))
if __name__=='__main__':
    dsp.seed(77);L=int(28.5*SR);x=np.zeros((L,2));t0=2.0
    def put(y,t,g,p):
        i=int(t*SR);y=np.asarray(y);y=y[:max(0,L-i)];x[i:i+len(y),0]+=y*g*np.cos((p+1)*np.pi/4);x[i:i+len(y),1]+=y*g*np.sin((p+1)*np.pi/4)
    notes=[];R=np.random.default_rng(5)
    for b,bar in enumerate((A+'|'+A2+'|'+B).split('|')):
        e=0
        for w in bar.split():
            q=w.split(':');d=int(q[1]) if len(q)>1 else 1;lift=.012 if e%3==1 else 0 # the middle one of three comes a hair late: that is what makes people's feet move
            v=.86 if e%3==0 else .60;art='>' if e%3==0 else ''
            notes.append((t0+b+e*E+lift+R.normal(0,.003),d*E-.012-(lift if d==1 else 0),m(q[0]),v+R.normal(0,.03),art));e+=d
        assert e==6,(b,bar)
    notes.append((t0+24,.85,67,.95,'>'))
    s,y=dsp.lead(notes,'violin',1.0);fid=dsp.norm(y,.8)
    s2,y2=dsp.lead([(t0+24,.85,59,.8,'>')],'violin',1.0)
    ir=dsp.room(.5,.006,5200,.7,.5,3);ir=ir[:,0] if ir.ndim>1 else ir
    w=dsp.conv(fid,ir/np.sqrt(np.sum(ir**2)));put(fid,s,1.1,-.12);put(w,s,.18,.25);put(dsp.norm(y2,.5),s2,.4,-.1)
    for h,c in enumerate(CH):
        t=t0+h*.5;T_=TRI[c];put(dsp.lute(T_[0],.4,.8),t,.62,.2)
        for i,n in enumerate(T_[1:]): put(dsp.lute(n,.18,.55),t+2*E+.007*i,.34,.35)
        put(dsp.bigdrum(.4,.6 if h%2==0 else .42,72,.22,.4),t,.34,0);put(dsp.tamb(.2,.35),t+2*E,.10,-.4)
        if h%4==3: put(dsp.tamb(.2,.4),t+E,.08,-.4)
    for i,n in enumerate((43,55,59,62,67)): put(dsp.lute(n,.8,.8),t0+24+.012*i,.7,.2)
    put(dsp.bigdrum(.6,.7,66,.3,.4),t0+24,.4,0)
    for i in range(4): put(dsp.bigdrum(.25,.45,95,.10,.9),i*.5,.42,0) # his boot on the boards
    x=dsp.master(x,-17.);x[-int(.4*SR):]*=np.linspace(1,0,int(.4*SR))[:,None];mono=x.mean(1)
    os.makedirs('build/audio',exist_ok=True);wavfile.write('build/audio/jig.wav',SR,(mono*32767).astype(np.int16))
    subprocess.check_call(['ffmpeg','-v','error','-y','-i','build/audio/jig.wav','-c:a','libvorbis','-q:a','5','-map_metadata','-1','-fflags','+bitexact','-flags:a','+bitexact','assets/audio/jig.ogg'])
    print(round(len(mono)/SR,2),'s',os.path.getsize('assets/audio/jig.ogg')//1024,'KB')
