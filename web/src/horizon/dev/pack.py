# python3 pack.py raw-prefix place   Packs the raw painting into three pictures: a colour + outline, b light for three suns, c marks + clear air (half size).
import sys, os, numpy as np; from PIL import Image
p,n=sys.argv[1:3]; out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','baked')
def lay(k,ch): return np.vstack([np.fromfile(f'{p}-near.{k}',np.uint8).reshape(512,8192,ch),np.fromfile(f'{p}-far.{k}',np.uint8).reshape(1024,8192,ch)])
a=lay('a',4); a[...,3]=np.where(a[...,3]>=250,255,a[...,3]//17*17); Image.fromarray(a,'RGBA').save(f'{out}/{n}-a.webp',quality=78,method=4,exact=True,alpha_quality=100)
Image.fromarray(lay('b',3),'RGB').save(f'{out}/{n}-b.webp',quality=70,method=4)
c=Image.fromarray(lay('c',4),'RGBA'); c=Image.merge('RGBA',[x.resize((4096,768),Image.BOX) for x in c.split()]); v=np.array(c); v[...,3]=(v[...,3]//4)*4+2; Image.fromarray(v,'RGBA').save(f'{out}/{n}-c.webp',quality=80,method=4,exact=True)
print(n,[os.path.getsize(f'{out}/{n}-{k}.webp')//1024 for k in 'abc'],'KB')
