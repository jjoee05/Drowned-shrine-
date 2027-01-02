"""Tailoring for the bodies of assets/people (used by tools/player_bodies.py): our wardrobe has only modern jackets, so these are cut here from a loose shirt: a waistcoat or jerkin with a real edge, buttons, a neckcloth, a belt, a cloak clasp, a hem.
No pictures, nothing downloaded. Owner: front."""
import numpy as np
from folk_kin import Body,tubes,ss,lin
G=lambda a:1 if a.dtype==np.float32 else np.iinfo(a.dtype).max
class Cut: # a piece of cloth with one weight per bone at every corner, so that it can be cut anywhere
    def __init__(s,b,name):
        m=b.M[name];n=len(m['POSITION']);s.b=b;s.P=m['POSITION'].astype(float);s.U=m['TEXCOORD_0'].astype(float)/(G(m['TEXCOORD_0']) if m['_n']['TEXCOORD_0'] else 1);s.C=m['COLOR_0'][:,:3]/G(m['COLOR_0']);s.I=m['I'].reshape(-1,3).astype(int)
        w=m['WEIGHTS_0'].astype(float);w/=np.maximum(w.sum(1,keepdims=True),1e-9);s.W=np.zeros((n,len(b.names)));[np.add.at(s.W,(np.arange(n),m['JOINTS_0'][:,k].astype(int)),w[:,k]) for k in range(4)];s.like=name
    def weld(s): _,w=np.unique(np.round(s.P,4),axis=0,return_inverse=True);return w.ravel()
    def arm(s): return s.W[:,[i for i,n in enumerate(s.b.names) if n[:-1] in('UpperArm','LowerArm','Hand')]].sum(1)
    def smooth(s,times,mask=1.,k=.5): # irons the lumps out; the cloth keeps its width
        w=s.weld();n=w.max()+1;Q=np.zeros((n,3));Q[w]=s.P;M=np.zeros(n);M[w]=mask;t=w[s.I];E=np.unique(np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1),axis=0);E=E[E[:,0]!=E[:,1]];d=np.maximum(np.bincount(E.ravel(),minlength=n),1)[:,None]
        for i in range(times*2):
            a=np.zeros_like(Q);np.add.at(a,E[:,0],Q[E[:,1]]);np.add.at(a,E[:,1],Q[E[:,0]]);Q=Q+(a/d-Q)*(M[:,None]*(k if i%2==0 else -k*1.04))
        s.P=Q[w]
    def normals(s):
        w=s.weld();n=w.max()+1;Q=np.zeros((n,3));Q[w]=s.P;t=w[s.I];f=np.cross(Q[t[:,1]]-Q[t[:,0]],Q[t[:,2]]-Q[t[:,0]]);r=np.zeros_like(Q);[np.add.at(r,t[:,e],f) for e in range(3)];return (r/np.maximum(np.linalg.norm(r,axis=1,keepdims=True),1e-9))[w]
    def clip(s,f): # keeps f>0, the edge cut clean through the triangles
        A=np.hstack([s.P,s.U,s.C,s.W]);A=list(A);I=[];mem={};f=np.asarray(f,float)
        def mid(i,j):
            k=(min(i,j),max(i,j))
            if k not in mem: t=f[k[0]]/(f[k[0]]-f[k[1]]);mem[k]=len(A);A.append(A[k[0]]*(1-t)+A[k[1]]*t)
            return mem[k]
        for t in s.I:
            o=[]
            for e in range(3):
                i,j=t[e],t[(e+1)%3]
                if f[i]>0:o.append(i)
                if (f[i]>0)!=(f[j]>0):o.append(mid(i,j))
            for e in range(1,len(o)-1):I.append((o[0],o[e],o[e+1]))
        A=np.array(A);I=np.array(I);u=np.unique(I);r=np.zeros(len(A),int);r[u]=np.arange(len(u));A=A[u];s.I=r[I];s.P,s.U,s.C,s.W=A[:,:3],A[:,3:5],A[:,5:8],A[:,8:];return s
    def edges(s,least=.5): # the open edges, as lines of corners
        w=s.weld();t=w[s.I];first={};[first.setdefault(int(k),i) for i,k in enumerate(w)];seen={}
        for a,b,c in t:
            for x,y in((a,b),(b,c),(c,a)):
                if x!=y:seen[(x,y)]=seen.get((x,y),0)+1
        nx={}
        for (x,y),_ in seen.items():
            if (y,x) not in seen:nx.setdefault(x,[]).append(y)
        out=[]
        while nx:
            a=next(iter(nx));L=[a]
            while L[-1] in nx:
                q=nx[L[-1]];y=q.pop()
                if not q:del nx[L[-1]]
                L.append(y)
                if y==a:break
            q=[first[int(k)] for k in L];p=s.P[q]
            if np.linalg.norm(np.diff(p,axis=0),axis=1).sum()>least:out.append(np.array(q))
        return out
    def put(s,name,colour,shade=.5): # back onto the body
        l=s.C@[.2126,.7152,.0722];c=np.clip(lin(colour)*((l/max(l.mean(),1e-6))**shade)[:,None],0,1);N=s.normals();keep=s.b.M.get(s.like)
        s.b.add(name,s.like,s.P,s.I,c,{n:s.W[:,i] for i,n in enumerate(s.b.names) if s.W[:,i].max()>0});m=s.b.M[name];m['NORMAL']=(N*G(m['NORMAL'])).astype(m['NORMAL'].dtype);m['TEXCOORD_0']=(s.U*(G(m['TEXCOORD_0']) if m['_n']['TEXCOORD_0'] else 1)).astype(m['TEXCOORD_0'].dtype)
