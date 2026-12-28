# python3 tools/craft_join.py out.mp4 : joins build/cut/a..g.mp4 (rendered by tools/craft_film.mjs) with build/film/craft.wav
import subprocess,sys
n='abcdefg';L=[452/24,268/24,58/24,46/24,212/24,88/24,85/24];X=.33;f='';off=0
for i in range(7):f+=f'[{i}:v]settb=AVTB,fps=24,format=yuv420p[v{i}];'
p='v0'
for i in range(1,7):
    off+=L[i-1]-X;f+=f'[{p}][v{i}]xfade=transition=fade:duration={X}:offset={off:.3f}[x{i}];';p=f'x{i}'
T=off+L[6];f+=f'[{p}]fade=in:0:14,fade=out:st={T-1.3:.2f}:d=1.3[o]'
subprocess.run(['ffmpeg','-v','error','-y',*sum([['-i',f'build/cut/{c}.mp4'] for c in n],[]),'-i','build/film/craft.wav','-filter_complex',f,'-map','[o]','-map','7:a','-c:v','libx264','-crf','23','-preset','medium','-maxrate','5M','-bufsize','10M','-c:a','aac','-b:a','160k','-movflags','+faststart','-shortest',sys.argv[1]],check=True);print(round(T,2),'s')
