"""Caps with a peak, scarves wound and hanging, shawls that drape. (v, uv, triangles) for crowd.py. Owner: people chat."""
import numpy as np,cv2
def grid(nu,nv,wrap=False):
    t=[]
    for i in range(nv-1):
        for j in range(nu if wrap else nu-1): a=i*nu+j;b=i*nu+(j+1)%nu;t+=[[a,a+nu,b],[b,a+nu,b+nu]]
    return np.array(t)
def closed(v,t): # a closed skin faces outwards
    a,b,c=v[t[:,0]],v[t[:,1]],v[t[:,2]];o=v.mean(0);return t if (np.cross(b-a,c-a)*(a-o)).sum()>0 else t[:,::-1]
def join(L):
    V=[];U=[];T=[];o=0
    for v,u,t in L: V.append(v);U.append(u);T.append(np.asarray(t)+o);o+=len(v)
    return np.concatenate(V),np.concatenate(U),np.concatenate(T)
def strand(p,d,L,w,r,g=.0,n=4): # one thread of a fringe: a thin three-sided taper that hangs
    v=[];u=[];t=[];d=np.array(d,float);s=np.cross(d,[0,0,1]);s=s/max(1e-6,np.linalg.norm(s)) if np.linalg.norm(s)>.1 else np.array([1.,0,0]);f=np.cross(s,d);q=np.array(p,float);k=r.uniform(-.25,.25,2)
    for i in range(n+1):
        h=w*(1-.45*i/n)
        for j in range(3): a=j*2.094;v.append(q+s*np.cos(a)*h+f*np.sin(a)*h);u.append([j/3*.05,i/n*L])
        q=q+(d+s*k[0]*i/n+f*k[1]*i/n)*L/n
    for i in range(n):
        for j in range(3): a=i*3+j;b=i*3+(j+1)%3;t+=[[a,b,a+3],[b,b+3,a+3]]
    v=np.array(v);return v,np.array(u),closed(v,np.array(t))
def front(pts,x,y,rx=.12,ry=.10,default=-.4): # how far forward the clothes stand at (x,y)
    q=pts[(np.abs(pts[:,0]-x)<rx)&(np.abs(pts[:,1]-y)<ry)];return q[:,2].min() if len(q) else default
def scarf(neck,body,r,long=1.0): # neck: points round the throat and collar; body: all clothes
    y0=neck['y'];zc=neck['z'];rx,rz=neck['rx'],neck['rz'];side=r.choice([-1,1]);out=[]
    def tube(P,N,W,H,nv=20,seed=0): # path, outward normals, half width (across), half thickness
        T=np.gradient(P,axis=0);T/=np.linalg.norm(T,axis=1,keepdims=True)+1e-9;N=N-(N*T).sum(1,keepdims=True)*T;N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-9;B=np.cross(T,N);s=np.concatenate([[0],np.cumsum(np.linalg.norm(np.diff(P,axis=0),axis=1))]);v=[];u=[]
        for i in range(len(P)):
            for j in range(nv):
                a=2*np.pi*j/nv;c,z=np.cos(a),np.sin(a);f=1+.30*np.sin(3*a*1+s[i]*3.1+seed)*np.abs(z)+.16*np.sin(5*a+s[i]*5.3+seed*2);sag=.012*np.sin(s[i]*9+4*c+seed)
                v.append(P[i]+B[i]*(np.sign(c)*abs(c)**.8*W[i])+N[i]*(np.sign(z)*abs(z)**.8*H[i]*f+sag));u.append([j/nv*2*(W[i]+H[i])*1.3,s[i]])
        t=grid(nv,len(P),True);v=np.array(v);c=np.repeat(P,nv,0);n=np.cross(v[t[:,1]]-v[t[:,0]],v[t[:,2]]-v[t[:,0]]);t=t if (n*(v[t[:,0]]-c[t[:,0]])).sum()>0 else t[:,::-1];return v,np.array(u),t
    n=150;a=np.linspace(-.35,2*np.pi*1.62,n)*side;k=np.linspace(0,1,n);g=.055+.075*k # each turn lies on the last
    P=np.stack([np.sin(a)*(rx+g),y0-.055+.075*np.sin(k*np.pi*2.2+.5)-.055*np.cos(a)+.035*np.sin(a*2+1),zc-np.cos(a)*(rz+g)],1);N=np.stack([np.sin(a),.25*np.ones(n),-np.cos(a)],1);out.append(tube(P,N,.115+.02*np.sin(k*17),np.full(n,.050),seed=r.uniform(0,6)))
    for m,(sx,L) in enumerate(((side*.10,1.45*long),(-side*.13,.85*long))):
        n=46;k=np.linspace(0,1,n);x=sx*(1+.9*k**1.5)+.02*np.sin(k*7+m);y=y0-.03-k*L;z=np.array([front(body,X,Y) for X,Y in zip(x,y)]);z=np.minimum(z,cv2.GaussianBlur(np.float32(z)[None],(0,0),3)[0])
        z=np.minimum(z,zc-rz-.05-.04*(1-k));z=np.minimum.accumulate(z[::1]) if 0 else z;z=cv2.GaussianBlur(np.float32(z)[None],(0,0),2.2)[0]-.045-.02*m;z[:4]=np.linspace(zc-rz-.10,z[4],4)
        P=np.stack([x,y,z],1);v,u,t=tube(P,np.tile([0,.1,-1.],(n,1)),.13+.03*k+.012*np.sin(k*13),np.full(n,.026),seed=r.uniform(0,6));out.append((v,u,t))
        for q in np.linspace(-.14,.14,13): out.append(strand([x[-1]+q,y[-1]+.012,z[-1]+r.uniform(-.012,.012)],[0,-1,0],r.uniform(.12,.17),.0075,r))
    return join(out)
