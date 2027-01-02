#!/usr/bin/env python3
"""python3 tools/folk_paths.py : do customers on the forest road walk through the cart, the barrel, the crate, the stump or the signpost? Every way in, up the queue and out, at all three carts (build/maps/Area_road*.json), against what stands there. Owner: characters."""
import json,numpy as np,sys
TILL={1:(-2.8,-4.3),2:(-1.8,-4.7),3:(9.3,-11.2)}
# x, z, half width, half depth in the pitch's own numbers (world/lib/road.luau)
THINGS={1:dict(cart=(0,-6.6,2.65,1.15),barrel=(-3.9,-7,.9,.9),crate=(4,-7.1,1,1),stump=(-7,-5.9,1,1),post=(11.5,-9.5,.5,.5),lantern=(12.6,-8.2,.3,.3)),
 2:dict(cart=(1.4,-7.4,5.15,1.55),barrel=(-5.4,-9.4,.9,.9),crate=(7.4,-9.2,1,1),stump=(-7,-5.9,1,1),post=(11.5,-9.5,.5,.5),lantern=(12.6,-8.2,.3,.3)),
 3:dict(wagon=(3,-7,5.6,3),barrel=(-2.5,-10.2,.9,.9),crate=(14.6,-9.9,1,1),stump=(-7,-5.9,1,1),post=(17.5,-9.5,.5,.5),lantern=(18.6,-8.2,.3,.3))}
bad=0
for s in(1,2,3):
    M={m['name']:np.array(m['cf'][:3:2]) for m in json.load(open(f"build/maps/Area_road{'' if s==1 else s}.json"))['markers']};o=M['Till']-TILL[s];P={k:v-o for k,v in M.items()}
    W=[(a,b) for a in('QueueStart','QueueEnd') for b in('Customer','Queue1','Queue2','Queue3')]+[('Queue3','Queue2'),('Queue2','Queue1'),('Queue1','Customer'),('Customer','QueueStart'),('Customer','QueueEnd'),('HollowEnter','HollowSpot')]
    for a,b in W:
        L=P[a]+(P[b]-P[a])*np.linspace(0,1,600)[:,None]
        for n,(x,z,w,d) in THINGS[s].items():
            g=np.hypot(np.maximum(np.abs(L[:,0]-x)-w,0),np.maximum(np.abs(L[:,1]-z)-d,0)).min()
            if g<.75: bad+=1;print(f'cart {s}: {a} to {b} passes {g:.2f} from the {n}')
    Q=[P[k] for k in('Customer','Queue1','Queue2','Queue3')];g=min(np.linalg.norm(Q[i]-Q[j]) for i in range(4) for j in range(i));print(f'cart {s}: nearest two in the queue {g:.1f} studs')
print('FOLK PATHS OK' if not bad else f'{bad} ways go through something');sys.exit(bool(bad))
