from look import *;from body import body;from dress import wizard
import sys
clear();studio((620,860),28)
sp=dict(male=True,age=.9,muscle=.45,weight=.66,height=.45,targets={'nose/nose-scale-horiz-incr':.8,'nose/nose-hump-incr':.8,'nose/nose-scale-vert-incr':.5,'nose/nose-point-down':.4,'ears/*-ear-scale-incr':.7,'chin/chin-prominent-incr':.5,'cheek/*-cheek-bones-incr':.7,'eyes/*-eye-bag-incr':.7,'head/head-scale-horiz-incr':.4,'head/head-scale-vert-incr':.3,'head/head-scale-depth-incr':.4})
b=body(sp)
import skin as K
JJ=b['joints'];ev=b['v'][sorted(b['G']['helper-r-eye'])];er=(ev[:,1].max()-ev[:,1].min())/2
M=dict(skin=K.skin((.60,.36,.26),JJ['EyeR'],b['v'][sorted(b['G']['body'])][b['v'][sorted(b['G']['body'])][:,1]>JJ['Jaw'][1]][:,2].min()),eye=K.eye((.12,.22,.26),(JJ['EyeR'][0],JJ['EyeR'][1],er)),coat=K.cloth('coat',(.115,.035,.085)),waistcoat=K.cloth('waistcoat',(.40,.20,.045),'linen'),trousers=K.cloth('trousers',(.085,.07,.055)),leather=K.cloth('leather',(.12,.055,.025),'leather'),felt=K.cloth('felt',(.065,.028,.055),'felt'),hair=K.hair((.50,.47,.43)),brass=K.brass())
J=b['joints']
uvs=b['uv'];sel=[i for i,g in enumerate(b['g']) if g=='body' and (b['v'][b['faces'][i]].mean(0)[1]>J['Neck'][1]-.45 and abs(b['v'][b['faces'][i]].mean(0)[0])<.45 or abs(b['v'][b['faces'][i]].mean(0)[0])>.5 and b['v'][b['faces'][i]].mean(0)[1]<J['HandR'][1]+.25)]
mesh('b',b['v'],[b['faces'][i] for i in sel],M['skin'],uvs,[b['fuv'][i] for i in sel]).modifiers.new('s','SUBSURF').render_levels=1
mesh('e',b['v'],[f for f,g in zip(b['faces'],b['g']) if g in('helper-l-eye','helper-r-eye')],M['eye'])
P=wizard(b);print({p.name:sum(len(q)-2 for q in p.f) for p in P},sum(sum(len(q)-2 for q in p.f) for p in P))
for p in P:
    o=mesh(p.name,p.v,p.f,M[p.mat])
    if p.uv:
        l=o.data.uv_layers.new(name='uv');k=0
        for q in p.uv:
            for c in q: l.data[k].uv=c;k+=1
shot('/tmp/b1.jpg',(1.6,3.9,-15),(0,3.35,0),30);shot('/tmp/b2.jpg',(1.3,5.3,-5),(0.05,5.2,0),26)
