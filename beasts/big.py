"""The magical ones: new flesh on the bones the first models had (tools/old_bones), so every movement written for them holds. In studs. Owner: creatures chat."""
from core import *
import subprocess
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
    q=sheet(f,18,12,lambda u,v,p:mix(flat(c0,len(u)),flat(c1,len(u)),np.clip(v*1.4,0,1))*(.8+.2*np.sin(v*40))[:,None]);g=(np.cross(q['v'][q['i'][:,1]]-q['v'][q['i'][:,0]],q['v'][q['i'][:,2]]-q['v'][q['i'][:,0]])*(q['v'][q['i']].mean(1)-o)).sum(1).mean()
    if g<0: q['i']=q['i'][:,::-1];q['n']=-q['n']
    return q
