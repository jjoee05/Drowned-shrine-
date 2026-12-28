from look import *;from body import body
clear();studio((600,800),24)
sp=dict(male=True,age=.85,muscle=.45,weight=.62,height=.45,targets={'nose/nose-scale-horiz-incr':.7,'nose/nose-hump-incr':.8,'nose/nose-scale-vert-incr':.4,'nose/nose-point-down':.4,'ears/*-ear-scale-incr':.6,'chin/chin-prominent-incr':.5,'cheek/*-cheek-bones-incr':.6,'eyes/*-eye-bag-incr':.6})
b=body(sp);print({k:[round(float(x),2) for x in p] for k,p in b['joints'].items()})
m=bpy.data.materials.new('s');m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.75,.5,.38,1);m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value=.5
sel=[i for i,g in enumerate(b['g']) if g in('body','helper-l-eye','helper-r-eye')]
o=mesh('b',b['v'],[b['faces'][i] for i in sel],m)
o.modifiers.new('s','SUBSURF').render_levels=1
shot('/tmp/b1.jpg',(1.2,3.6,-13),(0,2.9,0),30);shot('/tmp/b2.jpg',(1.0,5.1,-4),(0,5.0,0),22)
