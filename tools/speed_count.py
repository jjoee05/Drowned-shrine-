#!/usr/bin/env python3
"""python3 tools/speed_count.py <deploy log> [map ...] : what a built map costs to draw, with the real triangle counts of an upload (gh run view <id> --log > file): the picture and one shadow, before and with Shared/SpeedPlan (casts, sight), seen from where one works. Owner: characters."""
import json,re,sys,os,math
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));T={}
for l in open(sys.argv[1],errors='ignore'):
    m=re.search(r'Z (\S+)\s+pieces (\d+) max tris on screen\s+(\d+)',l)
    if m: T[m[1]]=int(m[3])/max(int(m[2]),1)
def casts(big,small,tall,over,away):
    if away<0: return big>3 and tall>.3
    if over<.45 or (tall<.14 and over<1.2): return False
    if away>14 and tall<big*.2 and over<3: return False
    if away>80: return big>10
    if away>45: return big>6
    return big>1.6 or (away<12 and big>.7)
def sight(big,tall,k): return big*k*(.45 if tall<.35 else 1)
for m in sys.argv[2:] or ['Area_road','Area_road2','Area_road3','Street','Shop3','Shop4','Shop6']:
    if not os.path.exists(f'build/maps/{m}.json'): continue
    M=json.load(open(f'build/maps/{m}.json'));K=[(k['name'],k['cf'][:3]) for k in M['markers']];S=[c for n,c in K if n in('Customer','Till') or n.startswith('Bench') or 'Spawn' in n];night=not S;S=S or [K[0][1]];g=min(s[1] for s in S);at=next((c for n,c in K if n in('Till','PlayerSpawn1','Customer')),S[0]);D={};a=[0]*8;n=[0]*8
    for p in M['parts']:
        t=T.get((p.get('e') or '').split('__')[0],12);z=p['z'];big,small=max(z),min(z);c=p['c'];tall=sum(abs(c[6+i])*z[i] for i in range(3));over=c[1]+tall/2-g;away=min(math.hypot(c[0]-s[0],c[2]-s[2]) for s in S) if not night else -1;d=math.dist(c[:3],at)-big/2;a[0]+=t;n[0]+=1
        old=p['m'] not in('Neon','Glass') and p['t']<.3 and big>=.22;new=old and not re.search(r'^(floor_|cover_|surf_foot|town_flags|town_joint|town_drift|grass_)|_moss|_leaf_',p.get('e') or '') and casts(big,small,tall,over,away)
        if old: a[1]+=t;n[1]+=1
        if new: a[2]+=t;n[2]+=1;D[(p.get('e') or '?').split('__')[0]]=D.get((p.get('e') or '?').split('__')[0],0)+t
        for i,k in enumerate((60,45,30)):
            if d<max(24,sight(big,tall,k)): a[3+i]+=t;n[3+i]+=1
        if new and d<max(24,sight(big,tall,45)): a[6]+=t;n[6]+=1
    f=lambda i:f'{a[i]/1e6:.2f} M ({n[i]})'
    print(f"{m:11} picture {f(0)} -> sight 60: {f(3)}, 45: {f(4)}, 30: {f(5)} | one shadow {f(1)} -> {f(2)}, with sight 45 {f(6)}\n            dearest shadows left: "+", ".join(f"{k} {v/1e3:.0f}k" for k,v in sorted(D.items(),key=lambda x:-x[1])[:14]))
