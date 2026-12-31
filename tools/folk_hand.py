"""tools/folk_hand.py : everybody gets a hand. As made, four fingers were one block on one joint (a mitten). The player's own hand (assets/people/hand_right.glb.xz, chat "hands") is made light, fitted to each person's wrist, size and skin, with a knuckle and a middle joint in every finger:
bones Thumb1R Thumb2R Index1R Index2R Middle.. Ring.. Pinky.. (and L) on HandR/L. How they bend: client/Anim/folk_fingers.luau. FingersR stays (it holds nothing now) so that whatever hangs on it keeps its place. Used by tools/folk_lean.py. Owner: characters."""
import lzma,os,numpy as np
SHARE,CUT=.066,.44 # how much of it stays; where the forearm ends (in the hand's own measure)
F=('Thumb','Index','Middle','Ring','Pinky');_f=None
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((np.asarray(x,float)-a)/(b-a),0,1))
def turn(axis,a):
    x,y,z=axis/np.linalg.norm(axis);c,s=np.cos(a),np.sin(a);C=1-c;return np.array([[c+x*x*C,x*y*C-z*s,x*z*C+y*s],[y*x*C+z*s,c+y*y*C,y*z*C-x*s],[z*x*C-y*s,z*y*C+x*s,c+z*z*C]])
