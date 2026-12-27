# python3 pack.py raw-prefix place   Packs the raw painting into three pictures: a colour + outline, b light for three suns (half size), c marks + clear air (half size).
# The empty sky above each layer is cut off to save graphics memory. Prints rows: [near, far]; copy them into PLACES in index.js.
import sys, os, numpy as np; from PIL import Image
p,n=sys.argv[1:3]; out=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','baked')
def raw(l,k,ch,h): return np.fromfile(f'{p}-{l}.{k}',np.uint8).reshape(h,8192,ch)
def rows(l,h): a=raw(l,'a',4,h)[...,3]; first=int(np.flatnonzero((a>40).sum(1)>0)[0]); return min(h,(h-max(0,first-6)+7)//8*8)
rn,rf=rows('near',512),rows('far',1024); half=(4096,(rn+rf)//2)
def lay(k,ch): return np.vstack([raw('near',k,ch,512)[512-rn:],raw('far',k,ch,1024)[1024-rf:]])
a=lay('a',4); a[...,3]=np.where(a[...,3]>=250,255,a[...,3]//17*17); Image.fromarray(a,'RGBA').save(f'{out}/{n}-a.webp',quality=78,method=4,exact=True,alpha_quality=100)
Image.fromarray(lay('b',3),'RGB').resize(half,Image.BOX).save(f'{out}/{n}-b.webp',quality=86,method=4)
c=Image.fromarray(lay('c',4),'RGBA'); c=Image.merge('RGBA',[x.resize(half,Image.BOX) for x in c.split()]); v=np.array(c); v[...,3]=(v[...,3]//4)*4+2; Image.fromarray(v,'RGBA').save(f'{out}/{n}-c.webp',quality=80,method=4,exact=True)
print(n,'rows:',[rn,rf],[os.path.getsize(f'{out}/{n}-{k}.webp')//1024 for k in 'abc'],'KB, on the card',round(8192*(rn+rf)*4*4/3/2**20*1.5),'MB',flush=True)
