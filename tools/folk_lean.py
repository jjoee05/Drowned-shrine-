"""Lighter people: the same body with fewer triangles (tools/folk_lean.c). Called by tools/folk_smile.py, in deploy and here. A body was 100,000 triangles; five in a queue on a phone is half a million.
How much of each piece stays: a face more than a coat, for the face is what you stand in front of. Owner: characters."""
import ctypes,subprocess,os,sys,hashlib,numpy as np
D=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,D)
from folk_kin import Body
KEEP=[('button',1),('chain',1),('specs',1),('tassel',.8),('tie_Linen',1),('apron',.9),('head',.62),('eyes',.55),('fine',1),('cuffr',1),('cuffl',1),('hands',.42),('brow',.55),('tash',.60),('beardlong',1),('beard',.50),('hair',.42),('plait',.55),('hat',.40),('band',1),('sash',1),('locks',1),('monocle',1),('scarf',.55),('fringe',.85),('clasp',.45),('crystal',1),('staff',.55),('boots',.34),('ladyboots',.34),('lining',.22),('cloak',.38),('tie',.6),('shirt',.5)];CLOTH=.38;MOST=48000;LIGHT=.06;PAINT=.10 # how many studs out of place a whole turn of the light, or black for white, is worth
SO='/tmp/folk_lean_%s.so'%hashlib.md5(open(D+'/folk_lean.c','rb').read()).hexdigest()[:10]
if not os.path.exists(SO): subprocess.check_call(['gcc','-O2','-shared','-fPIC',D+'/folk_lean.c','-o',SO,'-lm'])
C=ctypes.CDLL(SO);C.lean.restype=ctypes.c_int
def u8(a): return 1 if a.dtype==np.float32 else np.iinfo(a.dtype).max
def eyes(b): # brown eyes were painted brick red
    for n,m in b.M.items():
        if n.startswith('eyes'):
            g=u8(m['COLOR_0']);c=m['COLOR_0'][:,:3].astype(float)/g;r=c[:,0];red=(r>.04)&(r>2.6*c[:,1])
            c[red]=np.stack([r*.78,r*.37+c[:,1]*.25,r*.09+c[:,2]*.4],1)[red];m['COLOR_0'][:,:3]=(c if g==1 else np.round(np.clip(c,0,1)*g)).astype(m['COLOR_0'].dtype)
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def pits(b): # under the arm the cloth went from chest to sleeve within one row, so a raised arm drew it into hard slats. The pull is spread over a hand's breadth
    if 'UpperArmR' not in b.B: return 0
    sh,el=b.B['UpperArmR'],b.B['LowerArmR'];n0=0;up=[b.names.index(k) for k in('UpperArmR','UpperArmL')]
    for n,m in b.M.items():
        if not n.startswith(('suit','coat','shirt','robe','jacket','dress','gown','waist')) or len(m['POSITION'])<800: continue
        P=m['POSITION'].astype(float);d=((np.abs(P[:,0])-sh[0]*.93)/.27)**2+((P[:,1]-sh[1]+.36)/.34)**2+((P[:,2]-sh[2])/.34)**2;g=ss(1,.35,d)
        if g.max()<=0: continue
        u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();T=k[m['I'].reshape(-1,3).astype(int)];E=np.unique(np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1),axis=0);E=E[E[:,0]!=E[:,1]]
        W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);F=np.zeros((len(P),len(b.names)));[np.add.at(F,(np.arange(len(P)),m['JOINTS_0'][:,z].astype(int)),W[:,z]) for z in range(4)]
        G=np.zeros((len(u),F.shape[1]));c=np.bincount(k,minlength=len(u))[:,None];np.add.at(G,k,F);G/=c;gu=np.zeros(len(u));gu[k]=g;near=np.where(gu>0)[0];use=G.any(0);H=G[:,use];deg=np.bincount(E.ravel(),minlength=len(u))[:,None]
        L_=1/np.maximum(np.linalg.norm(u[E[:,0]]-u[E[:,1]],axis=1),1e-3);dl=np.bincount(E.ravel(),np.repeat(L_,2),minlength=len(u))[:,None]
        for _ in range(PIT):
            S=np.zeros_like(H)
            for q in range(H.shape[1]): S[:,q]=np.bincount(E[:,0],L_*H[E[:,1],q],minlength=len(u))+np.bincount(E[:,1],L_*H[E[:,0],q],minlength=len(u))
            H=H+(S/np.maximum(dl,1e-9)-H)*(gu[:,None]*.9)*(dl>0)
        G[:,use]=H;C=np.where(g>0)[0];F=G[k[C]];o=np.argsort(-F,1)[:,:4];v=np.take_along_axis(F,o,1);v/=np.maximum(v.sum(1,keepdims=True),1e-9);h=u8(m['WEIGHTS_0'])
        if h>1: v=np.round(v*h);v[:,0]+=h-v.sum(1)
        m['WEIGHTS_0'][C]=v.astype(m['WEIGHTS_0'].dtype);m['JOINTS_0'][C]=o.astype(m['JOINTS_0'].dtype);n0+=len(C)
    return n0
