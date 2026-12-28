import sys;sys.path.insert(0,'people')
from make import *
spec=dict(male=True,age=.8,muscle=.5,weight=.55,height=.55,targets={'nose/nose-scale-horiz-incr':.3,'nose/nose-hump-incr':.5})
b=body(spec);names=sorted(b['W']);Wb=np.stack([b['W'][k] for k in names],1)
items=[('suit','outfit/toigo_male_suit_tie_and_jacket'),('beard','facial_hair/beard_viking'),('tash','facial_hair/moustache_viking'),('hair','hair/short02'),('eyes','eyes/high-poly'),('brow','eyebrows/eyebrow006'),('shoes','shoes/toigo_ankle_boots_male')]
P=[];hide=set()
for n,i in items:
    q=fit(b,i);hide|=set(q['hide']) if n in('suit','shoes') else set();P.append(part(n,q['v'],q['f'],q['fuv'],q['uv'],q['W'],q['names'],n));print(n,len(q['v']),len(P[-1]['i'])//3,q['v'].min(0).round(2),q['v'].max(0).round(2),len(q['hide']))
sel=[i for i,g in enumerate(b['g']) if g=='body' and not any(x in hide for x in b['faces'][i])]
P.append(part('skin',b['v'],[b['faces'][i] for i in sel],[b['fuv'][i] for i in sel],b['uv'],Wb,names,'skin'));print('skin',len(P[-1]['i'])//3)
import pickle;pickle.dump((P,b['joints']),open('/tmp/wz/p.pkl','wb'))
