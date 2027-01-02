#!/usr/bin/env python3
"""python3 tools/duel_shot.py <out.jpg> [WxH] : two of Front's players in the ring of the Guild Hall, mid-spell: one casts, the bolt is on its way, the other stands in guard with his ward up. Real hall, real bodies, real poses. Owner: hands."""
import json,subprocess,sys,os,numpy as np
out=sys.argv[1];WH=sys.argv[2] if len(sys.argv)>2 else '1100x620'
m=json.load(open('build/maps/Area_hall.json'));mk={x['name']:np.array(x['cf'][:3]) for x in m['markers']};A,B=mk['RingA']+[0,0,-3],mk['RingB']+[0,0,3]
ppl=[dict(who='mate1',at=[*map(float,A)],face='RingB',anim='cast',t=.17,attrs={'Guard':1,'Held':'wand','Holding':'wand_e'},look=[0,4.6,-10]),dict(who='mate2',at=[*map(float,B)],face='RingA',anim='idle',t=2.2,attrs={'Guard':.8,'Held':'wand','Holding':'wand_e'},look=[0,4.6,-10])]
q=[dict(who=p['who'],anim=p['anim'],times=[p['t']],seed=i+3,attrs=p['attrs'],look=p['look']) for i,p in enumerate(ppl)];json.dump(q,open('/tmp/dq.json','w'))
subprocess.run(['../bin/lune','run','tools/folk_pose','/tmp/dq.json','/tmp/dp.json'],check=True);F=json.load(open('/tmp/dp.json'))
def part(c,R,size,color,mat='Neon',tr=0,sh='Ball'):return dict(c=[*map(float,c),*map(float,np.array(R).ravel())],s=[*map(float,size)],k=color,m=mat,t=tr,sh=sh)
tpl=next(p for p in m['parts'] if not p.get('e'));
def add(c,R,size,color,mat,tr,shape):
    p={k:v for k,v in tpl.items() if k in KEYS};p.update({CFK:[round(float(x),4) for x in [*c,*np.array(R).ravel()]],SK:[float(x) for x in size],COLK:color,MATK:mat});
    p[TRK]=tr;p[SHK]=shape or 'Block'
    m['parts'].append(p)
CFK,SK,COLK,MATK,TRK,SHK=os.environ.get('K','c,z,k,m,t,s').split(',');KEYS={'c','k','m','r','s','sh','t','z'}
tips=[]
for i,(o,t,f) in enumerate(((A,B,F[0][0]),(B,A,F[1][0]))):
    d=t-o;d[1]=0;d/=np.linalg.norm(d);R=np.stack([np.cross([0,1,0],-d),[0,1,0],-d],1);g=np.array(f['GripR']);G=g[3:12].reshape(3,3);w=R@g[:3]+o;W=R@G
    for a,b,r in((.35,-.35,.085),(-.35,-1.25,.055),(-1.25,-1.95,.035)):
        add(w+W@np.array([0,0,(a+b)/2]),W,[r*2,r*2,abs(a-b)],'6b4426','Wood',0,None)
    tips.append(w+W@np.array([0,0,-2.0]))
a,b=tips;d=(B+np.array([0,4,0])-a);d/=np.linalg.norm(d)
head=a+d*6.2
for s,c,t in((.3,'ffe2b8',0),(.55,'ffa040',.55),(.95,'ff7a1e',.84)): add(head,np.eye(3),[s]*3,c,'Neon',t,'Ball') # client/Missions/_draw bolt: small hot head, halo, tail, its own lamp
for k in range(26): u=k/25; add(head-d*(.15+u*3.1),np.eye(3),[.30*(1-u)**.8+.03]*3,'ff8a2a','Neon',.25+.7*u,'Ball')
L=next(l for l in m['lights'] if l['kind']=='PointLight'); m['lights'].append({**L,'n':'Bolt','k':'ff8a2a','b':2.6,'r':14,'p':[float(v) for v in head],'sh':False})
ring=mk['Ring']
for p in m['parts']:
    if str(p.get('e','')).startswith('straw_man__') and np.hypot(*(np.array(p['c'])[[0,2]]-ring[[0,2]]))<13:
        n=min((1,2,3),key=lambda n:np.hypot(*(np.array(p['c'])[[0,2]]-mk['Straw%d'%n][[0,2]]))); p['c'][0]-=11.05-(ring[0]-mk['Straw%d'%n][0])
add(a,np.eye(3),[.2]*3,'ffb45a','Neon',.1,'Ball')
json.dump(m,open('build/maps/Area_hallduel.json','w'))
mid=(A+B)/2;json.dump([dict(map='Area_hallduel',cam=[float(mid[0]+12.5),6.2,float(mid[2]-4.5)],at=[float(mid[0]-1),3.3,float(mid[2]+.6)],fov=62,people=ppl)],open('/tmp/ds.json','w'))
subprocess.run(['python3','tools/folk_lane.py','/tmp/ds.json',out,'1',WH],check=True)
