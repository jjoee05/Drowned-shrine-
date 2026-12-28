#!/usr/bin/env python3
"""python3 tools/look_maps.py [size]  Runs src/shared/SurfaceGen.luau (the game's own code) and saves its maps as build/look/<kind>_{c,n,r}.png, with the seconds each took. Owner: look."""
import os,subprocess,sys,tempfile,shutil,numpy as np
from PIL import Image
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));n=int(sys.argv[1]) if len(sys.argv)>1 else 512;os.makedirs('build/look',exist_ok=True)
exe=next(p for p in ['../bin/luau','../luaubuild/luau',shutil.which('luau')] if p and os.path.exists(p))
src='local M=(function()\n'+open('src/shared/SurfaceGen.luau').read()+'''\nend)()
for _,k in M.kinds do local t=os.clock() local m=M.make(k,%d) t=os.clock()-t
 for _,w in {"color","normal","rough"} do local b=(m::any)[w] local o={} for i=0,buffer.len(b)-4,4 do o[#o+1]=string.format("%%06x",buffer.readu32(b,i)%%16777216) end print(k.." "..w.." "..string.format("%%.2f",t).." "..table.concat(o)) end end'''%n
with tempfile.NamedTemporaryFile('w',suffix='.luau',delete=False) as t:t.write(src)
r=subprocess.run([exe,'--codegen',t.name] if '--codegen' in sys.argv else [exe,t.name],capture_output=True,text=True);os.unlink(t.name);print(r.stderr[-1500:],end='')
for l in r.stdout.splitlines():
    k,w,s,h=l.split(' ');a=np.frombuffer(bytes.fromhex(h),np.uint8).reshape(n,n,3)[:,:,::-1];Image.fromarray(a).save(f'build/look/{k}_{w[0]}.png')
    if w=='color':print(k,s,'s, mean',a.mean((0,1)).round())