PIT=60
def hats(b): # every brim was a flat plate and every ribbon a thread standing off it. A top hat and a bowler are rolled up at the sides and dip fore and aft; a wide brim has been rained on; the ribbon is silk with a width, tight to the crown
    H=next((m for n,m in b.M.items() if n.startswith(('hat_Felt','hat_Straw'))),None);R=next((m for n,m in b.M.items() if n.startswith('band')),None)
    if H is None or R is None: return
    P=H['POSITION'].astype(float);y=P[:,1];lo,h=y.min(),np.ptp(y);top=P[y>lo+h*.55];cx,cz=[(top[:,i].max()+top[:,i].min())/2 for i in(0,2)];r=np.hypot(P[:,0]-cx,P[:,2]-cz);mid=(y>lo+h*.3)&(y<lo+h*.6);rc=np.percentile(r[mid],60)+.025;rm=r.max();wide=rm>.622;tall=h>.33
    q=np.random.default_rng(len(P)).uniform(0,6.28,3)
    def bend(p):
        p=p.copy();x,z=p[:,0]-cx,p[:,2]-cz;r=np.hypot(x,z)+1e-9;t=np.clip((r-rc)/(rm-rc),0,1);t=t*t*(3-2*t)*.5+t*t*.5;f=np.arctan2(x,-z);s=np.abs(np.sin(f))
        if wide: fr=np.clip(np.cos(f),0,1)**2;p[:,1]+=t*(.022*fr-(1-fr)*(.045+.050*np.clip(-np.cos(f),0,1))+.6*(1-.6*fr)*(.030*np.sin(2*f+q[0])+.034*np.sin(3*f+q[1])+.016*np.sin(5*f+q[2]))) # soft felt: it hangs at the sides and behind, and leaves the face free
        else:
            k=(.165 if tall else .12)*s**3;p[:,1]+=t*(k-.004*(1-s**2));p[:,0]-=np.sign(x)*t*k*.42
        return p
    def turn(m,f):
        P=m['POSITION'].astype(float);e=1e-3;J=np.stack([(f(P+e*d)-f(P-e*d))/(2*e) for d in np.eye(3)],2);g=u8(m['NORMAL']);N=m['NORMAL'][:,:3].astype(float)/g
        N=np.einsum('nji,nj->ni',np.linalg.inv(J),N);N/=np.maximum(np.linalg.norm(N,axis=1,keepdims=True),1e-9);m['POSITION'][:]=f(P).astype(m['POSITION'].dtype);m['NORMAL'][:,:3]=(N*g).astype(m['NORMAL'].dtype)
    turn(H,bend)
    B=R['POSITION'].astype(float);b0,bh=B[:,1].min(),np.ptp(B[:,1]);w=.115 if tall else .085;ys=np.sort(y[mid]);Pn=bend(P);
    def ribbon(p):
        p=p.copy();x,z=p[:,0]-cx,p[:,2]-cz;r=np.hypot(x,z)+1e-9;p[:,1]=b0-.004+(p[:,1]-b0)*(w/bh);on=np.exp(-((r-.33)/.09)**2)
        return p
    turn(R,ribbon);B=R['POSITION'].astype(float);cr=P[(y>lo+h*.12)]
    a=np.arctan2(B[:,0]-cx,B[:,2]-cz);ca=np.arctan2(cr[:,0]-cx,cr[:,2]-cz);rr=np.hypot(cr[:,0]-cx,cr[:,2]-cz)
    for i in range(len(B)): # tight to the felt behind it
        d=np.abs((ca-a[i]+np.pi)%(2*np.pi)-np.pi)+np.abs(cr[:,1]-B[i,1])*6;j=np.argsort(d)[:6];j=j[rr[j]<rc+.03]
        if len(j): k=(np.median(rr[j])+.010)/max(np.hypot(B[i,0]-cx,B[i,2]-cz),1e-6);B[i,0]=cx+(B[i,0]-cx)*k;B[i,2]=cz+(B[i,2]-cz)*k
    R['POSITION'][:]=B.astype(R['POSITION'].dtype)
    c=R['COLOR_0'];g=u8(c);v=c[:,:3].astype(float)/g
    if np.median(v.max(1)-v.min(1))<.07 and np.median(v)>.25: c[:,:3]=(np.clip(v*.16,0,1)*g).astype(c.dtype) # a pale grey ribbon read as air between brim and crown
    ring=(r>.30)&(r<.40);seat=np.percentile(P[ring,1],10)-b.B['EyeR'][1] if ring.any() else 0
    if seat>.17: # it stood on the hair like a plate on a pole
        for m in (H,R): m['POSITION'][:,1]-=.045
        rim=b.B['EyeR'][1]+seat-.045
        for n,m in b.M.items(): # what is under the hat is pressed flat
            if n.startswith('hair'): q=m['POSITION'].astype(float);t=np.clip((q[:,1]-rim)/.06,0,1);q[:,0]=cx+(q[:,0]-cx)*(1-.10*t);q[:,2]=cz+(q[:,2]-cz)*(1-.10*t);q[:,1]-=.055*t;m['POSITION'][:]=q.astype(m['POSITION'].dtype)
def cuffs(b):
    for n,k in(('robe_Felt',1),('suit_Tweed',0),('waist_Tweed',0),('sleeve_Linen',2),('costume_Tweed',3)): cuff(b,n,k) # 1 turned back, 0 a hem and a clean shirt, 2 a buttoned band, 3 short sleeves: knitted wristlets
