#!/usr/bin/env python3
"""python3 tools/speed_count.py [map ...] : what a built map costs to draw: triangles, how many of them again for every shadow, before and with Shared/SpeedPlan.casts, and its lamps. Local shapes are not thinned (no meshoptimizer here), so compare, do not quote. Owner: characters."""
import json,glob,sys,os,collections,math
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));T={}
for f in glob.glob('build/geo/*.json'):
    d=json.load(open(f))
    for p in d.get('pieces',[]):
        v,ix=p.get('p') or [],p.get('i') or p.get('ix') or [];T[d['name']+'__'+str(p.get('id'))]=(len(ix) or len(v)//3)//3
def casts(big,small,tall,over,away):
    if over<.45 or (tall<.14 and over<1.2): return False
    if away>80: return big>10
    if away>45: return big>6
    return big>1.6 or (away<12 and big>.7)
for m in sys.argv[1:] or ['Area_road','Area_road2','Area_road3','Street','Shop1','Shop2','Shop3','Shop4','Shop5','Shop6']:
    if not os.path.exists(f'build/maps/{m}.json'): continue
    M=json.load(open(f'build/maps/{m}.json'));spots=[k['cf'][:3] for k in M['markers'] if any(x in k['name'] for x in('Customer','PlayerSpawn','Queue','Bench','Counter','Pip'))] or [[0,0,0]];g=min(s[1] for s in spots);all_=old=new=no=nn=0;C=collections.Counter()
    for p in M['parts']:
        t=T.get(p.get('e'),12);all_+=t;z=p['z'];big,small=max(z),min(z)
        if p['m'] in('Neon','Glass') or p['t']>=.3 or big<.22: continue
        c=p['c'];tall=sum(abs(c[6+i])*z[i] for i in range(3));over=c[1]+tall/2-g;away=min(math.hypot(c[0]-s[0],c[2]-s[2]) for s in spots);old+=t;no+=1
        if casts(big,small,tall,over,away): new+=t;nn+=1;C[p.get('e')]+=t
    print(f"{m:11} {len(M['parts']):5} parts {all_/1e6:.2f} M triangles; in each shadow {old/1e6:.2f} M ({no} parts) -> {new/1e6:.2f} M ({nn}); lamps {len(M['lights'])}, with a shadow {sum(1 for l in M['lights'] if l.get('sh'))}; dearest left {[(k,round(v/1e3)) for k,v in C.most_common(3)]}")
