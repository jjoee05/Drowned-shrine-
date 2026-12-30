# python3 tools/walk_check.py : jumps in build/film/walk.json (hands, props, eye), and hands or props that come or go while they are in the picture
import json,numpy as np
F=json.load(open('build/film/walk.json'));fr=F['frames'];S=4
def M(c):return np.array(c[:3]),np.array(c[3:12]).reshape(3,3)
def ang(a,b):return np.degrees(np.arccos(np.clip((np.trace(a.T@b)-1)/2,-1,1)))
def seen(f,p,r=0.4):
    c,R=M(f['cam']);l=R.T@(p-c)/S
    if l[2]>-.2:return False
    t=np.tan(np.radians(f['fov']/2));return abs(l[0])<-l[2]*t*16/9+r and abs(l[1])<-l[2]*t+r
runs={}
def note(k,i,v):
    r=runs.setdefault(k,[]);
    if r and i-r[-1][1]<=2:r[-1][1]=i;r[-1][2]=max(r[-1][2],v)
    else:r.append([i,i,v])
def parts(f):
    o={'cam':f['cam']}
    for h in'rl':
        if f.get(h) and isinstance(f[h],dict):p,_=M(f[h]['wrist']);R=np.array(f[h]['pose']['Hand'][3:12]).reshape(3,3);o['hand_'+h]=list(p)+list(R.flatten());A=np.array(f[h]['pose']['Forearm'][3:12]).reshape(3,3);o['arm_'+h]=list(p)+list(A.flatten())
    for n,q in f['props'].items():
        if q[2]>.01:o[n]=q[0]
    return o
prev=None
for i,f in enumerate(fr):
    P=parts(f)
    if prev:
        for k in P:
            if k in prev:
                a,A=M(prev[k]);b,B=M(P[k]);d=np.linalg.norm(a-b)/S;g=ang(A,B)
                if k.startswith('ribbon'):continue
                if d>.22:note(k+' moves',i,d)
                if g>11:note(k+' turns',i,g)
            else:
                p=M(P[k])[0]
                if seen(f,p):note(k+' APPEARS',i,0)
        for k in prev:
            if k not in P and seen(f,M(prev[k])[0]):note(k+' VANISHES',i,0)
    prev=P
for k,r in runs.items():print(k,[(f"{a}-{b}",round(v,2)) for a,b,v in r])