def pipe(s,name,colour,r=.016,step=.085,least=.5,flat=1.,k=4,only=None): # a cord or a turned hem along every open edge
    L,Ws=[],[]
    for q in s.edges(least):
        p,w=s.P[q],s.W[q];
        if only is not None and not only(p):continue
        d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))];n=max(4,int(d[-1]/step));t=np.linspace(0,d[-1],n);closed=q[0]==q[-1]
        P=np.stack([np.interp(t,d,p[:,i]) for i in range(3)],1);W=np.stack([np.interp(t,d,w[:,i]) for i in range(w.shape[1])],1)
        for _ in range(2):
            a=np.roll(P[:-1],1,0) if closed else None
            if closed:c=P[:-1];c=(np.roll(c,1,0)+2*c+np.roll(c,-1,0))/4;P=np.vstack([c,c[:1]])
            else:P[1:-1]=(P[:-2]+2*P[1:-1]+P[2:])/4
        L.append((P,np.full(n,r),flat));Ws.append(np.tile(W,(k,1)))
    if not L:return
    P,I,U,N=tubes(L,k);W=np.concatenate(Ws);s.b.add(name,s.like,P,I,np.tile(lin(colour),(len(P),1)),{n:W[:,i] for i,n in enumerate(s.b.names) if W[:,i].max()>0})
def iron(b,name,times): # the lumps out of a pair of breeches
    n=next(n for n in b.M if n.startswith(name));s=Cut(b,n);s.smooth(times);m=b.M[n];m['POSITION']=s.P.astype(np.float32);N=s.normals();m['NORMAL']=(N*G(m['NORMAL'])).astype(m['NORMAL'].dtype)
def join(b,name,like,parts,colour,bone='Chest'): # parts = [(P,I,shade)], all on one bone or {bone:weight}
    P,I,C,at=[],[],[],0;c=lin(colour) if isinstance(colour,str) else np.array(colour)
    for p,i,h in parts:P.append(p);I.append(np.asarray(i)+at);C.append(np.clip(np.outer(np.broadcast_to(h,len(p)),c),0,1));at+=len(p)
    P=np.concatenate(P);W={bone:np.ones(len(P))} if isinstance(bone,str) else bone(P);b.add(name,like,P,np.concatenate(I),np.concatenate(C),W)