def cuff(b,piece,robe): # a robe's sleeve was two skins, cloth and lining, that came through each other (dark specks at the elbow), and ended in a stiff ring round half the hand. The lining goes, the cloth is gathered to the wrist, and a turned-back cuff is sewn on
    m=b.M.get(piece);Hs=[x for n,x in b.M.items() if n.startswith(('hands','fine'))]
    if m is None or not Hs or 'HandR' not in b.B: return
    P=m['POSITION'].astype(float);W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);J=m['JOINTS_0'].astype(int);own=[i for i,n in enumerate(b.names) if n.startswith(('LowerArm','Hand','Fingers','Thumb','Index','Middle','Ring','Pinky'))] # hips and neck are kept with the hands
    S=np.concatenate([x['POSITION'][(np.isin(x['JOINTS_0'],own)*x['WEIGHTS_0'].astype(float)).sum(1)>.6*x['WEIGHTS_0'].astype(float).sum(1)] for x in Hs]).astype(float);R=P.copy();N=m['NORMAL'][:,:3].astype(float)
    T=m['I'].reshape(-1,3).astype(int);drop=np.zeros(len(T),bool);more={a:[m[a]] for a in m if isinstance(m[a],np.ndarray) and a!='I'};tri=[];n0=len(P)
    rd=lambda D,wr:np.array([wr[x<.30].max() if (x<.30).any() else np.median(wr[np.argsort(x)[:4]]) for x in D]);col=m['COLOR_0'];cg=u8(col)
    for k in 'RL':
        h,e=b.B['Hand'+k],b.B['LowerArm'+k];long=np.linalg.norm(h-e);ax=(h-e)/long;on=sum((J==b.names.index(n+k))*W for n in('LowerArm','Hand')).sum(1);t=(P-h)@ax
        fm=b.M.get('fine'+k.lower()+'_Skin')
        if fm is None: continue
        fp=fm['POSITION'].astype(float);ft=fm['I'].reshape(-1,3).astype(int);w=[] # the wrist as it really is: cut through it
        for y in(-.045,-.015):
            s=(fp-h)@ax-y
            for x0,x1 in((0,1),(1,2),(2,0)): A0,A1=ft[:,x0],ft[:,x1];c_=(s[A0]<0)!=(s[A1]<0);u_=(s[A0]/(s[A0]-s[A1]+1e-12))[c_][:,None];w.append(fp[A0][c_]*(1-u_)+fp[A1][c_]*u_)
        w=np.concatenate(w);mid=(w.max(0)+w.min(0))/2
        f=np.cross(ax,[1.,0,0]);f/=np.linalg.norm(f);g_=np.cross(ax,f);D=P-mid;a,c=D@f,D@g_;r=np.hypot(a,c)+1e-9;an=np.arctan2(c,a);wd=w-mid;wa=np.arctan2(wd@g_,wd@f);wr=np.hypot(wd@f,wd@g_)
        near=(on>.45)&(np.linalg.norm(P-h,axis=1)<long+.2);out=(N*(f*np.cos(an)[:,None]+g_*np.sin(an)[:,None])).sum(1)
        inner=near&(out<-.15)&(robe!=3);end=near&(t>{0:-.02,1:-.045,2:-.10,3:9}[robe]);drop|=(inner[T].sum(1)>=2)&near[T].all(1);drop|=end[T].any(1)&near[T].all(1)
        q=np.where(near)[0];rw=rd(np.abs((an[q][:,None]-wa[None]+np.pi)%(2*np.pi)-np.pi),wr);g=ss(-.60,-.13,t[q]);r2=rw+(.036 if robe==0 else .042)+np.maximum(r[q]-rw,0)*(.10 if robe==0 else .16)+.013*np.sin(an[q]*8+2)*np.exp(-((t[q]+.20)/.13)**2)
        g=g*(robe!=3) if robe!=2 else ss(-.36,-.20,t[q]);rn=r[q]+(np.minimum(r2,np.maximum(r[q],rw+.03))-r[q])*g;R[q]=P[q]+(f*np.cos(an[q])[:,None]+g_*np.sin(an[q])[:,None])*(rn-r[q])[:,None]
        M=30;A=np.linspace(0,2*np.pi,M,endpoint=False);A=(A+np.pi)%(2*np.pi)-np.pi;rw=rd(np.abs((A[:,None]-wa[None]+np.pi)%(2*np.pi)-np.pi),wr);rw=np.mean([np.roll(rw,z) for z in(-2,-1,0,1,2)],0)
        prof=[(-.185,.034),(-.190,.066),(-.165,.084),(-.10,.088),(-.02,.086),(.030,.082),(.048,.064),(.044,.036),(.01,.012),(-.06,.004)] if robe==1 else [(-.235,.016),(-.240,.036),(-.228,.045),(-.17,.046),(-.10,.045),(-.045,.044),(-.034,.036),(-.036,.022),(-.06,.012),(-.12,.006)] if robe==2 else [(-.235,.004),(-.240,.026),(-.215,.036),(-.15,.033),(-.08,.031),(-.02,.031),(.010,.031),(.026,.022),(.020,.008),(-.03,-.004)] if robe==3 else [(-.075,.026),(-.080,.044),(-.066,.060),(-.040,.063),(-.015,.063),(.000,.059),(.007,.048),(.003,.033),(-.02,.024),(-.06,.020)];V=[]
        def ring(prof,wave): return np.array([mid+ax*(y+wave*np.sin(A*2+1)*(y>-.1)-((mid-h)@ax))[:,None]+(f*np.cos(A)[:,None]+g_*np.sin(A)[:,None])*(rw+o+wave*.5*np.sin(A*5+y*30))[:,None] for y,o in prof])
        for y,o in prof: V.append(mid+ax*(y+(.010 if robe else .003)*np.sin(A*2+1)*(y>-.1)-((mid-h)@ax))[:,None]+(f*np.cos(A)[:,None]+g_*np.sin(A)[:,None])*(rw+o+(.005 if robe else .002)*np.sin(A*5+y*30))[:,None])
        V=np.array(V);K=len(prof);id_=lambda y,x:n0+y*M+x%M;ts=[]
        for y in range(K-1):
            for x in range(M): ts+=[(id_(y,x),id_(y+1,x),id_(y+1,x+1)),(id_(y,x),id_(y+1,x+1),id_(y,x+1))]
        ts=np.array(ts);F=V.reshape(-1,3);fn=np.cross(F[ts[:,1]-n0]-F[ts[:,0]-n0],F[ts[:,2]-n0]-F[ts[:,0]-n0]);vn=np.zeros_like(F);[np.add.at(vn,ts[:,i]-n0,fn) for i in range(3)]
        rad=np.tile(f*np.cos(A)[:,None]+g_*np.sin(A)[:,None],(K,1))
        if (vn[M*3:M*4]*rad[M*3:M*4]).sum()<0: ts=ts[:,::-1];vn=-vn
        vn/=np.maximum(np.linalg.norm(vn,axis=1,keepdims=True),1e-12);o_=near&(out>.3)&(t<-.1);src=np.where(o_)[0]
        if not len(src): continue
        base=np.median(col[src][:,:3].astype(float),0)
        for a_,L_ in more.items():
            z=np.repeat(m[a_][src[:1]],len(F),0)
            if a_=='POSITION': z[:]=F
            elif a_=='NORMAL': z[:,:3]=(vn*u8(m[a_])).astype(z.dtype)
            elif a_=='COLOR_0': z[:,:3]=np.clip(base*(.86+.10*np.sin(np.tile(A,K)*7+np.repeat(np.arange(K),M)))[:,None]*np.repeat([.8,.95,1.1,1.05,1.05,1.12,1.0,.6,.4,.35],M)[:,None],0,cg).astype(z.dtype)
            elif a_=='JOINTS_0': z[:]=0;z[:,0]=b.names.index('LowerArm'+k);z[:,1]=b.names.index('Hand'+k)
            elif a_=='WEIGHTS_0': v=np.repeat(ss(-.16,.10,np.array([y for y,_ in prof]))*.55,M);h_=u8(m[a_]);z[:]=0;z[:,1]=(v*h_).astype(z.dtype) if h_==1 else np.round(v*h_).astype(z.dtype);z[:,0]=h_-z[:,1]
            L_.append(z)
        tri.append(ts);n0+=len(F)
        sh=b.M.get('shirt_Linen')
        if robe==0 and sh is not None: # a finger's breadth of clean shirt
            V=ring([(-.20,.010),(-.10,.016),(.045,.017),(.056,.013),(.050,.006),(-.02,.003)],.001);K=len(V);ts=[]
            for y in range(K-1):
                for x in range(M): ts+=[(y*M+x,(y+1)*M+x,(y+1)*M+(x+1)%M),(y*M+x,(y+1)*M+(x+1)%M,y*M+(x+1)%M)]
            ts=np.array(ts);F=V.reshape(-1,3);q_=F[ts[M*2]];fn=np.cross(q_[1]-q_[0],q_[2]-q_[0]);a_=(q_.mean(0)-mid);a_-=ax*(a_@ax)
            if fn@a_<0: ts=ts[:,::-1]
            cl=np.percentile(sh['COLOR_0'][:,:3].astype(float)/u8(sh['COLOR_0']),70,axis=0);v=np.repeat(ss(-.10,.06,np.array([-.2,-.1,.045,.056,.05,-.02]))*.6,M)
            b.add('cuff'+k.lower()+'_Linen','shirt_Linen',F,ts,np.repeat(np.array([.6,.9,1.05,1.05,.6,.35]),M)[:,None]*cl,{'LowerArm'+k:1-v,'Hand'+k:v})
    ch=np.linalg.norm(R-P,axis=1)>1e-5;K_=T[~drop];fn=np.cross(R[K_[:,1]]-R[K_[:,0]],R[K_[:,2]]-R[K_[:,0]]);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();A=np.zeros((len(u),3));[np.add.at(A,k[K_[:,i]],fn) for i in range(3)];A=A[k];A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),1e-12)
    more['NORMAL'][0]=m['NORMAL'].copy();more['NORMAL'][0][ch,:3]=(A[ch]*u8(m['NORMAL'])).astype(m['NORMAL'].dtype);more['POSITION'][0]=R.astype(m['POSITION'].dtype)
    for a_,L_ in more.items(): m[a_]=np.concatenate(L_)
    m['I']=np.concatenate([K_]+tri).ravel().astype(np.uint32)
