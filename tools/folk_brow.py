"""Eyebrows. They were a thin strip, like a line of ink, and on eleven people coal black whatever their hair. Now the strip is only the shadow under them and short hairs grow out of it, in the colour of their own hair:
upright by the nose, lying outwards along the bone, down at the end. They hang on BrowR and BrowL as the strip did. Used by tools/folk_lean.py. Owner: characters."""
import numpy as np
def brows(b):
    from folk_lean import u8
    from folk_kin import tubes
    N=[n for n in b.M if n.startswith('brow')]
    if len(N)!=1 or 'BrowR' not in b.names: return
    m=b.M[N[0]];P=m['POSITION'].astype(float);mid=lambda q:np.median(q['COLOR_0'][:,:3].astype(float)/u8(q['COLOR_0']),0)
    H=[q for n,q in b.M.items() if n.startswith('hair')] or [q for n,q in b.M.items() if n.startswith(('beard','tash'))];S=[(q['POSITION'].astype(float),q) for n,q in b.M.items() if n.startswith('head') and n.endswith('_Skin')]
    hair=mid(H[0]) if H else np.array([.3,.24,.2]);old=mid(m);l=hair@[.2126,.7152,.0722];c=hair*(.95 if l<.35 else .80) # brows are darker than the hair on the head
    if old.max()>.03: c=c*.6+old*.4 # somebody chose it
    sp=np.concatenate([p for p,_ in S]);ey=b.B['EyeR'];k=abs(ey[0])/.093;r=np.random.default_rng(len(P));L=[];C=[]
    man=any(n.startswith(('beard','tash')) for n in b.M)
    for s in (1,-1):
        q=P[P[:,0]*s>.004];x=q[:,0]*s;x0,x1=np.percentile(x,[1,99]);u=(x-x0)/(x1-x0)
        if len(q)<20: return
        fy,fz=np.polyfit(u,q[:,1],3),np.polyfit(u,q[:,2],3);f_=q[:,2]<np.polyval(fz,u)+1e-4;fz=np.polyfit(u[f_],q[f_,2],3);n=100 if man else 80
        for i in range(n):
            t=((i+r.uniform(0,1))/n)**.92;h=(.0105 if man else .0075)*k*np.sin(np.pi*np.clip(.16+.84*t,0,1))**.7*(1.25-.6*t);v=r.uniform(-1,1)
            p0=np.array([s*(x0+t*(x1-x0)),np.polyval(fy,t)+(v-.35)*h,np.polyval(fz,t)])
            sl=np.polyval(np.polyder(fy),t)/(x1-x0);a=np.arctan(sl)+(.80*(1-t)**2.5+.20*(1-t)-.08)-v*.22*(t>.3)+r.normal(0,.10) # which way it lies
            ln=(.024 if man else .020)*k*r.uniform(.75,1.2)*(1-.25*t);d=np.array([s*np.cos(a),np.sin(a),0]);g=np.linspace(0,1,4)[:,None];p=p0+d*ln*g
            for z in range(4): # on the skin, the tip a hair's breadth off it
                j=((sp[:,:2]-p[z,:2])**2).sum(1)+(sp[:,2]>p0[2]+.06)*9;j=np.argsort(j)[:4];w=1/(((sp[j,:2]-p[z,:2])**2).sum(1)+1e-6);tz=np.clip((p[z,0]*s-x0)/(x1-x0),0,1.08);p[z,2]=min((sp[j,2]*w).sum()/w.sum(),np.polyval(fz,tz))-(.002+.0050*np.sin(g[z,0]*2.2))*k
            L.append((p,(.0034 if man else .0029)*k*np.array([.8,1,.75,.12]),.6));C.append(c*r.uniform(.72,1.30))
    V,I,U,Q=tubes(L,3);b.add('browhair_Hair',N[0],V,I,np.clip(np.array(C)[Q]*(.88+.24*U)[:,None],.012,1),{'BrowR':np.ones(len(V))})
    A=np.concatenate([p for p,_ in S]);J=np.concatenate([q['JOINTS_0'].astype(int) for _,q in S]);F=np.concatenate([q['WEIGHTS_0'].astype(float)/u8(q['WEIGHTS_0']) for _,q in S]);ro=np.array([l[0][0] for l in L]);nr=np.array([(((A-o)**2).sum(1)).argmin() for o in ro])[Q] # each hair moves as the skin at its root does: raised brows do not leave it hanging in the air
    q=b.M['browhair_Hair'];q['JOINTS_0'][:]=J[nr].astype(q['JOINTS_0'].dtype);q['WEIGHTS_0'][:]=(F[nr]*u8(q['WEIGHTS_0'])).astype(q['WEIGHTS_0'].dtype)
    q=b.M['browhair_Hair'];q['NORMAL'][:,:3]=(np.array([0,.40,-.917])*u8(q['NORMAL'])).astype(q['NORMAL'].dtype) # lit as the brow bone is: a hair this thin has no light and shade of its own
    j=np.array([((sp-p)**2).sum(1).argmin() for p in P]);sc=np.concatenate([q['COLOR_0'][:,:3].astype(float)/u8(q['COLOR_0']) for _,q in S]);g=u8(m['COLOR_0']);m['COLOR_0'][:,:3]=((sc[j]*.62+c*.38)*g).astype(m['COLOR_0'].dtype)
