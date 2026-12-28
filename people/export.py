"""spec -> one skinned GLB: three meshes (Skin, Cloth, Hair) with baked colour, normal and roughness, on our bone names. Owner: home lead.
python3 export.py <name> [preview]   writes assets/people/<name>.glb, /tmp/<name>_*.jpg"""
import sys,os,json
from look import *;from body import body;import dress,skin as K
from people import SPECS
name=sys.argv[1];S=SPECS[name];OUT='/home/claude/ws/assets/people';os.makedirs(OUT,exist_ok=True)
clear();studio((620,860),28);b=body(S['body']);J=b['joints'];C=S['colors'];ev=b['v'][sorted(b['G']['helper-r-eye'])];er=(ev[:,1].max()-ev[:,1].min())/2;bv=b['v'][sorted(b['G']['body'])]
M=dict(skin=K.skin(C['skin'],J['EyeR'],bv[bv[:,1]>J['Jaw'][1]][:,2].min()),eye=K.eye(C['eye'],(J['EyeR'][0],J['EyeR'][1],er)),coat=K.cloth('coat',C['coat']),waistcoat=K.cloth('waistcoat',C['waistcoat'],'linen'),trousers=K.cloth('trousers',C['trousers']),leather=K.cloth('leather',C['leather'],'leather'),felt=K.cloth('felt',C['felt'],'felt'),hair=K.hair(C['hair']),brass=K.brass())
def ctr(f): return b['v'][f].mean(0)
sel=[i for i,g in enumerate(b['g']) if g=='body' and ((ctr(b['faces'][i])[1]>J['Neck'][1]-.40 and abs(ctr(b['faces'][i])[0])<.42) or (abs(ctr(b['faces'][i])[0])>.5 and ctr(b['faces'][i])[1]>1.6 and ctr(b['faces'][i])[1]<J['HandR'][1]+.20))]
objs=[]
def add(nm,v,f,W,mat,uv=None,fuv=None,group='Cloth'):
    o=mesh(nm,v,f,M[mat],uv,fuv);src=list(o['src'])
    for k,w in W.items():
        w=np.asarray(w)[src]
        if w.max()<.01: continue
        g=o.vertex_groups.new(name=k)
        for i,x in enumerate(w):
            if x>.01: g.add([i],float(x),'REPLACE')
    o['grp']=group;objs.append(o);return o
add('skin',b['v'],[b['faces'][i] for i in sel],b['W'],'skin',b['uv'],[b['fuv'][i] for i in sel],'Skin')
add('eyes',b['v'],[f for f,g in zip(b['faces'],b['g']) if g in('helper-l-eye','helper-r-eye')],b['W'],'eye',b['uv'],[f for f,g in zip(b['fuv'],b['g']) if g in('helper-l-eye','helper-r-eye')],'Skin')
for p in getattr(dress,S['outfit'])(b,S.get('opt',{})):
    o=add(p.name,p.v,p.f,p.W,p.mat,group='Hair' if p.mat=='hair' else 'Cloth')
    if p.uv:
        l=o.data.uv_layers.new(name='uv');k=0
        for q in p.uv:
            for c in q: l.data[k].uv=c;k+=1
    elif not o.data.uv_layers: o.data.uv_layers.new(name='uv')
if len(sys.argv)>2: shot(f'/tmp/{name}_a.jpg',(1.6,3.9,-15),(0,3.35,0),30);shot(f'/tmp/{name}_b.jpg',(1.3,5.3,-5),(0.05,5.2,0),26)
if len(sys.argv)>2: sys.exit()
# join by group, lay out the atlas, bake
s=bpy.context.scene;s.cycles.samples=6;s.render.bake.margin=6;fin=[]
names={g:[o.name for o in objs if o['grp']==g] for g in('Skin','Cloth','Hair')}
for grp,res in (('Skin',1024),('Cloth',1024),('Hair',1024)):
    L=[bpy.data.objects[q] for q in names[grp]];bpy.ops.object.select_all(action='DESELECT')
    for o in L: o.select_set(True)
    bpy.context.view_layer.objects.active=L[0];bpy.ops.object.join();o=bpy.context.object;o.name=grp;o.data.name=grp
    m=o.data;m.uv_layers.new(name='bake');m.uv_layers['bake'].active=True;m.uv_layers['bake'].active_render=False;m.uv_layers['uv'].active_render=True
    bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT')
    if grp=='Skin': # the face deserves most of the page
        bpy.ops.uv.smart_project(angle_limit=1.35,island_margin=.004)
    else: bpy.ops.uv.smart_project(angle_limit=1.15,island_margin=.003)
    bpy.ops.object.mode_set(mode='OBJECT');im={}
    for kind,t in (('color','DIFFUSE'),('normal','NORMAL'),('rough','ROUGHNESS')):
        i=bpy.data.images.new(f'{name}_{grp}_{kind}',res,res);i.colorspace_settings.name='sRGB' if kind=='color' else 'Non-Color';im[kind]=i
        for mt in o.data.materials:
            n=mt.node_tree.nodes.new('ShaderNodeTexImage');n.image=i;n.select=True;mt.node_tree.nodes.active=n
        metal=[(mt,mt.node_tree.nodes['Principled BSDF'].inputs['Metallic']) for mt in o.data.materials]
        for _,q in metal: q.default_value=0 if kind=='color' else q.default_value
        if t=='DIFFUSE': bpy.ops.object.bake(type=t,pass_filter={'COLOR'},use_clear=True)
        else: bpy.ops.object.bake(type=t,use_clear=True)
    m2=bpy.data.materials.new(f'{name}_{grp}');m2.use_nodes=True;t=m2.node_tree;p=t.nodes['Principled BSDF']
    def tex(i): n=t.nodes.new('ShaderNodeTexImage');n.image=i;return n
    t.links.new(tex(im['color']).outputs[0],p.inputs['Base Color']);nm=t.nodes.new('ShaderNodeNormalMap');t.links.new(tex(im['normal']).outputs[0],nm.inputs['Color']);t.links.new(nm.outputs[0],p.inputs['Normal']);t.links.new(tex(im['rough']).outputs[0],p.inputs['Roughness'])
    for i in im.values(): i.pack()
    m.materials.clear();m.materials.append(m2)
    for pl in m.polygons: pl.material_index=0
    m.uv_layers.remove(m.uv_layers['uv']);m.uv_layers['bake'].active_render=True;fin.append(o)