cz_=lambda b:float(b.B['Neck'][2])
def tones(b): # a dark face by one lamp at dusk was two eyes and a hat: the darkest skins are lifted a little, their own colour kept
    S=[m for n,m in b.M.items() if n.endswith('_Skin')];h=[m for n,m in b.M.items() if n.startswith('head')]
    if not h: return
    l=float(np.median(np.concatenate([m['COLOR_0'][:,:3].astype(float)/u8(m['COLOR_0']) for m in h])@[.2126,.7152,.0722]))
    fh=[m for n,m in b.M.items() if n.startswith('fine')] # the women's hands were a third darker than their faces: brown gloves (31 Dec)
    if fh:
        med=lambda M:np.median(np.concatenate([m['COLOR_0'][:,:3].astype(float)/u8(m['COLOR_0']) for m in M]),0);z=np.clip(med(h)*.95/np.maximum(med(fh),1e-3),1,1.8)
        if z.max()>1.12:
            for m in fh+[m for n,m in b.M.items() if n.startswith('hands')]:
                g=u8(m['COLOR_0']);c=np.clip(m['COLOR_0'][:,:3].astype(float)/g,0,1);m['COLOR_0'][:,:3]=np.clip(c*z/(1+c*(z-1)*.55),0,1).__mul__(g).astype(m['COLOR_0'].dtype)
    if l>=.40: return
    k=1-.24*ss(.40,.24,l)
    for m in S: g=u8(m['COLOR_0']);m['COLOR_0'][:,:3]=(np.clip(m['COLOR_0'][:,:3].astype(float)/g,0,1)**k*g).astype(m['COLOR_0'].dtype)
