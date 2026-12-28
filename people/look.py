import bpy,numpy as np,sys,math
sys.path.insert(0,'/home/claude/ws/people')
def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
def B(v): v=np.asarray(v);return np.stack([v[...,0],-v[...,2]*1,v[...,1]],-1) if v.ndim>1 else np.array([v[0],-v[2],v[1]]) # y-up,-Z front  ->  blender z-up, front = +Y
def mesh(name,v,faces,mat=None,uv=None,fuv=None,smooth=True):
    used=sorted({i for f in faces for i in f});ix={a:i for i,a in enumerate(used)}
    m=bpy.data.meshes.new(name);m.from_pydata([tuple(x) for x in B(v[used])],[],[[ix[i] for i in f] for f in faces]);m.update()
    if uv is not None:
        l=m.uv_layers.new(name='uv');k=0
        for f in fuv:
            for i in f: l.data[k].uv=uv[i];k+=1
    o=bpy.data.objects.new(name,m);bpy.context.scene.collection.objects.link(o)
    if smooth: m.polygons.foreach_set('use_smooth',[True]*len(m.polygons))
    if mat: m.materials.append(mat)
    o['src']=used
    return o
def studio(size=(700,900),samples=40):
    s=bpy.context.scene;s.render.engine='CYCLES';s.cycles.samples=samples;s.cycles.use_denoising=True;s.render.resolution_x,s.render.resolution_y=size;s.view_settings.view_transform='AgX';s.cycles.max_bounces=5
    w=bpy.data.worlds.new('w');s.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.05,.055,.075,1);w.node_tree.nodes['Background'].inputs[1].default_value=1
    def light(p,e,c,sz):
        d=bpy.data.lights.new('l','AREA');d.energy=e;d.color=c;d.size=sz;o=bpy.data.objects.new('l',d);s.collection.objects.link(o);o.location=p
        from mathutils import Vector
        o.rotation_euler=(Vector((0,0,4))-Vector(p)).to_track_quat('-Z','Y').to_euler()
    light((4,6,7),900,(1,.82,.6),2.5);light((-6,4,4),260,(.6,.72,1),4);light((-2,-6,7),700,(.8,.86,1),2)
def shot(path,eye,at,fov=30):
    from mathutils import Vector
    s=bpy.context.scene;c=bpy.data.cameras.new('c');c.angle=math.radians(fov);o=bpy.data.objects.new('c',c);s.collection.objects.link(o)
    e,a=Vector(B(np.array(eye,float))),Vector(B(np.array(at,float)));o.location=e;o.rotation_euler=(a-e).to_track_quat('-Z','Y').to_euler();s.camera=o;s.render.filepath=path;s.render.image_settings.file_format='JPEG';bpy.ops.render.render(write_still=True)