def turned(prof,k=14): # a small round thing facing -z: prof = [(radius, how far out)]
    P=np.array([[r*np.cos(a),r*np.sin(a),-o] for r,o in prof for a in np.arange(k)*2*np.pi/k]);I=[]
    for i in range(len(prof)-1):
        for h in range(k):a,b,c,d=i*k+h,i*k+(h+1)%k,(i+1)*k+h,(i+1)*k+(h+1)%k;I+=[[a,b,c],[b,d,c]]
    return P,np.array(I)[:,::-1]
def facing(P,I,q): # the same, told which way is out (from point q)
    n=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);o=((P[I].mean(1)-q)*n).sum();return I if o>0 else I[:,::-1]
def outfit(b,shirt='#d8cbb0',body='#5a3a26',kind='Tweed',edge='#2c1c12',neck='#e4dccb',button='#b98d3c',belt=None,hem=-.42,vee=.42,cutaway=True,skirt=False):
    """the loose tunic becomes a shirt; over it a waistcoat (or leather jerkin), buttons, a neckcloth, a belt"""
    T=next(n for n in b.M if n.startswith('tunic'));hy,cy,ny=b.B['Hips'][1],b.B['Chest'][1],b.B['Neck'][1]
    s=Cut(b,T);s.smooth(10);v=Cut(b,T);v.P,v.C=s.P.copy(),s.C.copy()
    # the waistcoat: the trunk of the shirt, ironed flat, a finger further out
    a=v.arm();v.smooth(22,1-ss(.3,.6,a));v.smooth(60,(1-ss(.2,.4,a))*ss(hy+.75,hy+.45,v.P[:,1])); # the knot of the tunic's own girdle goes
    v.P=v.P+v.normals()*(.040+.012*ss(hy+.5,hy,v.P[:,1]))[:,None]
    v.clip(.34-v.arm());x,y,z=v.P.T;v.clip(y-(hy+hem-.10*ss(.0,-.3,z)+.10*ss(0,.5,np.abs(x))*0))
    x,y,z=v.P.T;top=ny-.02;low=ny-vee-.25;w=.03+.25*np.clip((y-low)/(top-low),0,1)**.85;v.clip(np.where((z<.05)&(y>low),np.abs(x)-w,.1)+0*y);x,y,z=v.P.T;v.clip(ny+.03-y)
    if cutaway:x,y,z=v.P.T;lo=hy+.10;v.clip(np.where((z<0)&(y<lo),np.abs(x)-(lo-y)*.42,.1))
    nm='waist_'+kind;v.put(nm,body,.25);pipe(v,'edge_'+('Felt' if kind!='Leather' else 'Leather'),edge,.017)
    front=lambda y,x0=0.:(lambda q:q[:,2].min() if len(q) else -.4)(v.P[(np.abs(v.P[:,1]-y)<.07)&(np.abs(v.P[:,0]-x0)<.09)])
    ys=np.linspace(low-.03,hy+.16,6);P=[]
    for y in ys:p,i=turned([(.040,-.01),(.040,.010),(.030,.018),(.022,.012),(0,.014)],10);p=p+[.035,y,front(y)-.004];P.append((p,facing(p,i,[.035,y,front(y)+.1]),1))
    join(b,'button_Metal',nm,P,button)
    yy=np.linspace(low+.02,hy+.10,14);q=np.array([[0,y,front(y)-.004] for y in yy]);P,I,_,_=tubes([(q,np.full(14,.010),1)],4);join(b,'placket_Leather',nm,[(P,I,1)],edge)
    # the shirt: what the waistcoat hides of it goes, unless it is worn long
    if not skirt:s.clip(np.maximum(s.P[:,1]-(hy+hem+.16),s.arm()-.5)) # of the trunk only: under a short waistcoat the sleeves lost their ends (characters, 2 Jan)
    x,y,z=s.P.T;seen=np.where(z<.05,np.maximum(.34-np.abs(x),0)*((y>low-.15)|(y<hy+.2)),0);s.clip(np.maximum(s.arm()-.015,seen-.02)) # nor what nobody can see under it
    s.put(T,shirt,.30)
    # the neckband of the shirt: between the neckcloth and the edge of the shirt there was NOTHING (the skin under the old jackets is long gone) and one saw the forest through his throat (characters, 2 Jan)
    n=b.B['Neck'];K=28;A=np.arange(K)*2*np.pi/K;q=s.P[(s.arm()<.35)&(s.P[:,1]>n[1]-.55)];c0=np.array([n[0],n[2]+.03]);th=np.arctan2(q[:,0]-c0[0],-(q[:,2]-c0[1]));rr=np.hypot(q[:,0]-c0[0],q[:,2]-c0[1]);ry=[]
    for a_ in A:
        h=np.abs(np.angle(np.exp(1j*(th-a_))))<.22
        if not h.any(): ry.append((.40,n[1]-.20));continue
        e_=np.argsort(-(q[h][:,1]-rr[h]*.6))[:3];ry.append((rr[h][e_].mean(),q[h][:,1][e_].mean()))
    ry=np.array(ry)
    for _ in range(2): ry=(np.roll(ry,1,0)+2*ry+np.roll(ry,-1,0))/4
    P=[];I=[];wi=abs(b.B['UpperArmL'][0])/.60*.185
    for f_ in(0,.3,.6,.85,1.,1.12): # from inside the neckcloth down to the edge of the shirt, and a thumb's breadth in under it
        r_=wi+(ry[:,0]-.012-wi)*min(f_,1)+(.05 if f_>1 else 0);y_=(n[1]+.07)+(ry[:,1]-n[1]-.07)*min(f_,1)**.8-(.085 if f_>1 else .012*f_);side=ss(.30,.75,np.abs(np.angle(np.exp(1j*A))))*ss(0,.5,f_);y_=y_-.060*side;r_=r_-.022*side;P+=[[c0[0]+r_[k]*np.sin(a_),y_[k],c0[1]-r_[k]*np.cos(a_)] for k,a_ in enumerate(A)]
    for i in range(5):
        for k in range(K): u_,v_,w_,x_=i*K+k,i*K+(k+1)%K,(i+1)*K+k,(i+1)*K+(k+1)%K;I+=[[u_,v_,w_],[v_,x_,w_]]
    P=np.array(P);hi=ss(n[1]-.06,n[1]+.07,P[:,1]);join(b,'collar_Linen',T,[(P,facing(P,np.array(I),[n[0],n[1]-.5,c0[1]]),.92)],shirt,lambda P:{'Neck':hi*.6,'Chest':1-hi*.6})
    # the neckcloth: wound twice, knotted, two short ends
    n=b.B['Neck'];L=[];wd=abs(b.B['UpperArmL'][0])/.60 # a slighter neck, a closer cloth; and behind it stays inside the collar
    for k,(h,r) in enumerate(((-.02,.245*wd),(.055,.225*wd),(.12,.205*wd))):
        t=np.linspace(0,2*np.pi,25);L.append((np.stack([n[0]+r*np.sin(t),n[1]+h+.035*np.cos(t)*-1+.008*np.sin(3*t+k),n[2]+.03-r*np.where(np.cos(t)>0,1.08,.72)*np.cos(t)],1),np.full(25,.046),1.35))
    zf=n[2]+.03-.265*wd
    L.append((np.array([[-.055,n[1]-.03,zf-.02],[0,n[1]-.035,zf-.055],[.055,n[1]-.03,zf-.02]]),np.array([.045,.062,.045]),1.))
    for e,l in((-1,.30),(1,.24)):
        t=np.linspace(0,1,7);yq=n[1]-.06-l*t;L.append((np.stack([e*(.02+.05*t),yq,np.minimum(zf-.045,[front(y_,e*.06)+.05 if y_<low+.1 else zf-.045-.10*(n[1]-y_) for y_ in yq])],1),.040+.030*t,.35))
    P,I,U,N=tubes(L,8);sh=.82+.18*np.sin(N*2.1+U*9)**2;ch=ss(n[1]-.02,n[1]+.12,P[:,1]);join(b,'tie_Linen',T,[(P,I,sh)],neck,lambda P:{'Neck':ch*.6,'Chest':1-ch*.6})
    if belt: # round the waist over everything
        y0=hy+.20;K=40;A=np.arange(K)*2*np.pi/K;R=[]
        for dy in(-.065,.065):
            q=v.P[np.abs(v.P[:,1]-y0-dy)<.08];t=np.arctan2(q[:,0],-q[:,2]);rr=np.hypot(q[:,0],q[:,2]);R.append(np.array([rr[np.abs((t-a+np.pi)%(2*np.pi)-np.pi)<.20].max(initial=.4) for a in A]))
        r=np.maximum(*R);r=(np.roll(r,1)+2*r+np.roll(r,-1))/4+.022;P=np.array([[r[h]*np.sin(a)*q,y0+dy,-r[h]*np.cos(a)*q] for dy,q in((-.07,.985),(-.066,1.),(.066,1.),(.07,.985)) for h,a in enumerate(A)]);I=[]
        for i in range(3):
            for h in range(K):a,c,d,e=i*K+h,i*K+(h+1)%K,(i+1)*K+h,(i+1)*K+(h+1)%K;I+=[[a,c,d],[c,e,d]]
        I=np.array(I);f=np.cross(P[I[:,1]]-P[I[:,0]],P[I[:,2]]-P[I[:,0]]);I=I if (f*P[I].mean(1)*[1,0,1]).sum()>0 else I[:,::-1]
        on=lambda P:{'Hips':np.full(len(P),.6),'Chest':np.full(len(P),.4)};join(b,'belt_Leather',nm,[(P,I,1)],belt,on)
        z=-r[0]-.012;S=np.array([[-.10,-.085],[.10,-.085],[.10,.085],[-.10,.085],[-.10,-.085],[.10,-.085]]);q=np.stack([S[:,0],y0+S[:,1],np.full(6,z)],1);q2=np.array([[0,y0+.085,z-.008],[0,y0,z-.016],[0,y0-.085,z-.008]]);P,I,_,_=tubes([(q,np.full(6,.018),1),(q2,np.full(3,.012),1)],6);join(b,'buckle_Metal',nm,[(P,I,1)],button,on)
    return v