def shawls(b): # a shawl was a smooth cone with a ruled line down the front and wires for a fringe. Now it is wool: folds that deepen towards the hem, gathered by a pin on the breast; tassels that hang
    from folk_kin import tubes
    m=b.M.get('shawl_Knit')
    if m is None or 'Neck' not in b.B: return
    P=m['POSITION'].astype(float);nk=b.B['Neck'];top,low=P[:,1].max(),P[:,1].min();r=np.random.default_rng(int(abs(P[:50]).sum()*1e4)%2**32);a=r.uniform(0,6.28,6);cx,cz=0.,float(nk[2])
    fr=P[(np.abs(P[:,0])<.10)&(np.abs(P[:,1]-(top-.50))<.10)];pin=np.array([.03,top-.50,fr[:,2].min()-.004]) if len(fr) else np.array([.03,top-.5,-.5])
    u,w=np.unique(P.round(4),axis=0,return_inverse=True);w=w.ravel();t=w[m['I'].reshape(-1,3).astype(int)];e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1);q_,c_=np.unique(e,axis=0,return_counts=True);eg=u[np.unique(q_[c_==1])]
    sl=eg[(np.abs(eg[:,0])<.35)&(eg[:,2]<cz_(b))&(eg[:,1]<top-.12)&(eg[:,1]>low+.35*(top-low))];sx=float(np.median(sl[:,0])) if len(sl)>5 else None # where one side lies over the other
    if sx is not None: g_=P[(np.abs(P[:,0]-sx)<.08)&(np.abs(P[:,1]-pin[1])<.10)];pin[0]=sx;pin[2]=(g_[:,2].min() if len(g_) else pin[2])-.012
    def fold(p):
        x,z=p[:,0]-cx,p[:,2]-cz;h=np.arctan2(x,-z);R=np.hypot(x,z)+1e-9;s=np.clip((top-p[:,1])/(top-low),0,1);k=ss(.10,.95,s)
        f=.42*np.sin(9*h+a[0]+.8*np.sin(2*h))+.33*np.sin(14*h+a[1]+s*1.5)+.25*np.sin(5*h+a[2]);f=np.sign(f)*np.abs(f)**.8
        d=p-pin;l=np.linalg.norm(d[:,:2],axis=1);q=np.exp(-(l/.52)**2)*ss(.02,.14,l)*(z<0);an=np.arctan2(d[:,0],-d[:,1]);g=np.cos(an*9+a[3])*q # drawn towards the pin
        o=.098*k*(f*.5+.40)+.022*g-.012*np.exp(-(l/.10)**2)*(z<0);p=p.copy()
        if sx is not None: e_=np.exp(-((p[:,0]-sx)/.20)**2)*(z<0)*ss(.10,.40,s);p[:,0]+=e_*(.050*np.sin(p[:,1]*7.5+a[5])+.10*(s-.35)) # its edge falls as cloth falls, not along a ruler
        p[:,0]+=x/R*o;p[:,2]+=z/R*o;p[:,1]+=.035*k*np.sin(5*h+a[4])*ss(.55,1,s);return p
    m['POSITION'][:]=fold(P).astype(m['POSITION'].dtype);T=m['I'].reshape(-1,3).astype(int);Q=m['POSITION'].astype(float);u,w=np.unique(P.round(4),axis=0,return_inverse=True);w=w.ravel()
    fn=np.cross(Q[T[:,1]]-Q[T[:,0]],Q[T[:,2]]-Q[T[:,0]]);A=np.zeros((len(u),3));[np.add.at(A,w[T[:,i]],fn) for i in range(3)];A=A[w];A/=np.maximum(np.linalg.norm(A,axis=1,keepdims=True),1e-12);m['NORMAL'][:,:3]=(A*u8(m['NORMAL'])).astype(m['NORMAL'].dtype)
    if 'fringe_Knit' not in b.M: return
    t=w[T];e=np.sort(np.concatenate([t[:,[0,1]],t[:,[1,2]],t[:,[2,0]]]),1);q,c=np.unique(e,axis=0,return_counts=True);rim=np.unique(q[c==1]);first=np.zeros(len(u),int);first[w]=np.arange(len(w));rim=first[rim];rim=rim[P[rim,1]<top-.35*(top-low)];h=np.arctan2(P[rim,0]-cx,-(P[rim,2]-cz));rim=rim[[P[i,1]<P[rim[np.abs((h-x+np.pi)%(2*np.pi)-np.pi)<.10],1].min()+.05 for i,x in zip(rim,h)]] # the hem, not the slit
    h=np.arctan2(Q[rim,0]-cx,-(Q[rim,2]-cz));o=np.argsort(h);rim,h=rim[o],h[o];C=b.M['fringe_Knit']['COLOR_0'];tone=np.median(C[:,:3].astype(float)/u8(C),0);W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9)
    ring=Q[rim];n=int(np.linalg.norm(np.roll(ring,-1,0)-ring,axis=1).sum()/.062);n=min(max(n,60),130);L=[];own=[]
    for i in range(n): # one knot, three threads
        j=rim[np.argmin(np.abs((h-(-np.pi+2*np.pi*(i+.5+r.uniform(-.2,.2))/n)+np.pi)%(2*np.pi)-np.pi))];p=Q[j]+np.array([0,.012,0]);out=np.array([p[0]-cx,0,p[2]-cz]);out/=np.linalg.norm(out)+1e-9;side=np.array([out[2],0,-out[0]]);l=r.uniform(.15,.20)
        L.append((np.array([p,p-np.array([0,.022,0]),p-np.array([0,.040,0])]),np.array([.009,.016,.010]),1.));own.append(j)
        for z in(-1,0,1):
            y=np.array([.030,.075,.13,1.])*np.array([1,1,1,l]);w_=r.uniform(-.012,.012,4)
            L.append((np.array([p-np.array([0,v,0])+side*(z*.010*min(1,v/.08)+w_[q_]*(v>.05))+out*(.006*np.sin(v*30+i)) for q_,v in enumerate(y)]),np.array([.007,.0085,.008,.004]),1.));own.append(j)
    V,I,U,Z=tubes(L,3);own=np.array(own)[Z];F={}
    for k in range(4):
        for i in np.unique(m['JOINTS_0'][own,k]): g=(m['JOINTS_0'][own,k]==i)*W[own,k];F[b.names[int(i)]]=F.get(b.names[int(i)],0)+g
    del b.M['fringe_Knit'];b.add('fringe_Knit','shawl_Knit',V,I,tone*(r.uniform(.8,1.15,len(L))[Z]*(1.05-.2*U))[:,None],F)
    M=18;an=np.linspace(0,2*np.pi,M,endpoint=False);V=[];I=[];rings=[(.052,.000),(.058,.012),(.050,.022),(.040,.018),(.030,.026),(.012,.032)]
    for ra,y in rings: V+=[pin+np.array([ra*np.cos(x),ra*np.sin(x),-y]) for x in an]
    V.append(pin+np.array([0,0,-.033]))
    for y in range(len(rings)-1):
        for x in range(M): p0,p1,p2,p3=y*M+x,y*M+(x+1)%M,(y+1)*M+(x+1)%M,(y+1)*M+x;I+=[(p0,p2,p1),(p0,p3,p2)]
    I+=[(len(V)-1,(len(rings)-1)*M+(x+1)%M,(len(rings)-1)*M+x) for x in range(M)]
    b.add('clasp_Metal','shawl_Knit',np.array(V),np.array(I),np.tile([.68,.52,.28],(len(V),1)),{'Chest':np.ones(len(V))})
