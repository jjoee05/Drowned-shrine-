"""Materials (procedural, baked to textures by export.py)."""
import bpy
D='/home/claude/makehumancommunity/mpfb2/src/mpfb/data/textures/'
def new(name):
    m=bpy.data.materials.new(name);m.use_nodes=True;t=m.node_tree;return m,t,t.nodes['Principled BSDF']
class N: # tiny node helper
    def __init__(s,t): s.t=t
    def __call__(s,kind,_in={},**p):
        n=s.t.nodes.new('ShaderNode'+kind)
        for k,v in p.items(): setattr(n,k,v)
        for k,v in _in.items():
            if isinstance(v,bpy.types.NodeSocket): s.t.links.new(v,n.inputs[k])
            else: n.inputs[k].default_value=v
        return n
def mix(n,f,a,b,mode='MIX'):
    q=n('MixRGB',{'Fac':f,'Color1':a,'Color2':b},blend_type=mode);return q.outputs[0]
def ramp(n,f,stops):
    r=n('ValToRGB',{'Fac':f});e=r.color_ramp.elements
    while len(e)<len(stops): e.new(.5)
    for q,(p,c) in zip(e,stops): q.position=p;q.color=(*c,1) if len(c)==3 else c
    return r.outputs[0]
def skin(base=(.62,.36,.25),eye=(0,5.2,0),nosez=-.5):
    m,t,b=new('skin');n=N(t);g=n('NewGeometry').outputs['Position'];uv=n('UVMap',uv_map='uv').outputs[0]
    big=n('TexNoise',{'Vector':g,'Scale':3.2,'Detail':5}).outputs[0];fine=n('TexNoise',{'Vector':g,'Scale':26,'Detail':6}).outputs[0]
    c=mix(n,ramp(n,big,[(.35,(0,0,0)),(.65,(1,1,1))]),(*[x*.90 for x in base],1),(*[min(1,x*1.06) for x in base],1))
    c=mix(n,ramp(n,fine,[(.42,(0,0,0)),(.7,(.45,.45,.45))]),c,(base[0]*.86,base[1]*.62,base[2]*.55,1))
    # blood near the surface: nose tip, cheeks, ears, knuckles
    def spot(p,r,k):
        d=n('VectorMath',{0:g,1:p},operation='DISTANCE').outputs['Value'];return n('MapRange',{'Value':d,'From Min':r*.2,'From Max':r,'To Min':k,'To Max':0}).outputs[0]
    e=eye
    for x,y,z,r,k in((0,-.20,nosez+.03,.17,.75),(.17,-.17,nosez+.22,.17,.5),(-.17,-.17,nosez+.22,.17,.5),(.33,-.05,0,.16,.6),(-.33,-.05,0,.16,.6),(.1,.0,nosez+.16,.09,.35),(-.1,.0,nosez+.16,.09,.35),(.76,-2.6,0,.25,.35),(-.76,-2.6,0,.25,.35)):
        c=mix(n,spot((x,-z,e[1]+y),r,k),c,(base[0]*.95,base[1]*.52,base[2]*.46,1))
    lips=n('TexImage',{'Vector':uv},image=bpy.data.images.load(D+'mpfb_lips.jpg',check_existing=True)).outputs[0]
    c=mix(n,mix(n,.6,(0,0,0,1),lips),c,(.42,.15,.13,1))
    nails=n('TexImage',{'Vector':uv},image=bpy.data.images.load(D+'mpfb_fingernails.jpg',check_existing=True)).outputs[0];c=mix(n,mix(n,.6,(0,0,0,1),nails),c,(.72,.48,.40,1))
    spots=n('TexVoronoi',{'Vector':g,'Scale':9,'Randomness':1}).outputs['Distance'];c=mix(n,ramp(n,spots,[(.0,(.5,.5,.5)),(.13,(0,0,0))]),c,(base[0]*.62,base[1]*.45,base[2]*.38,1))
    ao=n('AmbientOcclusion',{'Distance':.12},samples=8).outputs['AO'];c=mix(n,ramp(n,ao,[(.25,(.75,.75,.75)),(.8,(0,0,0))]),c,(base[0]*.38,base[1]*.20,base[2]*.17,1))
    t.links.new(c,b.inputs['Base Color'])
    pores=n('TexVoronoi',{'Vector':g,'Scale':75}).outputs['Distance'];wr=n('TexNoise',{'Vector':n('VectorMath',{0:g,1:(9,9,34)},operation='MULTIPLY').outputs[0],'Scale':1,'Detail':4}).outputs[0]
    b1=n('Bump',{'Height':pores,'Strength':.18,'Distance':.012}).outputs[0];b2=n('Bump',{'Height':wr,'Strength':.35,'Distance':.02,'Normal':b1}).outputs[0];t.links.new(b2,b.inputs['Normal'])
    t.links.new(ramp(n,fine,[(.3,(.42,.42,.42)),(.7,(.6,.6,.6))]),b.inputs['Roughness']);b.inputs['Subsurface Weight'].default_value=.12;b.inputs['Subsurface Radius'].default_value=(.1,.04,.02);return m
