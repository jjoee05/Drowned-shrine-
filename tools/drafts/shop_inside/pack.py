# python3 pack.py <out> <page dir>: raw arrays -> small files for the viewer (planar, delta coded, deflated)
import numpy as np,zlib,json,sys,os
o,d=sys.argv[1:3];os.makedirs(d,exist_ok=True)
v=np.fromfile(o+'/v.f32','<f4').reshape(-1,16);i=np.fromfile(o+'/i.u32','<u4').reshape(-1,3)
od=np.argsort(v[:,12],kind='stable');inv=np.empty_like(od);inv[od]=np.arange(len(od));v=v[od];i=inv[i];fr=v[i[:,0],12].astype(int);i=i[np.argsort(fr,kind='stable')];fr.sort()
draw=[int((fr<=s).sum()*3) for s in range(1,7)]
def pl(a,delta=False):
    a=a.astype('<i4');a=np.diff(a,axis=0,prepend=0*a[:1]) if delta else a
    return a
def comp(b): c=zlib.compressobj(9,zlib.DEFLATED,-15);return c.compress(b)+c.flush()
def planes16(a): # n x k int -> delta, zigzag, split bytes
    a=pl(a,True);z=((a<<1)^(a>>31)).astype('<u4').T.reshape(-1);return b''.join(((z>>s)&255).astype('u1').tobytes() for s in (0,8,16))
def planes8(a): return a.astype('u1').T.tobytes()
pos=np.round(v[:,:3]*400);uv=np.round(np.clip(v[:,6:8],-120,120)*256)
nrm=(np.round(v[:,3:6]*127).astype(int)&255);b8=np.concatenate([nrm,np.round(v[:,8:11]),v[:,11:16]],1)
parts=[planes16(pos),planes16(uv),planes16(i.reshape(-1,1)),planes8(b8)]
open(d+'/shop.bin','wb').write(comp(b''.join(parts)))
prev=np.zeros((len(v),3),int);sz=[]
for s in range(1,7):
    l=np.fromfile(f'{o}/l{s}.u8','u1').reshape(-1,3)[od].astype(int);l=np.where((v[:,12:13]>s)|(v[:,13:14]<s),prev,l);x=comp(planes8((l-prev)&255));open(f'{d}/light{s}.bin','wb').write(x);sz.append(len(x));prev=l
L=json.load(open(o+'/layout.json'));rd=lambda x:round(x,2) if isinstance(x,float) else [rd(q) for q in x] if isinstance(x,list) else {k:rd(q) for k,q in x.items()} if isinstance(x,dict) else x
json.dump(rd({'nv':len(v),'ni':i.size,'draw':draw,**{k:L[k] for k in('marks','blocks','floors','stairs','flames','routes')}}),open(d+'/layout.json','w'),separators=(',',':'))
print('verts',len(v),'shop.bin',os.path.getsize(d+'/shop.bin')>>10,'KB lights',[x>>10 for x in sz],'KB draw',draw)