def fine():
    global _f
    if _f is not None: return _f
    from folk_kin import Body
    from folk_lean import thin,u8
    b=Body(lzma.open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../assets/people/hand_right.glb.xz')).read());A=list(b.M.values());m=A[0];at=0;I=[]
    for x in A: I.append(x['I'].astype(np.int64)+at);at+=len(x['POSITION'])
    for k in list(m):
        if isinstance(m[k],np.ndarray) and k!='I': m[k]=np.concatenate([x[k] for x in A])
    m['I']=np.concatenate(I).astype(np.uint32);b.M={'fine_Skin':m};thin(b,SHARE)
    P,N=m['POSITION'].astype(float),m['NORMAL'][:,:3].astype(float)/u8(m['NORMAL']);C=m['COLOR_0'][:,:3].astype(float)/u8(m['COLOR_0']);W=m['WEIGHTS_0'].astype(float);W/=W.sum(1,keepdims=True);J=m['JOINTS_0'].astype(int);T=m['I'].reshape(-1,3).astype(int)
    g={'Forearm':0,'Hand':1,'Root':0};names=['LowerArm','Hand'];Bt={};half={}
    for f in F:
        for k in (1,2): g[f+str(k)]=len(names);names.append(f+str(k));Bt[f+str(k)]=b.B[f+str(k)]
        g[f+'3']=g[f+'H3']=len(names)-1;half[f+'H1']=(1,g[f+'1']);half[f+'H2']=(g[f+'1'],g[f+'2']) # these go half way with their joint: so the skin stays whole
    w=np.zeros((len(P),len(names)))
    A1=np.array([half[n][0] if n in half else g[n] for n in b.names]);A2=np.array([half[n][1] if n in half else g[n] for n in b.names])
    for z in range(4):
        for A_ in(A1,A2): np.add.at(w,(np.arange(len(P)),A_[J[:,z]]),W[:,z]*.5)
    for f in F[1:]: # the last joint never bends by itself: it has its curve already
        t=sum(((J==b.names.index(f+n))*W).sum(1) for n in('3','H3'))[:,None];R=turn(np.array([0,1.,0]),.38);c=b.B[f+'3'];P=P*(1-t)+((P-c)@R.T+c)*t;N=N*(1-t)+(N@R.T)*t
    thin_=1-.34*ss(-.02,.26,P[:,2]);P[:,0]*=thin_;P[:,1]*=thin_ # under the cuff there is only an arm
    k=P[:,2]<CUT;T=T[k[T].all(1)];u=np.unique(T);r=np.zeros(len(P),int);r[u]=np.arange(len(u));palm=(P[:,2]<-.2)&(P[:,2]>-.8)
    _f=dict(P=P[u],N=N[u]/np.maximum(np.linalg.norm(N[u],axis=1,keepdims=True),1e-9),C=C[u]/np.median(C[palm],0),W=w[u],T=r[T],names=names,B=Bt,long=-P[:,2].min());return _f
def give(b):
    from folk_lean import u8
    Hs=[n for n in b.M if n.endswith('_Skin')] # a strip of the left wrist is kept with the head
    if not any(n.startswith('hands') for n in Hs) or 'HandR' not in b.B or 'Index1R' in b.B: return
    f=fine()
    for S in 'RL':
        e=1 if S=='R' else -1;h=b.B['Hand'+S];own=[i for i,n in enumerate(b.names) if n in('LowerArm'+S,'Hand'+S,'Fingers'+S)];long=0;tone=[]
        for n in Hs:
            m=b.M[n];W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);on=(np.isin(m['JOINTS_0'],own)*W).sum(1)>.6
            if not on.any(): continue
            P=m['POSITION'].astype(float)
            if n.startswith('hands'): long=max(long,np.linalg.norm(P[on]-h,axis=1).max());tone.append(m['COLOR_0'][on][:,:3].astype(float)/u8(m['COLOR_0']));like=n
            T=m['I'].reshape(-1,3).astype(int);t_=(P-h)@((h-b.B['LowerArm'+S])/np.linalg.norm(h-b.B['LowerArm'+S]));fore=on&(t_<-.10)&('costume_Tweed' in b.M) # short sleeves show the forearm: there it stays, a little thinner where the wristlet sits
            if fore.any():
                ax=(h-b.B['LowerArm'+S])/np.linalg.norm(h-b.B['LowerArm'+S]);near=on&(np.abs(t_+.12)<.06);c0=(P[near].max(0)+P[near].min(0))/2;r_=(P-c0)-((P-c0)@ax)[:,None]*ax;P=P-r_*(.30*ss(-.34,-.24,t_)*fore)[:,None];m['POSITION']=P.astype(np.float32)
            hip=(np.isin(m['JOINTS_0'],[i for i,x in enumerate(b.names) if x.startswith(('Hips','Thigh'))])*W).sum(1)>.5 # scraps of hip that came through the trousers
            T=T[~((on&~fore)[T].any(1)|hip[T].any(1))];m['I']=T.ravel().astype(np.uint32)
        d=b.B['Fingers'+S]-h;y=-d/np.linalg.norm(d);x=np.array([e*1.,0,0]);x-=y*(x@y);x/=np.linalg.norm(x);z=np.cross(x,y)*e # back of the hand, up the arm, away from the thumb
        k=long/f['long']*1.0;Q=lambda p:h+k*(p[...,[0]]*x-p[...,[1]]*z*1.0+p[...,[2]]*y)
        P=Q(f['P']);N=f['N'][:,[0]]*x-f['N'][:,[1]]*z+f['N'][:,[2]]*y;T=f['T'] if S=='R' else f['T'][:,::-1]
        for n in f['names'][2:]:
            i=len(b.N);b.N.append({'name':n+S,'translation':[0,0,0]});p=n[:-1]+'1' if n[-1]=='2' else 'Hand';j=next(q for q,v in enumerate(b.N) if v['name']==p+S);b.N[j].setdefault('children',[]).append(i);b.par[i]=j;b.names.append(n+S);b.B[n+S]=Q(f['B'][n][None])[0]
        c=np.median(np.concatenate(tone),0);b.add('fine'+S.lower()+'_Skin',like,P,T,np.clip(c*np.clip(f['C'],.25,1.7),0,1),{n+S:f['W'][:,i] for i,n in enumerate(f['names'])})
        m=b.M['fine'+S.lower()+'_Skin'];m['NORMAL'][:,:3]=(N*u8(m['NORMAL'])).astype(m['NORMAL'].dtype)
    for n in Hs:
        m=b.M[n];T=m['I'].reshape(-1,3).astype(int)
        if not len(T): del b.M[n];continue
        u=np.unique(T);r=np.zeros(len(m['POSITION']),np.uint32);r[u]=np.arange(len(u))
        for a in list(m):
            if isinstance(m[a],np.ndarray) and a!='I': m[a]=m[a][u]
        m['I']=r[T].ravel().astype(np.uint32)
