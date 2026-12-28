#!/usr/bin/env python3
"""python3 tools/sound_tour.py out.mp4 : the finished sounds one after another with their names on screen, for people with ears. Owner: furnace chat."""
import re,sys,os,subprocess,numpy as np
from PIL import Image,ImageDraw,ImageFont
from scipy.io import wavfile
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));S=open('src/shared/gen/Sounds.luau').read();SR=44100;C={};T='build/audio/tour';os.makedirs(T,exist_ok=True)
def rd(f):
    if f not in C:C[f]=np.frombuffer(subprocess.run(['ffmpeg','-v','error','-i',f'assets/audio/{f}.ogg','-f','f32le','-ac','2','-ar',str(SR),'-'],stdout=subprocess.PIPE).stdout,np.float32).reshape(-1,2)
    return C[f]
R={m[0]:(m[1],float(m[2]),float(m[3])) for m in re.findall(r'(\w+) = \{ file = "(\w+)", start = ([\d.]+), len = ([\d.]+)',S)}
def g(n,l=None,o=0):f,a,L=R[n];return rd(f)[int((a+o)*SR):int((a+min(L,(l or L)+o))*SR)]
STEPS=[('In the shop',['bell_door','door_close','step_wood_1','step_wood_2','step_wood_3','clock_tick','bell_counter_1','paper_1','quill_2','coins_1','teacup','cat_meow_1']),('At the bench',['chop_1','saw_1','carve_1','carve_3','creak_2','crack_1','wax_seal']),('The furnace',['forge_bellows','forge_gulp','forge_ptoo','forge_brand','forge_quench']),('Magic',['cast_care','cast_power','cast_precision','cast_luck','cast_nature','cast_mischief','cast_fire','cast_storm','cast_hushed','ward_up','ward_break','wand_fizzle','explode_1']),
 ('How people talk: Pip',['v_pip_1','v_pip_4','v_pip_2','v_pip_5','v_pip_3']),('Ambrose',['v_ambrose_3','v_ambrose_1','v_ambrose_6','v_ambrose_2','v_ambrose_5']),('Brack',['v_brack_2','v_brack_5','v_brack_1','v_brack_4']),('A Hushed',['v_hushed_1','v_hushed_5','v_hushed_3','v_hushed_2']),('Creatures',['owl_1','crow_1','troll_laugh','unicorn_neigh','serpent_hiss_1','wight_screech_1','phoenix_sing','dragon_roar_1']),('Big moments',['sting_sold','sting_wrong','reveal_good','sting_hushed','sting_legend'])]
F=lambda s:ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf',s);aud=[];lst=[];n=0
def card(a,b,x,gap=.25):
    global n;im=Image.new('RGB',(960,540),'#1a130e');d=ImageDraw.Draw(im);d.text((480,200),a,font=F(30),fill='#b98a4a',anchor='mm');d.text((480,280),b,font=F(52),fill='#f0dfb8',anchor='mm');p=f'{T}/{n}.png';im.save(p);n+=1;x=np.concatenate([x,np.zeros((int(gap*SR),2))]);aud.append(x);lst.append((os.path.abspath(p),len(x)/SR))
for t,ns in STEPS:
    for q in ns:
        name=t if q.startswith('v_') else re.sub(r'^(forge|cast|sting)_','',re.sub(r'_\d+$','',q)).replace('_',' ');card('How people talk' if q.startswith('v_') else t,name.replace('How people talk: ',''),g(q,3.4),.02 if q.startswith('v_') and q!=ns[-1] else .28)
for t,q in(('Street','amb_street'),('Shop at night','amb_shop'),('Forest','amb_forest'),('Storm','amb_storm')):x=g(q,4)*2.;w=np.clip(np.minimum(np.arange(len(x)),len(x)-np.arange(len(x)))/SR/.4,0,1);card('Places',t,x*w[:,None])
for t,q,o in(('Title','title',12),('Daytime','day',20),('Night','night',20),('The Hushed','hushed',14),('Mission','mission',24),('Dragon','dragon',24)):x=g(q,9,o);w=np.clip(np.minimum(np.arange(len(x)),len(x)-np.arange(len(x)))/SR/.6,0,1);card('Music',t,x*w[:,None])
a=np.concatenate(aud);wavfile.write(f'{T}/t.wav',SR,(np.clip(a*1.15,-1,1)*32767).astype(np.int16));open(f'{T}/l.txt','w').write(''.join(f"file '{p}'\nduration {d:.4f}\n" for p,d in lst)+f"file '{lst[-1][0]}'\n")
subprocess.check_call(['ffmpeg','-v','error','-y','-f','concat','-safe','0','-i',f'{T}/l.txt','-i',f'{T}/t.wav','-r','15','-c:v','libx264','-crf','30','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-shortest',sys.argv[1]]);print(round(len(a)/SR),'s')
