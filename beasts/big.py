"""The magical ones: new flesh on the bones the first models had (tools/old_bones), so every movement written for them holds. In studs. Owner: creatures chat."""
from core import *
import subprocess
from core import spaced,plume
def old(name):
    d=json.loads(subprocess.run(['../bin/lune','run','tools/old_bones',name],capture_output=True,text=True).stdout.strip().split('\n')[-1]);return {q[0]:A(*q[2:5]) for q in d},{q[0]:(q[1] or None) for q in d}
def rotv(p,ax,a): ax=unit(A(*ax));c,s=np.cos(a),np.sin(a);return p*c+np.cross(np.broadcast_to(ax,p.shape),p)*s+ax*(p@ax)[:,None]*(1-c)
class Kit:
    def __init__(k,name,seed): k.name=name;k.J,k.PAR=old(name);k.BN=list(k.J);k.R=np.random.RandomState(seed);k.parts=[]
    def on(k,b,q): w=np.zeros((len(q['v']),len(k.BN)));w[:,k.BN.index(b)]=1;q['W']=w;return q
    def add(k,name,kind,*q): r=join(*q);r['W']=np.concatenate([x['W'] for x in q]);k.parts+=split(r,name,kind)
    def save(k,out=None,skel=True): save(f'assets/people/{out or k.name}.glb',k.parts,k.J,k.PAR,1.);skel and json.dump({b:[k.PAR[b] or '',*[round(float(x),5) for x in k.J[b]]] for b in k.J},open(f'build/{k.name}_skel.json','w'))
def flat(h,n): return hexc(h)*np.ones((n,3))
def curve(pts,n=60): # smooth line through points
    P=np.array(pts,float);t=np.linspace(0,1,len(P));T=np.linspace(0,1,n)
    from scipy.interpolate import CubicSpline
    return CubicSpline(t,P)(T)
def horn(pts,r,c0,c1,rings=9,seg=9,nv=26,flat_=1,twist=0): # grown horn: rings, a worn tip, cracks along it
    n0=len(pts)
    return tube(pts if n0>2 else [pts[0],(A(*pts[0])+A(*pts[1]))/2,pts[1]],lambda t:r*(1-t)**.85*(1+.07*np.abs(np.sin(t**.8*np.pi*rings))*(1-t))+.02*r,lambda u,v,p:mix(flat(c0,len(u)),flat(c1,len(u)),np.clip(v*1.1,0,1))*(.68+.32*np.abs(np.sin(v**.8*np.pi*rings))[:,None]**.5)*(1+.22*noise(np.c_[u*9,v*2.2,p[:,0]*.1],3))[:,None],seg,nv)
def outward(q,o): # faces look away from the point o
    v,i=q['v'],q['i'];g=(np.cross(v[i[:,1]]-v[i[:,0]],v[i[:,2]]-v[i[:,0]])*(v[i].mean(1)-o)).sum(1).mean()
    if g<0: q['i']=i[:,::-1];q['n']=-q['n']
    return q
def eye(o,d,r,iris,slit=None,pup=.3,rim='#0a0806',bulge=.07,white=None): # a wet ball that looks along d. slit = (width, height) of the pupil
    o=A(*o);d=unit(A(*d));x=unit(np.cross(A(0,1,0),d));y=np.cross(d,x);ic0,ic1=iris
    def f(u,v): a=v*2.0;t=u*2*np.pi;return o+((np.sin(a)*np.cos(t))[:,None]*x+(np.sin(a)*np.sin(t))[:,None]*y+(np.cos(a)*(1+bulge*np.exp(-(a/.6)**4)))[:,None]*d)*r
    def c(u,v,p):
        a=v*2.0;t=u*2*np.pi;X,Y=np.sin(a)*np.cos(t),np.sin(a)*np.sin(t);w,h=slit or(pup,pup);q=np.sqrt((X/w)**2+(Y/h)**2);R_=np.sin(a);th=noise(np.c_[np.cos(t)*9,np.sin(t)*9,R_*4],5);c=mix(flat(ic0,len(u)),flat(ic1,len(u)),ss(.25,.7,R_+.12*th))*(1+.5*th)[:,None];lim=ss(.70,.80,np.where(a>1.57,1,R_));c=mix(c,flat(white or rim,len(u)),lim);c=c*(1-.75*np.exp(-((R_-.74)/.06)**2))[:,None];return mix(c,flat('#030202',len(u)),1-ss(.88,1.06,q))
    return outward(sheet(f,34,22,c),o)
