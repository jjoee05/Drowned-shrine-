#!/usr/bin/env python3
"""python3 tools/hall_folk_shot.py : stands the Clerk and the six of the hall (Shared/ClerkWords, HallFolkWords), posed by the game's own code, in the built hall -> build/maps/HallPeople.json; then tools/render.mjs map HallPeople --light inside ...
First: lune run world/build Area_hall, python3 tools/folk_bones.py. Painted colours only, nothing in their hands. Preview, not Roblox. Owner: front."""
import json,re,subprocess,sys,numpy as np
sys.argv=['x','HallPeople','Street','1','100x100','/tmp/x.jpg']
src=open('tools/day_film.py').read();T={5126:('f4',4),5121:('u1',1),5123:('u2',2),5125:('u4',4)};K={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
import struct,os
exec(src[src.index('def body(who)'):src.index("DARK=dict")])
SHEET={'Tweed':'cloth_tweed','Felt':'cloth_felt','Linen':'cloth_linen','Straw':'cloth_linen','Knit':'cloth_knit','Leather':'room_s_hide','Hair':'cloth_hair','Skin':'cloth_grain'}
def cf(c):M=np.eye(4);M[:3,3]=c[:3];M[:3,:3]=np.array(c[3:12]).reshape(3,3);return M
W=open('src/shared/HallFolkWords.luau').read();L=[]
for m in re.finditer(r'\{ id = "(\w+)", who = "(\w+)".*?at = \{ ([-\d.]+), ([-\d.]+) \}.*?face = \{ ([-\d.]+), ([-\d.]+) \}.*?anim = "(\w+)"',W):L.append((m[2],*map(float,m.groups()[2:6]),m[7]))
L.append((re.search(r'WHO = "(\w+)"',open('src/shared/ClerkWords.luau').read())[1],12,12.6,4,6,'talk'))
if os.environ.get('MATES'): # the four players as others see them (tools/player_bodies.py), side by side before the hearth; MATES=1 from the front, 2 from behind
    L=[(f'mate{i+1}',-3.6+2.4*i,70,-3.6+2.4*i,60 if os.environ['MATES']=='1' else 80,'idle') for i in range(4)]
if os.environ.get('THREE'):L=[('mate2',38,44,38,40,'tradesit'),('mate3',-43.5,52.4,-43.5,44,'idle'),('mate4',-23.4,16.2,-19,12,'bow' if os.environ['THREE']=='2' else 'idle')] # the stand-ins of the owner's test hall (server/HallMates)
if os.environ.get('WHO'): # WHO=rafe,fred,... : anybody, side by side before the hearth
    Q=os.environ['WHO'].split(',');L=[(w,(i-(len(Q)-1)/2)*2.2,66,(i-(len(Q)-1)/2)*2.2,56,'idle') for i,w in enumerate(Q)]
TR=os.environ.get('TRADE') # sit | seal | shake | arms (the four with an arm up): two players at the first trading table and one bent to a case, in the poses of client/HallPose
if TR:L=[('mate1',44,45,44,51,'trade'+TR),('mate2',44,51,44,45,'trade'+('sit' if TR=='seal' else TR)),('mate4',-25.6,16.2,-29.4,16.2,'casepeer')]
if TR=='arms':L=[(f'mate{i+1}',-3.9+2.6*i,70,-3.9+2.6*i,60,a) for i,a in enumerate(('wave','point','cheer','offer'))]
TIME=dict(wave=.6,point=.8,cheer=.7,offer=.9,tradesit=3.,tradeseal=.66,tradeshake=1.05,casepeer=2.)
json.dump([dict(who=w,anim=a,times=[TIME[a]],seed=3+i,look=[0,3.75,-3.8] if a=='casepeer' else [0,4.35,-5.6] if a=='tradeshake' else [0,3.1,-2.5],attrs=dict(SeatHeight=2.08),before=['idle' if a[:5]!='trade' else 'tradesit',3]) for i,(w,_,_,_,_,a) in enumerate(L)] if TR else [dict(who=w,anim=a,times=[7.0 if not os.environ.get('MATES') else 5.],seed=i*3+2 if not os.environ.get('MATES') else (i+1)*101,look=[.3,4.8,-6]) for i,(w,_,_,_,_,a) in enumerate(L)],open('/tmp/hf_in.json','w'))
subprocess.run(['../bin/lune','run','tools/folk_pose','/tmp/hf_in.json','/tmp/hf_out.json'],check=True)
P=json.load(open('/tmp/hf_out.json'));base=json.load(open('build/maps/Area_hall.json'));raw=[]
for (who,x,z,fx,fz,a),fr in zip(L,P):
    d=np.array([fx-x,0,fz-z],float);d/=np.linalg.norm(d);R=np.eye(4);R[:3,2]=-d;R[:3,1]=[0,1,0];R[:3,0]=np.cross([0,1,0],-d);R[:3,3]=[27500+x,.4 if a=='sitdoze' else 0,4000+z]
    pose=fr[0];j,acc,names,ibm=body(who+('_far' if os.environ.get('FAR') else ''));M=np.stack([R@cf(pose[n])@ibm[i] if n in pose else np.eye(4) for i,n in enumerate(names)])
    for m in j['meshes']:
        at=m['primitives'][0]['attributes'];p=acc(at['POSITION']);q=acc(at['NORMAL']);J=acc(at['JOINTS_0']).astype(int);w=acc(at['WEIGHTS_0']);c=acc(at['COLOR_0'])[:,:3]/255. if 'COLOR_0' in at else np.ones((len(p),3))*.7
        A=np.einsum('vk,vkij->vij',w/np.maximum(w.sum(1,keepdims=True),1e-6),M[J]);p=np.einsum('vij,vj->vi',A[:,:3,:3],p)+A[:,:3,3];q=np.einsum('vij,vj->vi',A[:,:3,:3],q);q/=np.maximum(np.linalg.norm(q,axis=1,keepdims=True),1e-6)
        ix=acc(m['primitives'][0]['indices']).ravel().astype(int);raw.append(o:=dict(p=p[ix].ravel().round(4).tolist(),n=q[ix].ravel().round(3).tolist(),c=c[ix].ravel().round(3).tolist(),kind=m['name'].split('_')[-1],piece=m['name']))
        kd=m['name'].split('_')[-1]
        if 'TEXCOORD_0' in at and kd in SHEET:o['u']=acc(at['TEXCOORD_0'])[ix].ravel().astype(float).round(4).tolist();o['sheet']=SHEET[kd] # the weave client/PeopleCloth lays
base['beasts']=[{'raw':raw}];N='HallTrade_'+TR if TR else 'HallWho' if os.environ.get('WHO') else 'HallThree' if os.environ.get('THREE') else 'HallMates' if os.environ.get('MATES') else 'HallPeople';base['name']=N;json.dump(base,open(f'build/maps/{N}.json','w'));print(len(L),'people',sum(len(r['p']) for r in raw)//9,'triangles')
