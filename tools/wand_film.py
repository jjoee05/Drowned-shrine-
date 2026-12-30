# python3 tools/wand_film.py : build/film/making_a_wand.mp4 out of the six scenes (carve, core, play, flick, hands), with their sound and the day's music
import subprocess,os
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../build/film'))
seg=[('carve',0,16.8,1),('core',.3,13.9,.8),('play',0,26.9,1),('flick',.3,13.1,.8),('play',27.67,31.9,1),('hands',.8,13.8,1.6)]
a=[];f=[];T=0
for i,(n,s,e,g) in enumerate(seg):
    d=e-s;T+=d;a+=['-ss',f'{s}','-t',f'{d:.3f}','-i',n+'.mp4','-ss',f'{s}','-t',f'{d:.3f}','-i',n+'.wav']
    fo=1.0 if i==5 else .3
    f.append(f'[{2*i}:v]fps=30,format=yuv420p,setsar=1,fade=t=in:d=0.3,fade=t=out:st={d-fo:.2f}:d={fo}[v{i}];[{2*i+1}:a]aresample=44100,aformat=channel_layouts=stereo,volume={g},apad,atrim=0:{d:.3f},afade=t=in:d=0.15,afade=t=out:st={d-fo:.2f}:d={fo}[a{i}]')
a+=['-ss','94.87','-t',f'{T:.3f}','-i','../../assets/audio/music1.ogg']
f.append(''.join(f'[v{i}][a{i}]' for i in range(6))+'concat=n=6:v=1:a=1[v][s]')
f.append(f'[12:a]aresample=44100,aformat=channel_layouts=stereo,volume=0.28,afade=t=in:d=2,afade=t=out:st={T-3:.1f}:d=3[m];[s][m]amix=inputs=2:normalize=0,alimiter=limit=0.95[o]')
subprocess.run(['ffmpeg','-v','error','-y',*a,'-filter_complex',';'.join(f),'-map','[v]','-map','[o]','-c:v','libx264','-crf','21','-preset','fast','-pix_fmt','yuv420p','-c:a','aac','-b:a','160k','-movflags','+faststart','making_a_wand.mp4'],check=True);print(round(T,1),'s')