def lid(o,d,r,ax,ang,c0,c1,cover=(-.62,1.05),wide=1.15,fl=False): # built shut over the eye, then opened by the turn that will shut it. ang = the closing turn (radians, about ax)
    o=A(*o);d=unit(A(*d));ax=unit(A(*ax));e=unit(d-ax*(d@ax));up=np.cross(ax,e);up=up if up[1]>0 else -up
    def f(u,v): a=(u-.5)*2*wide;b=cover[0]+(cover[1]-cover[0])*v;p=np.sin(a)[:,None]*ax+(np.cos(a)*np.cos(b))[:,None]*e+(np.cos(a)*np.sin(b))[:,None]*up;return o+rotv(p*r*(1+.03*np.sin(b*22)[:,None]),ax,-ang)
    q=sheet(f,18,12,lambda u,v,p:mix(flat(c0,len(u)),flat(c1,len(u)),np.clip(v*1.4,0,1))*(.93+.07*np.sin(v*40))[:,None]);g=(np.cross(q['v'][q['i'][:,1]]-q['v'][q['i'][:,0]],q['v'][q['i'][:,2]]-q['v'][q['i'][:,0]])*(q['v'][q['i']].mean(1)-o)).sum(1).mean()
    if g<0: q['i']=q['i'][:,::-1];q['n']=-q['n']
    return q
def fall(P,O,L,w,c0,c1,R,seg=6,rise=.35,wave=.06,drop=1.,stiff=1.6,kin=0.,over=None,ph=None,freq=6.,to=None,full=1.,fine=0.,tip=(.85,2.5)): # long hair: leaves the root along O, then hangs; one ribbon each
    n=len(P);L=np.asarray(L)*np.ones(n);w=np.asarray(w)*np.ones(n);t=np.linspace(0,1,seg+1);O=unit(O);ph=(R.rand(n)*6.28*(1-kin)+kin*noise(P*2.6,7)*11) if ph is None else ph;V=[];C=[];M=[];G=A(0,-1,0)
    side=unit(np.cross(O+A(1e-3,0,1e-3),G));Q=[]
    for x in t: Q.append(P+O*(L*rise*(1-(1-x)**stiff))[:,None]+G*(L*drop*(1-rise*.6)*x**1.7)[:,None]+side*(np.sin(ph+x*freq)*wave*L*min(1,x*full)*(1+.5*x))[:,None]+(0 if to is None else (to-P)*x**1.5*.85))
    if over is not None: # laid over what is under it, a step at a time, so no hair goes through her
        q=[Q[0]]
        for j in range(1,seg+1): q.append(over(q[-1]+Q[j]-Q[j-1]))
        Q=q
    for j,x in enumerate(t):
        d=unit(Q[min(seg,j+1)]-Q[max(0,j-1)]);s=unit(np.cross(d,O+G*.2));hw=(w*.5*(1-tip[0]*x**tip[1])*(1-fine*(1-min(1,x*2.4))))[:,None] # fine: thin at the root, where the rider looks down on it
        for e in(-1,1): V.append(Q[j]+s*hw*e);C.append(c0+(c1-c0)*x);M.append(unit(np.cross(s,d)*np.sign((np.cross(s,d)*O).sum(1,keepdims=True)+1e-9)+O*.6+s*.3*e-G*(3.6*fine*max(0,1-x*1.15))))
    # where each corner lies on the sheet of strands (cloth_hair, drawn big: 1.1 studs across, 2.6 along): along the lock = up the sheet; the sheet starts anywhere, so no two are alike
    u0=np.random.RandomState(n).rand(n,2);ln_=np.cumsum([0*L]+[np.linalg.norm(Q[j]-Q[j-1],axis=1) for j in range(1,seg+1)],0);U=np.stack([np.stack([u0[:,0]+e*w*.5/1.1,u0[:,1]+ln_[j]/2.6],1) for j in range(seg+1) for e in(-1,1)],1).reshape(-1,2)
    V=np.stack(V,1);m=2*(seg+1);I=np.concatenate([[(2*j,2*j+1,2*j+3),(2*j,2*j+3,2*j+2)] for j in range(seg)]);V=V.reshape(-1,3);N_=np.stack(M,1).reshape(-1,3);i_=(np.arange(n)[:,None,None]*m+I[None]).reshape(-1,3);g=np.cross(V[i_[:,1]]-V[i_[:,0]],V[i_[:,2]]-V[i_[:,0]]);up_=(i_[:,0]%m<m*.35)[:,None]*(fine>0);bad=(g*(N_[i_].sum(1)*(1-up_)+A(0,1,.75)*up_)).sum(1)<0;i_[bad]=i_[bad][:,::-1] # every face looks the way its light says, or the ribbons that lie the other way go black
    return dict(v=V,n=N_,c=np.clip(np.stack([c*np.ones((n,3)) for c in C],1).reshape(-1,3),0,1),i=i_,src=np.repeat(P,m,0),u=U)
