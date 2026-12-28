"""Clothes, hair and hats for body.py. Everything is a Part: verts (studs), faces, weights {bone: array}, material name. Owner: home lead."""
import numpy as np
rng=np.random.default_rng
class Part:
    def __init__(s,name,v,f,W,mat,uv=None): s.name,s.v,s.f,s.W,s.mat,s.uv=name,np.asarray(v,float),[list(q) for q in f],W,mat,uv
def norms(v,f):
    n=np.zeros_like(v)
    for q in f:
        a=np.cross(v[q[1]]-v[q[0]],v[q[2]]-v[q[0]]);
        if len(q)==4: a=a+np.cross(v[q[2]]-v[q[0]],v[q[3]]-v[q[0]])
        for i in q: n[i]+=a
    l=np.linalg.norm(n,axis=1);l[l==0]=1;return n/l[:,None]
def neigh(n,f):
    N=[set() for _ in range(n)]
    for q in f:
        for i in range(len(q)): a,b=q[i],q[(i+1)%len(q)];N[a].add(b);N[b].add(a)
    return [list(x) for x in N]
def border(f):
    c={}
    for q in f:
        for i in range(len(q)):
            e=tuple(sorted((q[i],q[(i+1)%len(q)])));c[e]=c.get(e,0)+1
    return {i for e,k in c.items() if k==1 for i in e}
def smooth(v,f,it,k=.5,hold=()):
    N=neigh(len(v),f);v=v.copy();H=set(hold)
    for _ in range(it):
        w=np.array([v[x].mean(0) if x else v[i] for i,x in enumerate(N)]);m=np.array([0 if i in H else k for i in range(len(v))])[:,None];v=v+(w-v)*m
    return v
def cut(b,groups,keep): # faces of the body mesh whose centre passes keep(p) -> compact part arrays
    F=[f for f,g in zip(b['faces'],b['g']) if g in groups and keep(b['v'][f].mean(0))]
    u=sorted({i for f in F for i in f});ix={a:i for i,a in enumerate(u)}
    return b['v'][u].copy(),[[ix[i] for i in f] for f in F],{k:w[u].copy() for k,w in b['W'].items() if w[u].max()>1e-3}
def thick(v,f,W,t): # a hem with thickness: border rolled inwards
    n=norms(v,f);B=sorted(border(f));ix={i:len(v)+k for k,i in enumerate(B)};v2=np.vstack([v,v[B]-n[B]*t]);c={}
    for q in f:
        for i in range(len(q)):
            e=(q[i],q[(i+1)%len(q)]);c[tuple(sorted(e))]=None if tuple(sorted(e)) in c else e
    f2=[list(q) for q in f]+[[e[1],e[0],ix[e[0]],ix[e[1]]] for e in c.values() if e]
    return v2,f2,{k:np.concatenate([w,w[B]]) for k,w in W.items()}
def fbm(p,s,seed=0): # cheap smooth 3d noise from sines
    r=rng(seed);o=np.zeros(len(p))
    for i in range(7): d=r.normal(size=3);d/=np.linalg.norm(d);o+=np.sin(p@d*s*(1+.35*i)+r.uniform(0,6.28))/(1+.35*i)
    return o/3
def garment(b,name,groups,keep,off,it,mat,fold=0,foldy=1,hem=.05,seed=1):
    v,f,W=cut(b,groups,keep);v=smooth(v,f,it,.5);n=norms(v,f);o=off(v) if callable(off) else off
    v=v+n*(o if np.ndim(o)==0 else o[:,None])
    if fold: q=v*np.array([1,foldy,1]);v=v+norms(v,f)*(fold*fbm(q,5,seed))[:,None]
    v,f,W=thick(v,f,W,hem);return Part(name,v,f,W,mat)
def lathe(prof,n,cx=0,cz=0,sx=1,sz=1): # prof = [(r,y)]
    v=[];f=[]
    for r,y in prof:
        for k in range(n): a=2*np.pi*k/n;v.append([cx+r*np.sin(a)*sx,y,cz-r*np.cos(a)*sz])
    for i in range(len(prof)-1):
        for k in range(n): a,c=i*n+k,i*n+(k+1)%n;f.append([a,c,c+n,a+n])
    return np.array(v,float),f
