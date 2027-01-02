#!/usr/bin/env python3
"""python3 tools/skin_mean.py -> src/shared/SkinMean.luau : the average colour of every photo sheet of Shared/MaterialSet.skins (of the leaf and not of the gap, where there is a mask). client/RealSurfaces lays it UNDER the photo:
if a phone loses or refuses the picture, moss is green and earth is brown, and never white (Jamie, 2 Jan: "things being like white"). Run again when a sheet is changed or added. Owner: characters."""
import re,os,cv2,numpy as np
T='assets/textures/';src=open('src/shared/MaterialSet.luau').read();block=src[src.index('M.skins = {'):];block=block[:block.index('\n} ::')]
L=[]
for k,s in re.findall(r'(\w+) = \{ set = "(\w+)"',block):
    f=next((T+s+'_c'+e for e in('.jpg','.png') if os.path.exists(T+s+'_c'+e)),None)
    if not f: print('no picture here:',k,s);continue
    c=cv2.imread(f)[:,:,::-1].astype(float)/255;a=next((T+s+'_a'+e for e in('.jpg','.png') if os.path.exists(T+s+'_a'+e)),None);w=np.ones(c.shape[:2])
    if a: w=(cv2.resize(cv2.imread(a,0),(c.shape[1],c.shape[0]))>127).astype(float)+1e-6
    lin=np.where(c<=.04045,c/12.92,((c+.055)/1.055)**2.4);m=(lin*w[...,None]).sum((0,1))/w.sum();m=np.where(m<=.0031308,m*12.92,1.055*m**(1/2.4)-.055);L.append((k,'%02x%02x%02x'%tuple(int(round(v*255)) for v in m)))
open('src/shared/SkinMean.luau','w').write('--!strict\n-- Made by tools/skin_mean.py: the average colour of every photo sheet (Shared/MaterialSet.skins), laid under the photo by client/RealSurfaces. Do not edit by hand. Owner: characters.\nreturn {\n'+''.join(f'\t{k} = "{v}",\n' for k,v in L)+'} :: { [string]: string }\n');print(len(L),'sheets',dict(L[:12]))