# the skeleton: our names, every bone standing straight up so that its rest turn is the same for all
BP={'Root':(None,(0,0,0)),'Hips':('Root',J['Hips']),'Chest':('Hips',J['Chest']),'Neck':('Chest',J['Neck']),'Head':('Neck',J['Head']),'Jaw':('Head',J['Jaw']+np.array([0,.12,.22]))}
for S_ in 'RL':
    x=1 if S_=='R' else -1
    BP.update({'UpperArm'+S_:('Chest',J['UpperArm'+S_]),'LowerArm'+S_:('UpperArm'+S_,J['LowerArm'+S_]),'Hand'+S_:('LowerArm'+S_,J['Hand'+S_]),'Fingers'+S_:('Hand'+S_,J['Fingers'+S_]),'Grip'+S_:('Hand'+S_,J['Hand'+S_]+np.array([-.05*x,-.28,-.10])),
     'Thigh'+S_:('Hips',J['Thigh'+S_]),'Shin'+S_:('Thigh'+S_,J['Shin'+S_]),'Foot'+S_:('Shin'+S_,J['Foot'+S_]),'Eye'+S_:('Head',J['Eye'+S_]),'Lid'+S_:('Head',J['Eye'+S_]),'Brow'+S_:('Head',J['Eye'+S_]+np.array([0,.13,-.08])),'Mouth'+S_:('Head',np.array([0,J['Jaw'][1]*.5+J['EyeR'][1]*.5-.08,J['EyeR'][2]]))})
top=bv[:,1].max();mo=J['Jaw'][1]*.5+J['EyeR'][1]*.5-.1
BP.update({'Hat':('Head',(0,top-.2,.05)),'HatTip':('Hat',(.05,top+.7,.1)),'HairB':('Head',(0,J['EyeR'][1],.2)),'Beard1':('Jaw',(0,mo-.25,J['EyeR'][2])),'Beard2':('Beard1',(0,mo-.7,J['EyeR'][2])),'SkirtFL':('Hips',(-.22,J['Hips'][1]+.05,-.25)),'SkirtFR':('Hips',(.22,J['Hips'][1]+.05,-.25)),'SkirtB':('Hips',(0,J['Hips'][1]+.05,.28))})
bpy.ops.object.select_all(action='DESELECT');ar=bpy.data.armatures.new('Rig');ao=bpy.data.objects.new('Rig',ar);s.collection.objects.link(ao);bpy.context.view_layer.objects.active=ao;ao.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
from mathutils import Vector
for k,(par,p) in BP.items():
    e=ar.edit_bones.new(k);h=Vector(B(np.asarray(p,float)));e.head=h;e.tail=h+Vector((0,0,.12));e.roll=0
    if par: e.parent=ar.edit_bones[par]
bpy.ops.object.mode_set(mode='OBJECT')
for o in fin:
    o.parent=ao;md=o.modifiers.new('a','ARMATURE');md.object=ao
    bpy.ops.object.select_all(action='DESELECT');o.select_set(True);bpy.context.view_layer.objects.active=o;bpy.ops.object.vertex_group_limit_total(limit=4);bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    print(o.name,sum(len(p.vertices)-2 for p in o.data.polygons),'tris',[g.name for g in o.vertex_groups if g.name not in BP])
bpy.ops.object.select_all(action='SELECT')
for o in list(bpy.data.objects):
    if o.type in('LIGHT','CAMERA'): o.select_set(False)
bpy.ops.export_scene.gltf(filepath=f'{OUT}/{name}.glb',export_format='GLB',use_selection=True,export_yup=True,export_apply=False,export_animations=False,export_image_format='JPEG',export_jpeg_quality=88,export_skins=True,export_def_bones=False)
json.dump({k:[p or False,*[round(float(x),4) for x in q]] for k,(p,q) in BP.items()},open(f'{OUT}/{name}.json','w'))
print(os.path.getsize(f'{OUT}/{name}.glb')/1e6,'MB')
# what the game will show: baked maps only
if 0: shot(f'/tmp/{name}_c.jpg',(1.6,3.9,-15),(0,3.35,0),30);shot(f'/tmp/{name}_d.jpg',(1.3,5.3,-5),(0.05,5.2,0),26)