def cloth(name,c,kind='wool',wear=(.6,.5,.4)):
    m,t,b=new(name);n=N(t);g=n('NewGeometry').outputs['Position'];S={'wool':(95,.55),'felt':(60,.7),'linen':(120,.4),'leather':(30,.5)}[kind]
    big=n('TexNoise',{'Vector':g,'Scale':2.2,'Detail':6,'Roughness':.65}).outputs[0];mid=n('TexNoise',{'Vector':g,'Scale':16,'Detail':5}).outputs[0]
    col=mix(n,ramp(n,big,[(.3,(0,0,0)),(.72,(1,1,1))]),(*[x*.66 for x in c],1),(*[min(1,x*1.22) for x in c],1));col=mix(n,ramp(n,mid,[(.45,(0,0,0)),(.75,(.4,.4,.4))]),col,(*[x*.6 for x in c],1))
    edge=n('NewGeometry').outputs['Pointiness'];col=mix(n,ramp(n,edge,[(.505,(0,0,0)),(.56,(.55,.55,.55))]),col,(*[min(1,x*.5+w*.35) for x,w in zip(c,wear)],1))
    ao=n('AmbientOcclusion',{'Distance':.35},samples=8).outputs['AO'];col=mix(n,ramp(n,ao,[(.2,(.8,.8,.8)),(.85,(0,0,0))]),col,(*[x*.28 for x in c],1))
    z=n('SeparateXYZ',{0:g}).outputs[2];mud=n('MapRange',{'Value':n('Math',{0:z,1:n('Math',{0:mid,1:.9},operation='MULTIPLY').outputs[0]},operation='SUBTRACT').outputs[0],'From Min':.05,'From Max':.75,'To Min':.65,'To Max':0}).outputs[0]
    col=mix(n,mud,col,(.085,.06,.04,1));t.links.new(col,b.inputs['Base Color'])
    if kind=='leather':
        cr=n('TexVoronoi',{'Vector':g,'Scale':S[0]},feature='DISTANCE_TO_EDGE').outputs[0];h=ramp(n,cr,[(0,(0,0,0)),(.12,(1,1,1))]);d=.012;t.links.new(ramp(n,mid,[(.35,(.32,.32,.32)),(.7,(.6,.6,.6))]),b.inputs['Roughness'])
    else:
        h=n('TexNoise',{'Vector':g,'Scale':S[0]*.8,'Detail':5,'Roughness':.8}).outputs[0];d=.012;b.inputs['Roughness'].default_value=.88
    b1=n('Bump',{'Height':h,'Strength':S[1],'Distance':d}).outputs[0];cre=n('TexNoise',{'Vector':n('VectorMath',{0:g,1:(3.2,3.2,1.1)},operation='MULTIPLY').outputs[0],'Scale':1.6,'Detail':4,'Distortion':1.2}).outputs[0]
    t.links.new(n('Bump',{'Height':cre,'Strength':.55,'Distance':.10,'Normal':b1}).outputs[0],b.inputs['Normal']);return m
def hair(c):
    m,t,b=new('hair');n=N(t);uv=n('UVMap',uv_map='uv').outputs[0];s=n('TexNoise',{'Vector':n('VectorMath',{0:uv,1:(95,2.2,1)},operation='MULTIPLY').outputs[0],'Scale':1,'Detail':4}).outputs[0]
    v=n('SeparateXYZ',{0:uv}).outputs[1];col=mix(n,ramp(n,s,[(.33,(0,0,0)),(.66,(1,1,1))]),(*[x*.34 for x in c],1),(*[min(1,x*1.35) for x in c],1));col=mix(n,ramp(n,v,[(0,(.65,.65,.65)),(.35,(0,0,0))]),col,(*[x*.28 for x in c],1))
    t.links.new(col,b.inputs['Base Color']);b.inputs['Roughness'].default_value=.42;t.links.new(n('Bump',{'Height':s,'Strength':.8,'Distance':.015}).outputs[0],b.inputs['Normal']);return m
def eye(c,centre): # iris and pupil by the angle from straight ahead
    m,t,b=new('eye');n=N(t);g=n('NewGeometry').outputs['Position'];p=n('SeparateXYZ',{0:g});x=n('Math',{0:n('Math',{0:p.outputs[0]},operation='ABSOLUTE').outputs[0],1:abs(centre[0])},operation='SUBTRACT').outputs[0];z=n('Math',{0:p.outputs[2],1:centre[1]},operation='SUBTRACT').outputs[0]
    r=n('Math',{0:n('Math',{0:x,1:x},operation='MULTIPLY').outputs[0],1:n('Math',{0:z,1:z},operation='MULTIPLY').outputs[0]},operation='ADD').outputs[0];r=n('Math',{0:r},operation='SQRT').outputs[0]
    R=centre[2];k=n('Math',{0:r,1:R},operation='DIVIDE').outputs[0];a=n('Math',{0:z,1:x},operation='ARCTAN2').outputs[0];st=n('TexNoise',{'Vector':n('CombineXYZ',{0:n('Math',{0:a,1:7},operation='MULTIPLY').outputs[0],1:k}).outputs[0],'Scale':2.5,'Detail':3}).outputs[0]
    ir=mix(n,st,(*[x*.35 for x in c],1),(*[min(1,x*1.7) for x in c],1));col=mix(n,ramp(n,k,[(.17,(1,1,1)),(.20,(0,0,0))]),ir,(.004,.004,.004,1));col=mix(n,ramp(n,k,[(.38,(0,0,0)),(.44,(1,1,1))]),col,(*[x*.12 for x in c],1));w=mix(n,.5,(.62,.55,.50,1),(.70,.64,.60,1));col=mix(n,ramp(n,k,[(.44,(0,0,0)),(.49,(1,1,1))]),col,w)
    t.links.new(col,b.inputs['Base Color']);b.inputs['Roughness'].default_value=.06;return m
def brass():
    m,t,b=new('brass');b.inputs['Base Color'].default_value=(.75,.46,.16,1);b.inputs['Metallic'].default_value=1;b.inputs['Roughness'].default_value=.3;return m
