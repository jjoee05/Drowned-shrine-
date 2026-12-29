"""Real folds: every garment is given more cloth than it has room for (more at the elbow, the knee, the waist, over the boot), and buckles as cloth does. Owner: people chat."""
import ctypes,os,numpy as np
from scipy.spatial import cKDTree
SO='/tmp/wz/wrinkle.so'
if not os.path.exists(SO): os.makedirs('/tmp/wz',exist_ok=True);os.system(f'gcc -O3 -march=native -shared -fPIC -o {SO} people/wrinkle.c -lm')
L=ctypes.CDLL(SO);F=np.ctypeslib.ndpointer(np.float32,flags='C');I=np.ctypeslib.ndpointer(np.int32,flags='C')
L.solve.argtypes=[ctypes.c_int,F,F,F,F,F,F,ctypes.c_int,I,F,ctypes.c_int,I,F,ctypes.c_float,ctypes.c_float,ctypes.c_int]
def weld(v): _,a,b=np.unique(np.round(v*2e4).astype(np.int64),axis=0,return_index=True,return_inverse=True);return a,b.reshape(-1)
def normals(v,t):
    n=np.zeros_like(v);f=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]])
    for i in range(3): np.add.at(n,t[:,i],f)
    return n/np.maximum(np.linalg.norm(n,axis=1,keepdims=True),1e-9)
def run(q,more,room,kb=.25,goal=.02,it=260,seed=0,layers=True,others=None):
    """q = piece (v,n,i ...). more(P) -> (axis (n,3), share of extra cloth along it, share across it). room(P) -> (out, in) in studs"""
    a,b=weld(q['v']);v=q['v'][a].astype(np.float64);t=b[q['i'].reshape(-1,3)];t=t[(t[:,0]!=t[:,1])&(t[:,1]!=t[:,2])&(t[:,0]!=t[:,2])];n=normals(v,t);n0=np.zeros_like(v);np.add.at(n0,b,q['n']);flip=(n*n0).sum(1)<0;n[flip]*=-1
    E=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1);opp=np.concatenate([t[:,2],t[:,0],t[:,1]]);k=E[:,0].astype(np.int64)*len(v)+E[:,1];o=np.argsort(k,kind='stable');ks=k[o];same=np.flatnonzero(ks[1:]==ks[:-1]);B=np.stack([opp[o[same]],opp[o[same+1]]],1);B=B[B[:,0]!=B[:,1]]
    uq,ix,cn=np.unique(k,return_index=True,return_counts=True);e=E[ix];edge=np.zeros(len(v),bool);edge[e[cn==1].reshape(-1)]=1
    ax,al,ac=more(v,a)
    def rest(e):
        d=v[e[:,1]]-v[e[:,0]];l=np.linalg.norm(d,axis=1);u=d/np.maximum(l,1e-9)[:,None];A=(ax[e[:,0]]+ax[e[:,1]])/2;A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),1e-9);c=(u*A).sum(1)**2;return l*(1+c*(al[e[:,0]]+al[e[:,1]])/2+(1-c)*(ac[e[:,0]]+ac[e[:,1]])/2)
    out,inn=(np.broadcast_to(np.asarray(z,float),len(v)).copy() for z in room(v,a))
    if layers: # what lies over it or under it: a collar, a lapel, a shirt, an apron. Nobody may move further than a third of the way to the next
        pts=v if others is None else np.concatenate([v,others]);T=cKDTree(pts);d,j=T.query(v,k=40,distance_upper_bound=.16);ok=np.isfinite(d);j=np.where(ok,j,0)
        dn=((pts[j]-v[:,None])*n[:,None]).sum(2);tg=np.sqrt(np.maximum(np.where(ok,d,9)**2-dn**2,0));o_=ok&(tg<.055)&(np.abs(dn)>.010+.16*tg)
        up=np.where(o_&(dn>0),dn,9).min(1);dw=np.where(o_&(dn<0),-dn,9).min(1);lo,hi=np.minimum(out,up*.33),np.minimum(inn,dw*.33)
        for _ in range(4):
            for z,full in((lo,out),(hi,inn)): s_=np.zeros(len(v));c=np.zeros(len(v));np.add.at(s_,e[:,0],z[e[:,1]]);np.add.at(s_,e[:,1],z[e[:,0]]);np.add.at(c,e.reshape(-1),1);z[:]=np.minimum(z,.3*z+.7*s_/np.maximum(c,1))
        out,inn=lo,hi
    r=np.random.default_rng(seed);g=np.zeros(len(v))
    for _ in range(9): d=r.normal(size=3)*[1,1.7,1];d/=np.linalg.norm(d);g+=np.sin(v@d*r.uniform(9,17)+r.uniform(0,7))
    x=(v+n*(g/9*.02)[:,None]*np.minimum(1,(out+inn)*12)[:,None]);f=lambda z:np.ascontiguousarray(z,np.float32);p=r.permutation(len(e));e=e[p]
    w=np.ones(len(v));X=f(x);L.solve(len(v),X,f(v),f(n),f(out),f(inn),f(w),len(e),np.ascontiguousarray(e,np.int32),f(rest(e)),len(B),np.ascontiguousarray(B,np.int32),f(rest(B)*.995),kb,goal,it)
    X=X.astype(np.float64);N=normals(X,t);N[flip]*=-1;h=((X-v)*n).sum(1);q=dict(q);q['v']=X[b];q['n']=N[b];q['h']=h[b];return q