def capes(b): # the little cape of a robe hung on the chest alone, so an arm that came forward went through it. What lies on an arm goes with the arm, and lies a finger above it
    m=b.M.get('robe_Felt')
    if m is None or 'UpperArmR' not in b.B: return 0
    g=u8(m['COLOR_0']);c=m['COLOR_0'][:,:3].astype(float)/g;l=c@[.2126,.7152,.0722];md=np.median(l)*.55;k=np.clip(1-l/max(md,1e-6),0,1)[:,None];c=c+k*(np.median(c,0)*.55-c);m['COLOR_0'][:,:3]=(c if g==1 else np.round(np.clip(c,0,1)*g)).astype(m['COLOR_0'].dtype) # a crease is dark cloth, not soot
    P=m['POSITION'].astype(float);T=m['I'].reshape(-1,3).astype(int);u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();t=k[T];c=np.arange(len(u))
    while True:
        l=np.minimum.reduce([c[t[:,0]],c[t[:,1]],c[t[:,2]]]);n=c.copy();[np.minimum.at(n,t[:,i],l) for i in range(3)];n=n[n]
        if (n==c).all(): break
        c=n
    c=c[k];sh,el=b.B['UpperArmR'],b.B['LowerArmR'];cape=np.zeros(len(P),bool);arm=cape.copy()
    for i in np.unique(c):
        q=c==i;lo,hi=P[q].min(0),P[q].max(0)
        if lo[0]<-.6 and hi[0]>.6 and lo[1]>el[1]-.05: cape|=q
        elif q.sum()>300 and (lo[0]>.2 or hi[0]<-.2) and hi[1]>sh[1]: arm|=q
    if any(n.startswith('shawl') for n in b.M): m['I']=T[~cape[T].any(1)].ravel().astype(np.uint32);return 0 # under a shawl nobody sees it, and it came through
    if not cape.any() or not arm.any(): return 0
    J,W=m['JOINTS_0'].astype(int),m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);F=np.zeros((len(P),len(b.names)));[np.add.at(F,(np.arange(len(P)),J[:,z]),W[:,z]) for z in range(4)]
    A,C=np.where(arm)[0],np.where(cape)[0];up=np.zeros((len(C),F.shape[1]));N=m['NORMAL'].astype(float)/u8(m['NORMAL'])
    for z,i in enumerate(C):
        d=((P[A]-P[i])**2).sum(1);w=np.exp(-(d-d.min())/(2*.07**2));w/=w.sum();up[z]=w@F[A] # what the sleeve below it does, over a hand's breadth: no steps
    x=np.abs(P[C,0]);g=ss(.12,.62,x)[:,None];F[C]=F[C]*(1-g)+up*g
    P[C]+=np.stack([np.sign(P[C,0])*.022,-.012+0*x,np.sign(P[C,2])*.055*ss(sh[1]+.12,sh[1]-.12,P[C,1])],1)*g
    o=np.argsort(-F[C],1)[:,:4];v=np.take_along_axis(F[C],o,1);v/=np.maximum(v.sum(1,keepdims=True),1e-9);h=u8(m['WEIGHTS_0'])
    if h>1: v=np.round(v*h);v[:,0]+=h-v.sum(1)
    m['WEIGHTS_0'][C]=v.astype(m['WEIGHTS_0'].dtype);m['JOINTS_0'][C]=o.astype(m['JOINTS_0'].dtype);m['POSITION'][:]=P.astype(m['POSITION'].dtype)
    from folk_cloth import cover # the robe under it was painted dark and came through as soon as he moved: what the cape hides is cut away, of the robe, the sleeves and the shoulders
    rr=np.full(len(P),-1);rr[C]=np.arange(len(C));tc=cape[T].all(1);top=dict(POSITION=P[C],NORMAL=m['NORMAL'][C],I=rr[T[tc]].ravel());low=dict(POSITION=P,NORMAL=m['NORMAL'],I=T[~tc].ravel());from folk_cloth import near;nc=np.where(~cape&(P[:,1]>P[C,1].min()-.12))[0];cl=nc[near(P[nc],P[C])[1][:,0]<.20];gc=u8(m['COLOR_0']);vc=m['COLOR_0'][:,:3].astype(float)/gc;lv=vc[cl]@[.2126,.7152,.0722];mm=np.median(vc@[.2126,.7152,.0722]);vc[cl]*=np.clip(np.maximum(lv,mm*.95)/np.maximum(lv,.02),1,5)[:,None];m['COLOR_0'][:,:3]=(vc if gc==1 else np.round(np.clip(vc,0,1)*gc)).astype(m['COLOR_0'].dtype);cover(b,low,top,.24,.07,lambda p:~cape,.10);m['I']=np.concatenate([T[tc].ravel(),low['I']]).astype(np.uint32)
    for n,q in b.M.items():
        if n.endswith('_Skin') and not n.startswith('fine'): cover(b,q,top,.14,.035,lambda p:p[:,1]<b.B['Neck'][1]-.07)
    return len(C)
