"""Lighter people: the same body with fewer triangles (tools/folk_lean.c). Called by tools/folk_smile.py, in deploy and here. A body was 100,000 triangles; five in a queue on a phone is half a million.
How much of each piece stays: a face more than a coat, for the face is what you stand in front of. Owner: characters."""
import ctypes,subprocess,os,sys,hashlib,numpy as np
D=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,D)
from folk_kin import Body
KEEP=[('head',.62),('eyes',.55),('hands',.42),('brow',.55),('tash',.60),('beard',.50),('hair',.42),('plait',.55),('hat',.40),('band',1),('scarf',.55),('fringe',.30),('clasp',.30),('crystal',1),('staff',.55),('boots',.24),('ladyboots',.18),('lining',.22),('cloak',.38),('tie',.6),('shirt',.5)];CLOTH=.38;MOST=48000;LIGHT=.06;PAINT=.10 # how many studs out of place a whole turn of the light, or black for white, is worth
SO='/tmp/folk_lean_%s.so'%hashlib.md5(open(D+'/folk_lean.c','rb').read()).hexdigest()[:10]
if not os.path.exists(SO): subprocess.check_call(['gcc','-O2','-shared','-fPIC',D+'/folk_lean.c','-o',SO,'-lm'])
C=ctypes.CDLL(SO);C.lean.restype=ctypes.c_int
def u8(a): return 1 if a.dtype==np.float32 else np.iinfo(a.dtype).max
def eyes(b): # brown eyes were painted brick red
    for n,m in b.M.items():
        if n.startswith('eyes'):
            g=u8(m['COLOR_0']);c=m['COLOR_0'][:,:3].astype(float)/g;r=c[:,0];red=(r>.04)&(r>2.6*c[:,1])
            c[red]=np.stack([r*.78,r*.37+c[:,1]*.25,r*.09+c[:,2]*.4],1)[red];m['COLOR_0'][:,:3]=(c if g==1 else np.round(np.clip(c,0,1)*g)).astype(m['COLOR_0'].dtype)
def lean(data):
    b=Body(data);eyes(b);one=lambda P:np.round(P,4);every={};n0=n1=0
    for n,m in b.M.items():
        for k in {tuple(q) for q in one(m['POSITION'])}: every[k]=every.get(k,0)+1
    k_of=lambda n:next((k for s,k in KEEP if n.startswith(s)),CLOTH);less=min(1,MOST/sum(len(m['I'])//3*k_of(n) for n,m in b.M.items()))   # nobody over MOST, however big he is
    for n,m in b.M.items():
        P=m['POSITION'].astype(np.float64);u,w=np.unique(one(P),axis=0,return_inverse=True);w=w.ravel().astype(np.int32);lock=np.array([every[tuple(q)]>1 for q in u.astype(np.float32)] if 0 else [every.get(tuple(q),0)>1 for q in one(u.astype(np.float32))],np.uint8);u=u.astype(np.float64)
        c=m['COLOR_0'][:,:3].astype(float);c/=1 if m['COLOR_0'].dtype==np.float32 else np.iinfo(m['COLOR_0'].dtype).max;N=m['NORMAL'].astype(float);N/=1 if m['NORMAL'].dtype==np.float32 else np.iinfo(m['NORMAL'].dtype).max
        W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);F=np.zeros((len(P),len(b.names)));[np.add.at(F,(np.arange(len(P)),m['JOINTS_0'][:,k].astype(int)),W[:,k]) for k in range(4)];F=F[:,F.any(0)]
        A=np.ascontiguousarray(F*.5,np.float64);S=np.ascontiguousarray(np.concatenate([N*LIGHT,c**.45*PAINT],1),np.float64);T=np.ascontiguousarray(m['I'].reshape(-1,3),np.int32).copy();t0=len(T);k=k_of(n)*less
        p=lambda a:a.ctypes.data_as(ctypes.c_void_p);t=C.lean(p(u),len(u),p(A),A.shape[1],p(S),p(w),len(P),p(T),t0,p(lock),int(t0*k),ctypes.c_double(1e9));T=T[:t]
        used=np.unique(T);r=np.zeros(len(P),np.uint32);r[used]=np.arange(len(used))
        for a in list(m):
            if isinstance(m[a],np.ndarray) and a!='I': m[a]=m[a][used]
        m['I']=r[T].ravel().astype(np.uint32);n0+=t0;n1+=t
    return b.bytes(),n0,n1
if __name__=='__main__':   # any other body: python3 tools/folk_lean.py MOST in.glb out.glb (creatures: their own chat decides)
    MOST=int(sys.argv[1]);o,a,z=lean(open(sys.argv[2],'rb').read());open(sys.argv[3],'wb').write(o);print(a,'->',z)