def ear(o,up,front,h,w,cb,ci,R,cup=1.75,hairs=700,hl=.12): # a deer's or horse's ear: cupped, dark inside, haired outside
    up=unit(A(*up));front=unit(A(*front)-up*(A(*front)@up));sd=np.cross(up,front);o=A(*o);res=[]
    def f(u,v,d=0): a=(u-.5)*2*cup;W_=w*np.sin(np.pi*np.clip(.12+.88*v,0,1))**.75+.01;return o+sd*(np.sin(a)*W_)[:,None]+front*((np.cos(a)*-.75+.35)*W_-d)[:,None]+up*(h*v)[:,None]-front*(.15*h*v*v)[:,None]
    bk=sheet(lambda u,v:f(u,v,.012*h),14,12,lambda u,v,p:cb*(.6+.4*v)[:,None]);i=bk['i'];g=np.cross(bk['v'][i[:,1]]-bk['v'][i[:,0]],bk['v'][i[:,2]]-bk['v'][i[:,0]]);mid=o+up*h*.5+front*w*.4
    if (g*(bk['v'][i].mean(1)-mid)).sum()<0: bk['i']=i[:,::-1];bk['n']=-bk['n']
    fr=sheet(f,14,12,lambda u,v,p:ci*(.35+.65*v)[:,None]);i=fr['i'];g=np.cross(fr['v'][i[:,1]]-fr['v'][i[:,0]],fr['v'][i[:,2]]-fr['v'][i[:,0]])
    if (g*(fr['v'][i].mean(1)-mid)).sum()>0: fr['i']=i[:,::-1];fr['n']=-fr['n']
    P,N=scatter(bk['v'],bk['n'],bk['i'],hairs,lambda c:1+0*c[:,0],R);ch=cb*(1+R.normal(0,.08,(hairs,1)));hb=coat(P,N,np.repeat(up[None],hairs,0),np.full(hairs,hl),np.full(hairs,hl*.18),ch*.6,ch,R,lift=.2,seg=1,per=8)
    m=hairs//2;u=R.choice([.08,.92],m)+R.normal(0,.05,m);v=R.uniform(.05,.8,m);P=f(np.clip(u,0,1),v);hi=coat(P,np.repeat(front[None],m,0),(mid-P)*A(1,1,1)+up*.3,np.full(m,hl*2.2),np.full(m,hl*.16),ch[:m]*.7,ch[:m]*1.05,R,lift=.3,seg=1,per=6);return [bk,fr],[hb,hi]
def push(v,n,f,d): # move the skin out by d, and work out its normals afresh
    p=v+n*np.asarray(d)[:,None];m=np.zeros_like(p);g=np.cross(p[f[:,1]]-p[f[:,0]],p[f[:,2]]-p[f[:,0]])
    for j in range(3): np.add.at(m,f[:,j],g)
    m=unit(m);return p,np.where(((m*n).sum(1)<0)[:,None],-m,m)
ridge=lambda p,s=0:1-np.abs(noise(p,s))/.35 # sharp folds
def twig(p0,d,L,r,R,depth,out,tips,up=.15,spread=.6,wob=.12,nmin=2,nmax=4): # a branch that forks as real ones do: each fork thinner, crooked at every bud
    n=5;P=[A(*p0)];d=unit(A(*d))
    for i in range(n): d=unit(d+R.normal(0,wob,3)+A(0,up*.25,0));P.append(P[-1]+d*L/n)
    e=.62 if depth else .12;out.append((np.array(P),r,r*e))
    if depth:
        for i in range(R.randint(nmin,nmax+1)): j=R.randint(2,n+1);x=unit(np.cross(d,R.normal(0,1,3)));twig(P[j],unit(d+x*spread*R.uniform(.7,1.3)),L*R.uniform(.45,.75),r*(1-(1-e)*j/n)*.72,R,depth-1,out,tips,up,spread,wob,nmin,nmax)
    else: tips.append((P[-1],d))
def limbs_(o,c0,c1,R,seg=6): # the tubes of a list of branches, bark painted along them
    return [tube(P,lambda t,a=a,b=b:(a+(b-a)*t)*(1+.12*np.sin(t*37)*(a>.02)),lambda u,v,p:mix(flat(c0,len(u)),flat(c1,len(u)),np.clip(.5+.9*noise(np.c_[u*5,p[:,1]*1.3,p[:,0]*1.3+p[:,2]],3),0,1)),(3 if a<.03 else 5 if a<.12 else 8),max(4,int(len(P)*(1 if a<.03 else 2)))) for P,a,b in o]
def leaf(P,D,L,W,c0,c1,R): # dead leaves: folded along the rib, curled
    m=len(P);N=unit(R.normal(0,1,(m,3))+A(0,1,0));k=c0+(c1-c0)*R.rand(m,1);return plume(P,N,D,L,W,lambda t,e:k*(.7 if e==0 else 1)*(1-.25*t),R,lift=.1,rows=(0,.3,.65,1),wide=(.15,1,.8,0),camber=.25,droop=.35,soft=.3)