def locks(b): # hair ended in one clean line, like a lid. Small locks grow out of its own edge and fall unevenly over brow, temples and neck; where no hat sits, a few stand up from the crown
    from folk_kin import tubes
    H=[m for n,m in b.M.items() if n.startswith('hair')]
    if not H or 'Head' not in b.B: return
    P=np.concatenate([m['POSITION'] for m in H]).astype(float);N=np.concatenate([m['NORMAL'].astype(float)/u8(m['NORMAL']) for m in H]);C=np.concatenate([m['COLOR_0'][:,:3].astype(float)/u8(m['COLOR_0']) for m in H]);F=[(m['JOINTS_0'].astype(int),m['WEIGHTS_0'].astype(float)) for m in H]
    hi=b.names.index('Head');on=np.concatenate([((j==hi)*w).sum(1)/np.maximum(w.sum(1),1e-9) for j,w in F]);h=b.B['Head'];eye=b.B['EyeR'][1];r=np.random.default_rng(len(P));c=P[:,[0,2]].mean(0);phi=np.arctan2(P[:,0]-c[0],-(P[:,2]-c[1]));hats=[m['POSITION'][:,1].min() for n,m in b.M.items() if n.startswith(('hat','band','hood'))];rim=min(hats,default=99)
    low=P[P[:,1]<h[1]-.12]
    if len(low)>60 and np.ptp(np.percentile(low[:,0],[5,95]))<.42: return # tied back: it lies smooth
    L=[];col=[];rad=np.hypot(P[:,0]-c[0],P[:,2]-c[1])
    S=np.concatenate([m['POSITION'] for n,m in b.M.items() if n.startswith('head')]).astype(float)
    for n in range(84):
        f=-np.pi+2*np.pi*(n+r.uniform(-.4,.4))/84;q=np.abs(np.angle(np.exp(1j*(phi-f))))<.07
        q&=on>.9
        if q.sum()<6: continue
        i=np.where(q)[0];e=i[P[i,1].argmin()];rimp=P[e]
        if rimp[1]>rim-.02 or rimp[1]<eye-.22 and abs(f)<2.4: continue # long hair at the sides has ends of its own
        up=i[(P[i,1]>rimp[1]+.05)&(P[i,1]<rimp[1]+.17)&(N[i]@np.array([np.sin(f),.2,-np.cos(f)])>.2)]
        if len(up)<2: continue
        a=P[up[rad[up].argmax()]];d=rimp-a;d/=max(np.linalg.norm(d),1e-6);d=d*.7+np.array([0,-.3,0]);out=np.array([np.sin(f),0,-np.cos(f)]);side=np.array([np.cos(f),0,np.sin(f)])
        ln=np.linalg.norm(rimp-a)+r.uniform(.015,.085)*(1 if abs(f)<1.1 or abs(f)>2.2 else .55);t=np.linspace(0,1,6)[:,None];w=r.uniform(-.055,.055)
        p=a+d*ln*t+side*w*t**1.6+out*(.012+.018*np.sin(t*np.pi*.8))
        for z in range(6): # never into the skin
            k=((S-p[z])**2).sum(1).argmin();v=(p[z]-S[k])@out
            if v<.010: p[z]+=out*(.010-v)
        L.append((p,r.uniform(.017,.026)*np.array([.55,1,1,.8,.5,.06]),.5));col.append(C[up].mean(0)*r.uniform(.82,1.22))
    if rim>90 and (rad[P[:,1]>eye+.25]<.09).any(): # not on a bald head
        T=np.where((P[:,1]>eye+.18)&(on>.9)&(N[:,1]>.1))[0]
        for i in r.choice(T,min(46,len(T)),replace=False) if len(T) else []:
            fl=np.array([P[i,0]-c[0],-.12,P[i,2]-c[1]-.02]);fl-=N[i]*(fl@N[i]);fl/=max(np.linalg.norm(fl),1e-6);t=np.linspace(0,1,6)[:,None];ln=r.uniform(.10,.20);p=P[i]-N[i]*.004+fl*ln*t+N[i]*(.020*np.sin(t*np.pi*.8))+np.array([0,-.9,0])*(ln*t)**2*1.6+np.cross(N[i],fl)*r.normal(0,.03)*t**1.5
            for z in range(1,6): # along the head, a finger's thickness off it at most
                k=((P-p[z])**2).sum(1).argmin();v=(p[z]-P[k])@N[k];p[z]+=N[k]*(np.clip(v,.004,.026)-v)
            L.append((p,r.uniform(.014,.022)*np.array([.4,1,1,.8,.45,.05]),.5));col.append(C[i]*r.uniform(.85,1.25))
    if not L: return
    V,I,U,Q=tubes(L,4);like=next(n for n in b.M if n.startswith('hair'));b.add('locks_Hair',like,V,I,np.array(col)[Q]*(.80+.28*U)[:,None],{'Head':np.ones(len(V))})
