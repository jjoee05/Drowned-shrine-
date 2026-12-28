"""Shade, folds and a cloak. Owner: people."""
import ctypes,numpy as np,cv2,os
L=ctypes.CDLL(os.environ.get('BAKE','/tmp/wz/bake.so'));F=np.ctypeslib.ndpointer(np.float32,flags='C');I=np.ctypeslib.ndpointer(np.int32,flags='C');U=np.ctypeslib.ndpointer(np.uint8,flags='C')
L.ao.argtypes=[F,ctypes.c_int,I,ctypes.c_int,F,F,ctypes.c_int,ctypes.c_int,ctypes.c_float,F];L.paint.argtypes=[F,F,ctypes.c_int,I,ctypes.c_int,ctypes.c_int,F,U]
f32=lambda a:np.ascontiguousarray(a,np.float32);i32=lambda a:np.ascontiguousarray(a,np.int32)
def shade(parts,solid,rays=96,reach=.9): # every part gets p['ao'], shaded by the solid ones (hair cards let light through)
    vs=[];ts=[];o=0
    for p in parts:
        if p['name'] in solid: vs.append(p['v']);ts.append(p['i']+o);o+=len(p['v'])
    v=f32(np.concatenate(vs));t=i32(np.concatenate(ts))
    for p in parts:
        a=np.zeros(len(p['v']),np.float32);L.ao(v,len(v),t,len(t)//3,f32(p['v']),f32(p['n']),len(a),rays,reach,a);p['ao']=a
def page(p,at,S=1024): # vertex facts → picture (S,S,c), mask; edges run on past the island
    at=f32(at.reshape(len(p['v']),-1));c=at.shape[1];im=np.zeros((S,S,c),np.float32);mk=np.zeros((S,S),np.uint8);L.paint(f32(p['uv']),at,c,i32(p['i']),len(p['i'])//3,S,im,mk)
    for _ in range(10):
        m=(mk>0).astype(np.float32);k=np.ones((3,3),np.float32);s=cv2.filter2D(im,-1,k,borderType=cv2.BORDER_CONSTANT).reshape(S,S,c);w=cv2.filter2D(m,-1,k,borderType=cv2.BORDER_CONSTANT);g=(mk==0)&(w>0);im[g]=s[g]/w[g][:,None];mk[g]=1
    return im,mk>0
def noise(P,f,seed=0): # smooth 3-D noise from a few turned waves: enough to bend a fold
    r=np.random.default_rng(seed);n=0
    for i in range(7):
        d=r.normal(size=3);d/=np.linalg.norm(d);n=n+np.sin((P@d.astype(np.float32))*f*(.6+.25*i)+r.uniform(0,7))
    return n/7
def folds(P,spots): # P (h,w,3) positions. spots = [(centre, axis the folds run round, reach, how many a stud, depth, tilt)]
    H=np.zeros(P.shape[:2],np.float32)
    for c,ax,reach,k,d,tilt in spots:
        q=P-np.float32(c);ax=np.float32(ax)/np.linalg.norm(ax);along=q@ax;r=np.linalg.norm(q,axis=2);side=q@np.float32([1,0,0])+q@np.float32([0,0,1])*.6
        w=np.exp(-(along/reach)**2)*np.exp(-np.maximum(r-reach*1.4,0)**2/(reach*.5)**2);ph=along*k*6.283+side*tilt*6.283+2.6*noise(P,2.6,int(abs(c[1])*97));H+=d*w*(1-np.abs(np.sin(ph/2))**.8)*(.6+.4*noise(P,4,3))
    return H
def mix_normals(a,b): # detail over folds, both 0..255 pictures (b,g,r = z,y,x)
    A=a/127.5-1;B=b/127.5-1;x=A[...,2]+B[...,2];y=A[...,1]+B[...,1];z=np.maximum(A[...,0]*B[...,0],.05);l=np.sqrt(x*x+y*y+z*z);return np.dstack([z/l,y/l,x/l])*127.5+127.5
def cloak(b,J,part,names,under,hem=1.15,seed=4):
    """a heavy travelling cloak: hangs from the shoulders, open in front, folds that deepen towards the hem. Two skins, wool out and lining in"""
    nu,nv=112,40;r=np.random.default_rng(seed);sh=J['UpperArmR'][1]+.16;nk=J['Neck'][1]+.12;u=np.linspace(0,1,nu);t=np.linspace(0,1,nv)
    amp=r.uniform(.5,1.2,12);phs=np.cumsum(r.uniform(.75,1.3,12));out=[]
    def ring(T):
        g=np.interp(T,[0,.09,.13,.17,.22,.32,1],[.52,.62,.95,1.75,2.55,2.95,2.80]);a=(u-.5)*2*(np.pi-g*.62)+np.pi # 0 = front (-z)
        y=np.interp(T,[0,.035,.07,.11,.16,.23,1],[nk+.10,nk+.01,nk-.07,sh+.05,sh-.12,sh-.5,hem]);rx=np.interp(T,[0,.035,.07,.11,.16,.23,.45,1],[.345,.32,.37,.70,.93,1.0,1.03,1.26]);rz=np.interp(T,[0,.035,.07,.11,.16,.23,.45,1],[.36,.33,.36,.45,.53,.58,.64,.94])
        f=np.interp(T,[0,.12,.3,1],[0,.006,.04,.135]);ph=u*2*np.pi*8.5;w=np.sin(ph+1.3*np.sin(ph*.37+T*1.2))+.45*np.sin(ph*2.1+2+T*2);w=np.sign(w)*np.abs(w)**.8
        k=1+f*w/np.maximum(rx,.3);x=np.sin(a)*rx*k;zz=-np.cos(a)*rz*k+.05+np.interp(T,[0,.2,1],[.02,.04,.10]);yy=y+np.interp(T,[0,.1,1],[0,0,.03])*w*.5
        return np.stack([x,yy,zz],1)
    g=np.stack([ring(T) for T in t]);v=g.reshape(-1,3);f=[];ft=[]
    # keep it off the coat: wherever the coat is further out along the same line from the spine, move past it
    sh0=J['UpperArmR'][1];c=under['v'];c=c[~((np.abs(c[:,0])>.62)&(c[:,1]<sh0-.42))];ca=np.arctan2(c[:,0],-c[:,2]);cr=np.hypot(c[:,0],c[:,2]-.05)
    for _ in range(2):
        va=np.arctan2(v[:,0],-v[:,2]);vr=np.hypot(v[:,0],v[:,2]-.05);push=np.zeros(len(v))
        for i in range(len(v)):
            if v[i,1]<J['HandR'][1]-.3: continue
            m=(np.abs(c[:,1]-v[i,1])<.10)&(np.abs((ca-va[i]+np.pi)%(2*np.pi)-np.pi)<.12)
            if m.any(): push[i]=max(0,cr[m].max()+.055-vr[i])
        push=cv2.GaussianBlur(np.float32(push.reshape(nv,nu)),(0,0),1.6).reshape(-1)*1.35;k=1+push/np.maximum(vr,.2);v[:,0]*=k;v[:,2]=(v[:,2]-.05)*k+.05
    for i in range(nv-1):
        for j in range(nu-1): q=(i*nu+j,i*nu+j+1,(i+1)*nu+j+1,(i+1)*nu+j);f.append(q)
    uv=np.stack([np.tile(u,nv),1-np.repeat(t,nu)],1)
    W=np.zeros((len(v),len(names)));ix={k:i for i,k in enumerate(names)};T=np.repeat(t,nu);down=np.clip((T-.16)/.5,0,1)**1.2;rt=np.clip(v[:,0]/1.1*.5+.5,0,1);fr=np.clip(-v[:,2]/.8*.5+.5,0,1)
    W[:,ix['Chest']]=1-down
    for n,a in (('CloakFR',rt*fr),('CloakFL',(1-rt)*fr),('CloakBR',rt*(1-fr)),('CloakBL',(1-rt)*(1-fr))): W[:,ix[n]]=down*a
    # arms push it a little
    for S,s in (('R',1),('L',-1)):
        a=np.clip((s*v[:,0]-.55)/.4,0,1)*np.exp(-((T-.17)/.12)**2)*.35;W*=(1-a)[:,None];W[:,ix['UpperArm'+S]]+=a
    p=part('cloak',v,f,f,uv,W,names,'cloak');n=np.zeros_like(v);n[p['src']]=p['n'];q=part('lining',v-n*.035,[c[::-1] for c in f],[c[::-1] for c in f],uv,W,names,'lining')
    if (p['n'][:,2]*p['v'][:,2]).sum()<0: p['i']=p['i'].reshape(-1,3)[:,::-1].reshape(-1);p['n']=-p['n'];q['i']=q['i'].reshape(-1,3)[:,::-1].reshape(-1);q['n']=-q['n'];q['v']=q['v']+2*.035*n[q['src']]
    # the clasp: two cast roundels and a chain across the throat
    cv=[];cf=[];cu=[];cn=0
    def lathe(o,R,h):
        nonlocal cn
        P=[(0,h),(R*.35,h*1.05),(R*.5,h*.7),(R*.72,h*.95),(R*.95,h*.6),(R,0)];m=16
        for r0,z in P:
            for j in range(m): a=j/m*2*np.pi;cv.append(o+np.array([np.cos(a)*r0,np.sin(a)*r0,-z]));cu.append([.5+np.cos(a)*r0/R*.45,.5+np.sin(a)*r0/R*.45])
        for i in range(len(P)-1):
            for j in range(m): cf.append((cn+i*m+j,cn+(i+1)*m+j,cn+(i+1)*m+(j+1)%m,cn+i*m+(j+1)%m))
        cn+=len(P)*m
    row=int(.125*(nv-1));A=v[row*nu+1]+[0,0,-.03];B=v[row*nu+nu-2]+[0,0,-.03];lathe(A,.047,.022);lathe(B,.047,.022)
    for i in range(11): s=(i+1)/12;lathe(A*(1-s)+B*s-np.array([0,.10*np.sin(np.pi*s),.05*np.sin(np.pi*s)]),.011,.011)
    cv=np.array(cv);w=np.zeros((len(cv),len(names)));w[:,ix['Chest']]=1;z=part('clasp',cv,cf,cf,np.array(cu),w,names,'clasp')
    if (z['n'][:,2]).mean()>0: z['i']=z['i'].reshape(-1,3)[:,::-1].reshape(-1);z['n']=-z['n']
    return [p,q,z]
