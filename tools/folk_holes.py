#!/usr/bin/env python3
"""python3 tools/folk_holes.py [who ...] : looks at every person straight from behind and from in front, as the game draws them (cloth from one side only), and names what looks out of a hole: skin or an under garment with other cloth all round it. Owner: characters."""
import json,struct,lzma,numpy as np,sys
def full(w):
    b=lzma.open(f'assets/people/{w}.glb.xz').read();n=struct.unpack('<I',b[12:16])[0];j=json.loads(b[20:20+n]);B=b[28+n:]
    def acc(i):
        a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];t={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8,5120:np.int8,5122:np.int16}[a['componentType']];k={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']];o=v.get('byteOffset',0)+a.get('byteOffset',0)
        return np.frombuffer(B,t,a['count']*k,o).reshape(-1,k)
    return {m['name']:{**{k:acc(v) for k,v in m['primitives'][0]['attributes'].items()},'I':acc(m['primitives'][0]['indices']).ravel().reshape(-1,3).astype(int)} for m in j['meshes']}
TWO=('hair','plait','beard','brow','locks','cloak','apron','shawl','skirt','hat','lining','bib','tash')
def see(O,xs,ys,back=True): # straight from behind: first piece whose face looks at us; '.' nothing
    D=np.full((len(ys),len(xs)),-9.);W=np.full(D.shape,'.',object)
    for k,(n,m) in enumerate(O.items()):
        P=m['POSITION'][m['I']].astype(float)*(1 if back else np.array([1,1,-1]))
        for a,b,c in P:
            den=(b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
            if abs(den)<1e-12: continue
            facing=den>0 if back else den<0 # ccw seen from +z
            if not facing and not n.startswith(TWO): continue
            i0,i1=np.searchsorted(xs,[min(a[0],b[0],c[0]),max(a[0],b[0],c[0])]);j0,j1=np.searchsorted(ys,[min(a[1],b[1],c[1]),max(a[1],b[1],c[1])])
            for j in range(j0,j1):
                for i in range(i0,i1):
                    x,y=xs[i],ys[j];u=((b[0]-x)*(c[1]-y)-(c[0]-x)*(b[1]-y))/den;v=((c[0]-x)*(a[1]-y)-(a[0]-x)*(c[1]-y))/den;w=1-u-v
                    if min(u,v,w)<0: continue
                    z=u*a[2]+v*b[2]+w*c[2]
                    if z>D[j,i]: D[j,i]=z;W[j,i]=n if facing else n+'~'
    return W
import os,re
from scipy import ndimage as nd
def spots(O,back):
    P=np.concatenate([m['POSITION'] for m in O.values()]);x=np.arange(P[:,0].min()*.62,P[:,0].max()*.62,.02);y=np.arange(1.2,P[:,1].max()-1.05,.02);W=see(O,x,y,back);base=lambda n:n.rstrip('~');G=np.vectorize(base)(W);R=[]
    for n in np.unique(G):
        L,k=nd.label(G==n)
        for i in range(1,k+1):
            q=L==i;a=q.sum()
            if a<3 or a>140 or n.startswith(('clasp','tape','sash','band','cuff','tie','scarf','fringe','finer','finel','crystal','staff','monocle','button')): continue
            ring=nd.binary_dilation(q,iterations=1)&~q;near=G[ring];top=max(set(near),key=list(near).count)
            if (near==top).mean()>.86 and top!='.' and not top.startswith(('skirt','hair')): j,z=np.argwhere(q).mean(0).astype(int);R.append((int(a),n,'in '+top,round(float(x[z]),2),round(float(y[j]),2)))
    return sorted(R,reverse=True)
if __name__=='__main__':
    os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'));ids=sys.argv[1:] or re.findall(r'^\t(\w+) = \{ age',open('src/shared/PeopleWay.luau').read(),re.M);t=0
    for w in ids:
        if not os.path.exists(f'assets/people/{w}.glb.xz'): continue
        O=full(w)
        for s_,b_ in(('behind',True),('before',False)):
            r=spots(O,b_);t+=len(r)
            if r: print(w,s_,r[:5])
    print(t,'spots')