def lean(data):
    from folk_hand import give
    from folk_cheek import cheeks
    from folk_brow import brows
    from folk_hairlay import strands,grain,settle,weave,worn,hollows,facing,weld,over_scarf
    from folk_cloth import cloth,crown,wrists,under_hat,beneath,tied,pate,buttons,soles
    b=Body(data);eyes(b);cheeks(b);brows(b);hats(b);crown(b);cloth(b);give(b);cuffs(b);wrists(b);pits(b);capes(b);shawls(b);beneath(b);tied(b);buttons(b);soles(b);locks(b);under_hat(b);pate(b);settle(b);over_scarf(b);worn(b);tones(b);facing(b);hollows(b);n0,n1=thin(b);facing(b);strands(b);grain(b);weave(b);weld(b);return b.bytes(),n0,n1
def thin(b,share=None): # share = the same for every piece (a hand by itself)
    one=lambda P:np.round(P,4);every={};n0=n1=0
    for n,m in b.M.items():
        for k in {tuple(q) for q in one(m['POSITION'])}: every[k]=every.get(k,0)+1
    k_of=lambda n:next((k for s,k in KEEP if n.startswith(s)),CLOTH);less=min(1,MOST/sum(len(m['I'])//3*k_of(n) for n,m in b.M.items()))   # nobody over MOST, however big he is
    if share: k_of,less=lambda n:share,1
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
    return n0,n1
if __name__=='__main__':   # any other body: python3 tools/folk_lean.py MOST in.glb out.glb (creatures: their own chat decides)
    MOST=int(sys.argv[1]);o,a,z=lean(open(sys.argv[2],'rb').read());open(sys.argv[3],'wb').write(o);print(a,'->',z)
