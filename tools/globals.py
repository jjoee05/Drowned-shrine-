#!/usr/bin/env python3
"""python3 tools/globals.py [file ..]  -> names that are used but never defined, in the client, shared and server code (what "Shared is nil" is before it happens). Needs luau-lsp in ../bin. Owner: furnace chat."""
import subprocess,sys,re,glob
KNOWN=set('game workspace script Instance Vector3 Vector2 CFrame Color3 UDim UDim2 Enum task TweenInfo Ray RaycastParams OverlapParams NumberSequence NumberSequenceKeypoint NumberRange ColorSequence ColorSequenceKeypoint BrickColor Rect Region3 Random Font DateTime Content PhysicalProperties PathWaypoint warn tick time wait spawn delay shared plugin UserSettings settings elapsedTime SharedTable Axes Faces FloatCurveKey'.split())
fs=sys.argv[1:] or [f for f in glob.glob('src/**/*.luau',recursive=True) if '/gen/' not in f]
tmp=[];import tempfile,os,shutil
d=tempfile.mkdtemp();back={}
for i,f in enumerate(fs): # --!nocheck files would be skipped: read them as nonstrict
    q=f'{d}/{i}.luau';open(q,'w').write(re.sub(r'^--!(nocheck|strict|nolint.*)$','--!nonstrict',open(f).read(),flags=re.M));back[str(i)]=f;tmp.append(q)
o=subprocess.run(['../bin/luau-lsp','analyze']+tmp,capture_output=True,text=True);o=o.stdout+o.stderr;bad=set()
for m in re.finditer(r'/(\d+)\.luau[:(](\d+)[^\n]*?Unknown global \'(\w+)\'',o):
    if m[3] not in KNOWN:bad.add((back[m[1]],int(m[2]),m[3]))
shutil.rmtree(d)
for f,l,n in sorted(bad):print(f'{f}:{l} {n}')
print(f'{len(fs)} files,',len(bad),'undefined names' if len(bad)!=1 else 'undefined name');sys.exit(1 if bad else 0)
