#!/usr/bin/env python3
"""python3 tools/folk_paths.py : do customers walk through things? Every way in, up the queue and out, at the three carts of the forest road, at the wagon in the Lane and into the shops (as server/Cast.path leads them), against every part that stands between knee and head in the built maps (build/maps). Owner: characters."""
import json,numpy as np,sys,os,collections
LANE=-14.9;CLEAR=.45;bad=0
load=lambda n:json.load(open(f'build/maps/{n}.json'))
def solids(d):
    o=[]
    for p in d['parts']:
        c=np.array(p['c'],float);z=np.array(p['z'],float);R=c[3:].reshape(3,3);h=np.abs(R)@z/2;n=p.get('e') or p['m']
        if c[1]+h[1]<1.4 or c[1]-h[1]>4.6 or p.get('t',0)>=.99 or max(h[0],h[2])>9 or any(w in n.lower() for w in('fern','tuft','leaf','leaves','weed','grass','ivy','glass','water','bush','branch','floor_','cover_','room_wall')): continue # room_wall: one piece, with the doorway in it
        if any(w in n for w in('birch','oak','tree','fir_','pine','signpost')): z=np.array([.9,z[1],.9]);h=z/2;R=np.eye(3) # its trunk, not its crown or its boards
        o.append((n,c[:3],z,R,h))
    return o
def gap(L,s):
    n,c,z,R,h=s;q=np.stack([L[:,0]-c[0],np.zeros(len(L)),L[:,1]-c[2]],1)
    if abs(R[1,1])>.9: q=q@R;h=z/2
    return np.hypot(np.maximum(np.abs(q[:,0])-h[0],0),np.maximum(np.abs(q[:,2])-h[2],0)).min()
def walk(pts): return np.concatenate([a+(b-a)*np.linspace(0,1,max(2,int(np.linalg.norm(b-a)*8)))[:,None] for a,b in zip(pts[:-1],pts[1:])])
def path(M,a,b,road,inside): # server/Cast.path
    r=[];V=np.array
    if inside:
        d=M['Door'];A,B=V([d[0],d[1]-4]),V([d[0],d[1]+4]);fi,ti=a[1]>d[1]+.5,b[1]>d[1]+.5
        if fi!=ti: r=[A,B] if ti else [B,A]
    if road and abs(b[0]-a[0])>22: r+=sorted([M[f'WalkA{i}'] for i in range(1,7) if (M[f'WalkA{i}'][0]-a[0])*(M[f'WalkA{i}'][0]-b[0])<0 and abs(M[f'WalkA{i}'][0]-b[0])>9 and abs(M[f'WalkA{i}'][0]-a[0])>5],key=lambda p:abs(p[0]-a[0]))
    if not road and abs(b[0]-a[0])>22:
        s=np.sign(b[0]-a[0]);en=len(r)==2 and r[0][1]<r[1][1];le=len(r)==2 and not en;dest=r[0] if en else b;st=r[1] if le else a;i=2 if le else 0
        if abs(dest[1]-LANE)>1.2: r.insert(i,V([dest[0]-s*5,LANE]))
        if abs(st[1]-LANE)>1.2: r.insert(i,V([st[0]+s*5,LANE]))
    return walk([a]+r+[b])
for name,maps,road,inside in [(f'Area_road{i}',[f'Area_road{i}'],1,0) for i in('','2','3')]+[('wagon in the Lane',['Shop2','Street'],0,0)]+[(f'Shop{i}',[f'Shop{i}','Street'],0,1) for i in(3,4,5,6)]:
    M={}
    for n in reversed(maps): M.update({m['name']:np.array(m['cf'][:3:2]) for m in load(n)['markers']})
    S=[s for n in maps for s in solids(load(n))];hit=collections.defaultdict(lambda:[9,set()]);Q=['Customer','Queue1','Queue2','Queue3']
    N=[f'WalkA{i}' for i in range(1,7)]
    strolls=[(a+' stroll to '+b+f' {dx:+.1f}',walk([M[a]+[dx,dz],M[b]+[dx,dz]])) for a,b in zip(N[:-1],N[1:]) for dx,dz in((0,0),(0,1.3),(0,-1.3))] if name in('Area_road','Area_road2','Area_road3','wagon in the Lane') else []
    story=[(a,b) for a in('PipSpot','BrackSpot','TansySpot') for b in('Customer','AmbroseSpot')]+[('QueueEnd','PipSpot'),('QueueEnd','BrackSpot'),('QueueStart','TansySpot'),('AmbroseSpot','QueueEnd'),('QueueStart','AmbroseSpot')]
    for a,b in strolls+[(x,q) for x in('QueueStart','QueueEnd') for q in Q]+[('Queue3','Queue2'),('Queue2','Queue1'),('Queue1','Customer'),('Customer','QueueStart'),('Customer','QueueEnd'),('HollowEnter','HollowSpot')]+story:
        if isinstance(b,str): L=path(M,M[a],M[b],road,inside);a=a+' to '+b
        else: L=b;lo,hi=L.min(0)-1,L.max(0)+1
        for s in S:
            c,h=s[1],s[4]
            if c[0]+h[0]<lo[0] or c[0]-h[0]>hi[0] or c[2]+h[2]<lo[1] or c[2]-h[2]>hi[1]: continue
            g=gap(L,s)
            if g<CLEAR: k=(s[0].split('__')[0],round(c[0]),round(c[2]));t=hit[k];t[0]=min(t[0],g);t[1].add(a)
    for k,(g,w) in sorted(hit.items(),key=lambda x:x[1][0]): bad+=1;print(f'{name}: {k[0]} at {k[1]}, {k[2]}: {g:.2f} from '+', '.join(sorted(w)[:3])+(f' and {len(w)-3} more' if len(w)>3 else ''))
print('FOLK PATHS OK' if not bad else f'{bad} things stand in the way');sys.exit(bool(bad))