G=lambda y,c,w: np.exp(-((y-c)/w)**2)
def garment(q,names,J,seed,heavy=1.0,kb=.25,goal=.02,skirt=False,it=260,legs=.55,others=None):
    ix={k:i for i,k in enumerate(names)};Wt=q['W'];g=lambda *k:sum(Wt[:,ix[z]] for z in k if z in ix)
    arm=np.clip(g('UpperArmR','UpperArmL','LowerArmR','LowerArmL','HandR','HandL')*1.3-.15,0,1);leg=np.clip(g('ThighR','ThighL','ShinR','ShinL','FootR','FootL')*1.3-.15,0,1) if not skirt else np.zeros(len(Wt))
    S={s:J['Hand'+s]-J['UpperArm'+s] for s in 'RL'};el,ha,hip,kn,an=J['LowerArmR'][1],J['HandR'][1],J['Hips'][1],J['ShinR'][1],J['FootR'][1];wa=hip+.45
    def more(P,a):
        m,l=arm[a],leg[a];y=P[:,1];r=(P[:,0]*J['HandR'][0]>0)[:,None];ax=np.where(r,S['R'],S['L']);ax=ax/np.linalg.norm(ax,axis=1,keepdims=True);ax=ax*m[:,None]+np.array([0,-1.,0])*(1-m)[:,None]+0
        ua=J['UpperArmR'][1];al=m*(.05+.15*G(y,el,.32)+.12*G(y,ha+.18,.26)+.05*G(y,ua-.35,.3))+(1-m)*(l*legs*(.03+.16*G(y,kn,.42)+.24*G(y,an+.28,.34)+.12*G(y,hip-.25,.3))+(1-l)*(.03+.09*G(y,wa,.4)));ac=m*.03+(1-m)*(l*.03+(1-l)*.02)
        if skirt: d=np.clip((hip+.1-y)/1.5,0,1);b=(1-m)*(y<hip+.2);al=np.where(b>0,.025,al);ac=np.where(b>0,.03+.12*d,ac)
        return ax,al*heavy,ac*heavy
    def room(P,a):
        m,l=arm[a],leg[a];y=P[:,1];o=m*.055+(1-m)*(l*.05+(1-l)*.035)
        if skirt: d=np.clip((hip+.1-y)/1.2,0,1);o=np.where((1-m)*(y<hip+.2)>0,.03+.07*d,o)
        return o*heavy**.5,o*.55*heavy**.5
    return run(q,more,room,kb=kb,goal=goal,it=it,seed=seed,others=others)
def loose(q,seed,others=None,down=.04,across=.05,room=.04,kb=.3,goal=.02,it=220):
    lo,hi=q['v'][:,1].min(),q['v'][:,1].max()
    def more(P,a): d=np.clip((hi-P[:,1])/max(1e-6,hi-lo)*2,0,1);return np.tile([0,-1.,0],(len(P),1)),np.full(len(P),down),across*d
    def rm(P,a): d=np.clip((P[:,1]-lo)/.12,.25,1);return room*d,room*.6*d
    return run(q,more,rm,kb=kb,goal=goal,it=it,seed=seed,others=others)