def locks(roots,dirs,length,width,curl,grav,seed,segs=5,sides=3,flat=.34): # tapering locks of hair. roots, dirs (n,3)
    r=rng(seed);V=[];F=[];U=[]
    for p,d in zip(roots,dirs):
        u0=r.uniform(0,.8)
        L=length*r.uniform(.75,1.25);w=width*r.uniform(.7,1.3);d=d/np.linalg.norm(d);side=np.cross(d,[0,1,0]);side/=np.linalg.norm(side)+1e-9
        ph,cu=r.uniform(0,6.28),curl*r.uniform(.5,1.4);q=p.copy();base=len(V)
        for i in range(segs+1):
            u=i/segs;up=np.cross(side,d);k=w*(np.sin(np.pi*min(1,.28+.72*u))**.8 if i<segs else .06)
            c=q+side*np.sin(ph+u*4)*cu*u+up*np.cos(ph+u*3.3)*cu*u*.6
            for j in range(sides): a=2*np.pi*j/sides;V.append(c+side*np.cos(a)*k+up*np.sin(a)*k*flat)
            if i<segs:
                for j in range(sides): a,c2=base+i*sides+j,base+i*sides+(j+1)%sides;F.append([a,c2,c2+sides,a+sides]);U.append([(u0+.07*j,i/segs),(u0+.07*(j+1),i/segs),(u0+.07*(j+1),(i+1)/segs),(u0+.07*j,(i+1)/segs)])
            d=d+np.array([0,-1,0])*grav/segs;d/=np.linalg.norm(d);q=q+d*L/segs
    return np.array(V),F,U
def one(n,bone): return {bone:np.ones(n)}
def grow(b,keep,count,seed): # roots on the skin with their normals
    v,f,W=cut(b,('body',),keep);n=norms(v,f);r=rng(seed);A=np.array([np.linalg.norm(np.cross(v[q[1]]-v[q[0]],v[q[2]]-v[q[0]])) for q in f]);i=r.choice(len(f),count,p=A/A.sum());P=[];D=[]
    for q in i: w=r.dirichlet([1]*len(f[q]));P.append(w@v[f[q]]);D.append(w@n[f[q]])
    return np.array(P),np.array(D)