def clasp(b,plain=False): # two brooches on the collar, a star in a raised ring, and a chain of links between them. White: client/RankClasp gives it the metal of his rank
    n0=next(n for n in b.M if n.startswith('clasp'));p=b.M[n0]['POSITION'];xs=np.abs(p[:,0]).max();far=p[np.abs(p[:,0])>xs*.9];c=np.array([xs*.93,far[:,1].mean(),far[:,2].min()+.01]);parts=[]
    for e in(-1,1):
        q=c*[e,1,1];P,I=turned([(.098,-.02),(.098,.018),(.088,.030),(.076,.018),(.070,.010),(0,.010)],20);P=P+q;parts.append((P,facing(P,I,q+[0,0,.1]),np.r_[np.full(40,.75),np.full(20,1.),np.full(20,.7),np.full(40,.42)]))
        a=np.arange(16)*np.pi/8+np.pi/2;r=np.where(np.arange(16)%2==0,.062,.022);S=np.vstack([np.stack([r*np.cos(a),r*np.sin(a),np.full(16,-.014)],1),[[0,0,-.034]]])+q;I=np.array([[i,(i+1)%16,16] for i in range(16)]);parts.append((S,facing(S,I,q+[0,0,.1]),1.))
    L=[];N=17
    if plain:t=np.linspace(0,1,9);L.append((np.stack([(2*t-1)*(c[0]-.09),c[1]-.17*(1-(2*t-1)**2)-.02,c[2]-.045-.035*(1-(2*t-1)**2)],1),np.full(9,.013),1)) # from across a hall
    for k in range(0 if plain else N): # links, turned by turns: a chain, not a row of dots
        t=(k+.5)/N;f=lambda t:np.array([(2*t-1)*(c[0]-.09),c[1]-.17*(1-(2*t-1)**2)-.02,c[2]-.045-.035*(1-(2*t-1)**2)]);m=f(t);d=f(t+.01)-f(t-.01);d/=np.linalg.norm(d);u=np.cross(d,[0,0,1.]);u/=np.linalg.norm(u);w=np.cross(d,u);o=u if k%2 else w;g=np.linspace(0,2*np.pi,9);L.append((m+np.outer(np.cos(g)*.032,d)+np.outer(np.sin(g)*.018,o),np.full(9,.0075),1))
    P,I,_,_=tubes(L,4);parts.append((P,I,.9));b.drop('clasp');join(b,n0,next(n for n in b.M if n.startswith('cloak')),parts,np.array([.86,.86,.86]))
