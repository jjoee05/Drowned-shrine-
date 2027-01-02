#!/usr/bin/env python3
"""python3 tools/folk_ground.py [map ...] : do their feet touch the ground? Walks the customers' ways at the carts (server/Cast.path) and measures, every half stud, how high the real ground lies under the line they are led along. + = they sink in, - = they float. Owner: characters."""
import json,sys,numpy as np
def ground(m):
    G=[p for p in m['parts'] if p.get('s')in('WedgePart',) or (p.get('s') in(None,'Part') and min(p['z'][0],p['z'][2])>5 and not p.get('t',0)>.5)]
    def at(x,z,near):
        best=None
        for p in G:
            c=p['c'];R=np.array(c[3:12]).reshape(3,3);o=np.array(c[:3]);h=np.array(p['z'])/2
            if (x-o[0])**2+(z-o[2])**2>(h@h)+1: continue
            a=R.T@(np.array([x,near+2.2,z])-o);d=R.T@np.array([0,-1.,0]);pl=[(np.eye(3)[i]*s,h[i]) for i in range(3) for s in(1,-1)]
            if p.get('s')=='WedgePart': n=np.array([0,h[2],-h[1]]);n/=np.linalg.norm(n);pl.append((n,0.))
            t0,t1=-1e9,1e9
            for n,q in pl:
                den=n@d;dist=q-n@a
                if abs(den)<1e-9:
                    if dist<0: t0=1e9
                elif den<0: t0=max(t0,dist/den)
                else: t1=min(t1,dist/den)
            if t0<=t1 and 0<=t0<5: y=near+2.2-t0;best=y if best is None else max(best,y)
        return best
    return at
if __name__=='__main__':
    for name in sys.argv[1:] or ['Area_road','Area_road2','Area_road3']:
        m=json.load(open(f'build/maps/{name}.json'));mk={x['name']:np.array(x['cf'][:3]) for x in m['markers']};at=ground(m);bad=[]
        for who in('Customer','Queue1','Queue2','Queue3','QueueStart','QueueEnd','WalkA1','WalkA2','WalkA3','WalkA4','WalkA5','WalkA6'):
            g=at(mk[who][0],mk[who][2],mk[who][1]);0 and print(name,who,mk[who].round(2).tolist(),'ground',None if g is None else round(g,2),'' if g is None else 'off %.2f'%(g-mk[who][1]))
        for a in('QueueStart','QueueEnd'):
            A,B=mk[a],mk['Customer'];way=sorted([mk[f'WalkA{i}'] for i in range(1,7) if (mk[f'WalkA{i}'][0]-A[0])*(mk[f'WalkA{i}'][0]-B[0])<0 and abs(mk[f'WalkA{i}'][0]-B[0])>9 and abs(mk[f'WalkA{i}'][0]-A[0])>5],key=lambda p:abs(p[0]-A[0]));L=[A,*way,B];o=[]
            for p,q in zip(L,L[1:]):
                n=int(np.linalg.norm(q-p)/.5)+1
                for t in np.linspace(0,1,n): r=p+(q-p)*t;g=at(r[0],r[2],r[1]);o.append((np.nan if g is None else g-r[1],r))
            d=np.array([x[0] for x in o]);print(name,a,'-> counter:',len(d),'places; sinks at most %.2f, floats at most %.2f, off by more than .12 in %d %%'%(np.nanmax(d),-np.nanmin(d),100*np.nanmean(np.abs(d)>.12)),'no ground',int(np.isnan(d).sum()))