def wizard(b): # long coat, waistcoat, trousers, boots, crooked hat, full beard
    J=b['joints'];P=[];hipy,ank,neck,kn=J['Hips'][1],J['FootR'][1],J['Neck'][1],J['ShinR'][1]
    arm=lambda p:abs(p[0])>.56 and p[1]>J['HandR'][1]-.3
    P.append(garment(b,'trousers',('helper-tights',),lambda p:ank+.35<p[1]<hipy+.35 and abs(p[0])<.75 and not(arm(p) and p[1]<J['HandR'][1]+.6 and abs(p[0])>.62),.045,6,'trousers',.02,.5,.03,3))
    P.append(garment(b,'boots',('helper-tights',),lambda p:p[1]<ank+.95,lambda v:.05+.03*(v[:,1]<.12),3,'leather',.008,1,.05,5))
    P.append(garment(b,'waistcoat',('helper-tights',),lambda p:hipy-.15<p[1]<neck-.05 and abs(p[0])<.5,.035,10,'waistcoat',.008,1,.03,7))
    top=garment(b,'coat',('helper-tights',),lambda p:p[1]>hipy-.02 and p[1]<neck+.02 and not(abs(p[0])<.13+.10*(p[1]-hipy) and p[2]<0) and not(p[1]<J['HandR'][1]-.04),lambda v:.085+.05*np.clip((J['LowerArmR'][1]-v[:,1])/1,0,1)*(np.abs(v[:,0])>.58),9,'coat',.022,.6,.07,9)
    P.append(top)
    v,f,W=cut(b,('helper-skirt',),lambda p:p[1]>ank+.62 and not(abs(p[0])<.16 and p[2]<0));v=smooth(v,f,4)
    a=np.arctan2(v[:,0],-v[:,2]);t=np.clip((hipy+.1-v[:,1])/(hipy-ank-.6),0,1);R=np.stack([v[:,0],0*v[:,0],v[:,2]],1);l=np.linalg.norm(R,axis=1)[:,None];R/=l
    v=v+R*(.09+.30*t+.07*t*np.sin(a*9+1.3*np.sin(a*2))+.03*t*np.sin(a*17))[:,None];v[:,1]+=.03*np.sin(a*5)*t
    left=np.clip(-np.sin(a)*3+.5,0,1);front=np.clip(np.cos(a)*1.4+.45,0,1);W={'Hips':1-t**.7,'SkirtFL':t**.7*front*left,'SkirtFR':t**.7*front*(1-left),'SkirtB':t**.7*(1-front)}
    v,f,W=thick(v,f,W,.07);P.append(Part('coat',v,f,W,'coat'))
    # belt and buckle, buttons, collar
    ys=hipy+.12;c=np.vstack([p.v for p in P if p.name=='waistcoat']);band=c[np.abs(c[:,1]-ys)<.08];rx,rz,cz=np.abs(band[:,0]).max()+.03,(band[:,2].max()-band[:,2].min())/2+.03,(band[:,2].max()+band[:,2].min())/2
    v,f=lathe([(1,ys-.09),(1.03,ys-.085),(1.03,ys+.085),(1,ys+.09)],40,0,cz,rx,rz);P.append(Part('belt',v,f,one(len(v),'Hips'),'leather'))
    def disc(c,r,d,bone,mat,n=10):
        v,f=lathe([(r*.01,d),(r*.6,d),(r,d*.6),(r,0)],n);v=np.stack([v[:,0],v[:,2],-v[:,1]],1)+c;return Part('metal',v,[q[::-1] for q in f],one(len(v),bone),mat)
    for i in range(5):
        y=hipy+.42+i*.24;s=c[(np.abs(c[:,1]-y)<.07)&(np.abs(c[:,0])<.12)];
        if len(s): P.append(disc(np.array([.0,y,s[:,2].min()+.0]),.035,.03,'Chest','brass'))
    z=c[(np.abs(c[:,1]-ys)<.1)&(np.abs(c[:,0])<.12)][:,2].min()-.04
    for x0,x1,y0,y1 in((-.13,.13,.07,.11),(-.13,.13,-.11,-.07),(-.13,-.09,-.11,.11),(.09,.13,-.11,.11)):
        q=np.array([[x0,ys+y0,z],[x1,ys+y0,z],[x1,ys+y1,z],[x0,ys+y1,z]]);v=np.vstack([q-[0,0,.03],q+[0,0,.02]]);P.append(Part('metal',v,[[0,3,2,1],[0,1,5,4],[1,2,6,5],[2,3,7,6],[3,0,4,7]],one(8,'Hips'),'brass'))
    n=26;ring=[];nk=J['Neck']+np.array([0,.02,.05])
    for i in range(n):
        a=np.pi*(.16+1.68*i/(n-1));dx,dz=np.sin(a),-np.cos(a);k=1-abs(i/(n-1)-.5)*2
        ring.append([[nk[0]+dx*.29,nk[1]-.10-.16*(1-k),nk[2]+dz*.27],[nk[0]+dx*.31,nk[1]+.16+.05*k,nk[2]+dz*.30],[nk[0]+dx*.37,nk[1]+.17+.05*k,nk[2]+dz*.36],[nk[0]+dx*.50,nk[1]-.10-.12*(1-k),nk[2]+dz*.47]])
    v=np.array(ring).reshape(-1,3);f=[[i*4+j,(i+1)*4+j,(i+1)*4+j+1,i*4+j+1] for i in range(n-1) for j in range(3)];v,f,W=thick(v,f,one(len(v),'Chest'),.04);P.append(Part('coat',v,f,W,'coat'))
    # head
    body=b['v'][sorted(b['G']['body'])];hd=body[body[:,1]>J['Jaw'][1]];topy=hd[:,1].max();hw=np.abs(hd[np.abs(hd[:,1]-topy+.3)<.05][:,0]).max();hz=hd[np.abs(hd[:,1]-topy+.3)<.05][:,2];cz=(hz.max()+hz.min())/2;hr=(hz.max()-hz.min())/2;eye=J['EyeR'];by=topy-.17
    prof=[(1.02,by+.02),(1.5,by-.02),(2.25,by-.05),(2.75,by+.03),(2.80,by+.055),(2.72,by+.07),(2.2,by-.005),(1.5,by+.03),(1.12,by+.10),(1.06,by+.22),(1.0,by+.42),(.84,by+.68),(.62,by+.95),(.44,by+1.2),(.28,by+1.42),(.13,by+1.6),(.01,by+1.66)]
    m=[];fr=[prof[0]]
    for a0,a1 in zip(prof,prof[1:]):
        for k in(.5,1): fr.append((a0[0]+(a1[0]-a0[0])*k,a0[1]+(a1[1]-a0[1])*k))
    v,f=lathe(fr,48,0,cz,hw+.03,hr+.03);h=np.clip((v[:,1]-by-.25)/1.4,0,1);ang=np.arctan2(v[:,0],-(v[:,2]-cz));rad=np.hypot(v[:,0],v[:,2]-cz)
    v[:,1]+=np.where(rad>(hw+.03)*1.4,.10*np.sin(ang*2+.6)+.05*np.sin(ang*3+2),0)*np.clip((rad/(hw)-1.3)/1.3,0,1)
    v[:,0]+=.42*h**2+.10*np.sin(h*7)*h;v[:,2]+=.30*h**2-.12*np.sin(h*9)*h;v[:,1]-=.32*h**3
    cr=np.sin(h*26)*.022*np.clip(h*4,0,1)*np.clip((1-h)*3,0,1);v[:,0]+=np.sin(ang)*cr;v[:,2]-=np.cos(ang)*cr
    P.append(Part('hat',v,f,{'Hat':1-np.clip(h*1.6-.5,0,1),'HatTip':np.clip(h*1.6-.5,0,1)},'felt'))
    v,f=lathe([(1.13,by+.07),(1.16,by+.08),(1.13,by+.25),(1.09,by+.26)],40,0,cz,hw+.03,hr+.03);P.append(Part('hat',v,f,one(len(v),'Hat'),'leather'))
    mouth=J['Jaw'][1]*.5+eye[1]*.5-.10;nose=hd[:,2].min()
    def loft(rows,wrapu,W,closed=True,rep=1.0): # rows (T,N,3) -> a textured strand surface; strands run along T
        T,n=rows.shape[:2];v=rows.reshape(-1,3);f=[];U=[]
        for a in range(T-1):
            for k in range(n if closed else n-1):
                c=(k+1)%n;f.append([a*n+k,a*n+c,(a+1)*n+c,(a+1)*n+k]);U.append([(k/n*rep,a/(T-1)),((k+1)/n*rep,a/(T-1)),((k+1)/n*rep,(a+1)/(T-1)),(k/n*rep,(a+1)/(T-1))])
        P.append(Part('hair',v,f,W(v),'hair',U));return v
    def over(v,count,L,w,seed,bend,W): # loose locks lying on a loft
        r=rng(seed);n=norms(v,P[-1].f);ix=r.choice(len(v),count);p=v[ix];d=np.tile([0,-1.,0],(count,1))+n[ix]*bend+r.normal(size=(count,3))*.10
        q,f,U=locks(p-n[ix]*.012,d,L,w,.03,.8,seed,5,3,.36);P.append(Part('hair',q,f,W(q),'hair',U))
    face=lambda p:p[2]<cz+.02
    c0=np.vstack([p.v for p in P if p.name=='waistcoat'])
    bW=lambda v:(lambda t:{'Jaw':1-t,'Beard1':t*(1-np.clip(t*2-1,0,1)),'Beard2':t*np.clip(t*2-1,0,1)})(np.clip((mouth-.15-v[:,1])/.9,0,1))
    T,n=16,44;R=np.zeros((T,n,3))
    for a in range(T):
        t=a/(T-1);w=.335*(1-t)**.62*(1+.30*np.sin(np.pi*t))+.004;dp=.20*(1-t)**.5+.004;yy=mouth-1.12*t;fr=c0[(np.abs(c0[:,1]-min(yy,neck-.35))<.09)&(np.abs(c0[:,0])<.2)][:,2].min();zc=(nose+.31)*(1-min(1,t*1.6))+(fr+.02)*min(1,t*1.6)
        for k in range(n):
            q=2*np.pi*k/n;m=1+(.05*np.sin(q*8+5*t)+.035*np.sin(q*15-7*t))*min(1,t*4+.3);R[a,k]=[w*np.sin(q)*m+.05*np.sin(t*5)*t,mouth-.045-1.10*t+.16*abs(np.sin(q))**2*(1-t)**4,zc-dp*np.cos(q)*m]
    c=loft(R,1,bW)
    over(c[:,:],110,.36,.034,21,.10,bW)
    def add(keep,count,L,w,curl,grav,seed,push,bones):
        p,d=grow(b,keep,count,seed);d=d*.55+np.array(push);v,f,U=locks(p-d*.02,d,L,w,curl,grav,seed);P.append(Part('hair',v,f,one(len(v),bones),'hair',U))
    add(lambda p:face(p) and mouth-.30<p[1]<mouth+.24 and abs(p[0])>.20 and p[2]>nose+.24 and p[2]<cz-.02,150,.36,.034,.03,1.6,12,(0,-.9,-.10),'Jaw')
    for s in(-1,1): # moustache: two sweeping brushes
        T2,n2=11,16;R=np.zeros((T2,n2,3))
        for a in range(T2):
            t=a/(T2-1);r=.058*np.sin(np.pi*min(1,.30+.70*t))**.8+.002;ctr=np.array([s*(.015+.40*t**.9),mouth+.075-.05*t-.27*t**2.4,nose+.115+.16*t**1.5]);tan=np.array([s*.4,-.05-.6*t,.2]);tan/=np.linalg.norm(tan);u=np.cross(tan,[0,0,1]);u/=np.linalg.norm(u);w2=np.cross(tan,u)
            for k in range(n2): q=2*np.pi*k/n2;m=1+.10*np.sin(q*5+4*t);R[a,k]=ctr+u*np.cos(q)*r*1.25*m+w2*np.sin(q)*r*m
        loft(R,1,lambda v:one(len(v),'Head'),rep=.5)
    T3,n3=12,46;R=np.zeros((T3,n3,3)) # hair to the shoulders, from temple to temple round the back
    for a in range(T3):
        t=a/(T3-1);y=by+.05-(by-neck+.12)*t
        for k in range(n3):
            q=np.pi*(.40+1.20*k/(n3-1));g=.035+.13*t+.018*np.sin(k*1.7+4*t)+.012*np.sin(k*3.1);R[a,k]=[(hw+g)*np.sin(q),y+(.07*np.sin(k*2.3)-.05)*t**3,cz-(hr+g)*np.cos(q)]
    hB=lambda v:(lambda t:{'Head':1-t,'HairB':t})(np.clip((eye[1]-v[:,1])/.7,0,1))
    h0=loft(R,1,hB,False);base=P[-1];over(h0,120,.42,.040,22,.10,hB)
    add(lambda p:face(p) and eye[1]+.085<p[1]<eye[1]+.150 and .035<abs(p[0])<.20 and p[2]<nose+.30,110,.15,.012,.01,.4,15,(0,.35,-.35),'BrowR')
    q=P[-1];s=q.v[:,0]<0;P[-1]=Part('hair',q.v,q.f,{'BrowL':s*1.,'BrowR':(~s)*1.},'hair',q.uv)
    # cuffs
    for S in 'RL':
        a=J['HandR' if S=='R' else 'HandL'];v,f=lathe([(.150,a[1]-.02),(.165,a[1]),(.172,a[1]+.24),(.155,a[1]+.27)],22,a[0],a[2],1,1.05);P.append(Part('coat',v,[q for q in f],one(len(v),'LowerArm'+S),'coat'))
    return P