def drape(b,most=.85,reach=.42): # a cloak lies ON the shoulder: where it does, it goes with the arm as the shirt under it does, less and less further off. Before this a raised arm came through it
    T=Cut(b,next(n for n in b.M if n.startswith('tunic')));a=T.arm();up=[b.names.index('UpperArm'+k) for k in 'RL']
    for n in [n for n in b.M if n.startswith('cloak')]:
        s=Cut(b,n);d2=((s.P[:,None]-T.P[None])**2).sum(2);o=np.argsort(d2,1)[:,:12];d=np.sqrt(np.take_along_axis(d2,o,1));w=1/(d+.03);w/=w.sum(1,keepdims=True);side=(s.P[:,0]>0)==(T.P[T.W[:,up[0]].argmax(),0]>0)
        k=(a[o]*w).sum(1)*ss(reach,.10,d[:,0])*most*ss(b.B['Chest'][1]-.15,b.B['UpperArmR'][1]-.12,s.P[:,1]);have=s.arm();k=np.maximum(k,have)
        for e in range(2): # soft from corner to corner
            q=s.weld();t=q[s.I];z=np.zeros(q.max()+1);z[q]=k;N=np.zeros_like(z);C=np.zeros_like(z)
            for x,y in((0,1),(1,2),(2,0)):np.add.at(N,t[:,x],z[t[:,y]]);np.add.at(C,t[:,x],1)
            k=((z+N/np.maximum(C,1))/2)[q]
        rest=s.W.copy();rest[:,up]=0;rest/=np.maximum(rest.sum(1,keepdims=True),1e-9);W=rest*(1-k)[:,None];W[np.arange(len(k)),np.where(side,up[0],up[1])]=k
        m=b.M[n];m['POSITION']=(s.P+s.normals()*(.045*ss(.40,.12,d[:,0])*ss(b.B['Chest'][1],b.B['UpperArmR'][1]-.1,s.P[:,1]))[:,None]).astype(np.float32);i=np.argsort(-W,1)[:,:4];v=np.take_along_axis(W,i,1);v/=v.sum(1,keepdims=True);m['JOINTS_0']=i.astype(m['JOINTS_0'].dtype);m['WEIGHTS_0']=(v*G(m['WEIGHTS_0'])).astype(m['WEIGHTS_0'].dtype) # and a thumb's breadth of air over the waistcoat
    C=Cut(b,next(n for n in b.M if n.startswith('cloak')))
    for n in [n for n in b.M if n.startswith('lining')]: # sewn to the cloth: it goes where the cloth over it goes, and lies a hair further in
        s=Cut(b,n);d2=((s.P[:,None]-C.P[None])**2).sum(2);o=np.argsort(d2,1)[:,:6];w=1/(np.sqrt(np.take_along_axis(d2,o,1))+.004);w/=w.sum(1,keepdims=True);W=(C.W[o]*w[...,None]).sum(1);N=(C.normals()[o]*w[...,None]).sum(1);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);gap=((s.P-(C.P[o]*w[...,None]).sum(1))*N).sum(1)
        m=b.M[n];m['POSITION']=(s.P-N*np.clip(gap+.022,0,.05)[:,None]).astype(np.float32);i=np.argsort(-W,1)[:,:4];v=np.take_along_axis(W,i,1);v/=v.sum(1,keepdims=True);m['JOINTS_0']=i.astype(m['JOINTS_0'].dtype);m['WEIGHTS_0']=(v*G(m['WEIGHTS_0'])).astype(m['WEIGHTS_0'].dtype)
def hem(b,colour,r=.022): # a turned, stitched edge all round the cloak
    s=Cut(b,next(n for n in b.M if n.startswith('cloak')));pipe(s,'hem_Felt',colour,r,.11,1.,.7,4)