def shawl(J,body,NK,r): # laid round the shoulders, crossed on the chest, a point behind
    nu,nv=104,34;u=np.linspace(0,1,nu);t=np.linspace(0,1,nv);sh=J['UpperArmR'][1];V=np.zeros((nv,nu,3));a=(u-.5)*2*np.pi*1.09+np.pi;f=np.cos(a) # a=0 front, overlap in front
    hem=sh-.95-.45*np.clip(-f,0,1)**2.2-.42*np.clip(f,0,1)**2.0+.05*np.sin(a*3)
    for i,T in enumerate(t):
        rx=np.interp(T,[0,.10,.22,.36,.5,1],[.27,.34,.58,.84,.97,1.04]);rz=np.interp(T,[0,.10,.22,.36,.5,1],[.25,.32,.43,.51,.55,.62]);y=np.interp(T,[0,.10,.22,.36,.5],[NK+.05,NK-.02,sh+.17,sh+.00,sh-.30]);w=np.clip((T-.5)/.5,0,1);y=y*(1-w)+hem*w
        lay=np.where(u>.5,1,0)*np.clip((np.abs(u-.5)-.42)/.05,0,1)*.05;v_neck=np.exp(-((np.abs(np.angle(np.exp(1j*a))))/.42)**2)*np.clip(1-T*3,0,1)*.24
        V[i]=np.stack([np.sin(a)*(rx+lay),y-v_neck,-np.cos(a)*(rz+lay)+.02],1)
    v=V.reshape(-1,3);sh0=sh;c=body;ca=np.arctan2(c[:,0],-c[:,2]);cr=np.hypot(c[:,0],c[:,2]);ov=np.repeat(np.where(u>.5,.04,0)[None],nv,0).reshape(-1)*np.tile(np.clip((np.abs(u-.5)-.40)/.06,0,1),nv)
    for _ in range(2):
        va=np.arctan2(v[:,0],-v[:,2]);vr=np.hypot(v[:,0],v[:,2]);push=np.zeros(len(v))
        for i in range(len(v)):
            m=(np.abs(c[:,1]-v[i,1])<.08)&(np.abs((ca-va[i]+np.pi)%(2*np.pi)-np.pi)<.10)
            if m.any(): push[i]=max(0,cr[m].max()+.05+ov[i]-vr[i])*(.55+.45*np.clip((sh-.15-v[i,1])/.3,0,1))
        push=np.maximum(cv2.GaussianBlur(np.float32(push.reshape(nv,nu)),(0,0),1.8).reshape(-1)*1.2,0);k=1+push/np.maximum(vr,.2);v[:,0]*=k;v[:,2]*=k
    # over the shoulder it must lie on top too
    for i in range(len(v)):
        m=(np.abs(c[:,0]-v[i,0])<.07)&(np.abs(c[:,2]-v[i,2])<.07)
        if abs(v[i,0])>.50: continue
        if m.any() and v[i,1]>sh-.25: v[i,1]=max(v[i,1],c[m][:,1].max()+.05) if c[m][:,1].max()-v[i,1]<.30 else v[i,1]
    G=v.reshape(nv,nu,3).astype(np.float32);G=np.stack([cv2.GaussianBlur(cv2.copyMakeBorder(G[...,q],3,3,3,3,cv2.BORDER_REFLECT_101 if 0 else cv2.BORDER_REPLICATE),(0,0),2.3)[3:-3,3:-3] for q in range(3)],2);G[...,1]+=.02;v=G.reshape(-1,3).astype(float)
    uv=np.stack([np.tile(u,nv)*5.6,np.repeat(t,nu)*1.9],1);out=[(v,uv,grid(nu,nv))];last=G[-1]
    S=[]
    for s in np.linspace(0,nu-1.001,170): i=int(s);p=last[i]*(1-s+i)+last[i+1]*(s-i);o=np.array([p[0],0,p[2]]);o/=np.linalg.norm(o)+1e-6;S.append(strand(p+[0,.01,0],np.array([0,-1.,0])+o*.12,r.uniform(.12,.18),.0072,r))
    T=grid(nu,nv);n=np.cross(v[T[:,1]]-v[T[:,0]],v[T[:,2]]-v[T[:,0]]);T=T if (n*(v[T[:,0]]*[1,0,1])).sum()>0 else T[:,::-1];return (v,uv,T),join(S),(np.angle(np.exp(1j*a)),last[:,1])
def cap(rx,rz,r): # eight pieces, a button, slumped on to a stiff peak
    n=96;prof=[(.99,-.10),(1.05,-.10),(1.065,-.02),(1.08,.05),(1.15,.09),(1.24,.15),(1.30,.23),(1.29,.32),(1.19,.41),(.98,.48),(.68,.53),(.35,.55),(.05,.555)];v=[];ln=r.uniform(-.05,.05)
    for R,y in prof:
        for k in range(n+1):
            a=2*np.pi*k/n;f=np.cos(a);c=np.abs(np.sin(a*4));puff=np.clip((R-1.0)/.3,0,1) if y<.3 else np.clip(1-(1.3-R)/1.6,0,1);q=R*(1-.030*np.exp(-(c/.16)**2)*(y>.1));yy=y-.020*np.exp(-(c/.14)**2)*(y>.2)
            z=-f*q;x=np.sin(a)*q;yy=yy-(.10*np.clip(f,0,1)**1.3)*np.clip((y-.05)/.25,0,1)-.05*np.clip(-f,0,1)*np.clip((y-.1)/.2,0,1)+ln*x*np.clip((y-.1)/.2,0,1);z=z-.12*np.clip((y-.05)/.3,0,1)
            v.append([x*rx,yy*rx,z*rz])
    v=np.array(v);uv=np.array([[k/n*2*np.pi*rx*1.15,i*.13*rx] for i in range(len(prof)) for k in range(n+1)]);T=grid(n+1,len(prof));T=closed(v,T);out=[(v,uv,T)]
    m,h=33,7;p=[];q=[] # the peak: two skins
    for s in(1,-1):
        for i in range(h):
            b=i/(h-1);R=np.full(m,1.05)
            for k in range(m): a=(k/(m-1)-.5)*2*1.12;l=.60*np.cos(a/1.12*np.pi/2)**.75;p.append([np.sin(a)*(1.05+.10*b*l)*rx,(-.085-.20*(b*l)**1.25-.05*b*(1-np.cos(a))+(.012 if s>0 else -.014)*(1-b*.6)+.05*(np.sin(a)**2))*rx,-(np.cos(a)*1.05+b*l)*rz]);q.append([k/(m-1)*.9,b*.35+(0 if s>0 else .5)])
    p=np.array(p);t1=grid(m,h)[:,::-1];t2=grid(m,h)+m*h;rim=[]
    for k in range(m-1): a,b=(h-1)*m+k,(h-1)*m+k+1;rim+=[[a,b,a+m*h],[b,b+m*h,a+m*h]]
    T=np.concatenate([t1,t2,rim]);out.append((p,np.array(q),closed(p,T)));b=[];w=[] # the button
    for i,(R,y) in enumerate(((.08,.53),(.075,.575),(.045,.60),(.002,.605))):
        for k in range(13): a=2*np.pi*k/12;b.append([np.sin(a)*R*rx,y*rx-.05*rx,-np.cos(a)*R*rx-.12*rz]);w.append([k/12*.3,i*.05])
    b=np.array(b);out.append((b,np.array(w),closed(b,grid(13,4))));return join(out)
