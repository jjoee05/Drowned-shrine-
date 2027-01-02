"""Suits that were cut and pressed. They came out of the computer in soft lumps all over, like clay (sent back 2 Jan). Every lump goes; what a tailor and a day's wear put into cloth comes instead: seams, flaps on the pockets, a pull at the button, folds inside the elbow and behind the knee, a crease down the leg and the break over the shoe. Called by tools/folk_cloth.cloth. Owner: characters."""
import numpy as np
from scipy.sparse import coo_matrix,identity,diags
from scipy.sparse.linalg import splu
NAMES=('suit_','trousers_','breeches_','wool_','tunic_')
def pressed(b):
    from folk_lean import u8,ss
    from folk_cloth import full
    for n in [n for n in b.M if n.startswith(NAMES)]:
        m=b.M[n];P=m['POSITION'].astype(float);T0=m['I'].reshape(-1,3).astype(int)
        if len(P)<400: continue
        u,k=np.unique(P.round(4),axis=0,return_inverse=True);k=k.ravel();T=k[T0];T=T[(T[:,0]!=T[:,1])&(T[:,1]!=T[:,2])&(T[:,2]!=T[:,0])];N=len(u);E=np.sort(np.concatenate([T[:,[0,1]],T[:,[1,2]],T[:,[2,0]]]),1);q,c=np.unique(E,axis=0,return_counts=True);rim=np.zeros(N,bool);rim[q[c==1].ravel()]=True
        A=coo_matrix((np.ones(2*len(q)),(np.r_[q[:,0],q[:,1]],np.r_[q[:,1],q[:,0]])),(N,N)).tocsr();d=np.maximum(np.asarray(A.sum(1)).ravel(),1);used=np.zeros(N,bool);used[T.ravel()]=True
        F=full(m,len(b.names));FO=np.zeros((N,F.shape[1]));FO[k]=F;w=lambda *s:FO[:,[i for i,x in enumerate(b.names) if x.startswith(s)]].sum(1)
        x,y,z=u.T;hip,nk=b.B['Hips'][1],b.B['Neck'][1];ax=np.abs(x);arm=w('UpperArm','LowerArm','Hand');suit=n.startswith('suit');tun=n.startswith('tunic');zc=np.median(z[(y>hip)&(arm<.3)]) if ((y>hip)&(arm<.3)).any() else 0
        keep=np.zeros(N)
        if suit: keep=ss(.40,.30,ax)*ss(hip+.55,hip+.80,y)*ss(zc-.02,zc-.16,z)*(arm<.4) # the lapels are well cut already
        keep=np.maximum(keep,ss(nk-.16,nk-.08,y)*(ax<.34)*(arm<.4));hold=np.where(rim|~used,1e4,keep*60+.0)
        R=q[c==1];B=coo_matrix((np.ones(2*len(R)),(np.r_[R[:,0],R[:,1]],np.r_[R[:,1],R[:,0]])),(N,N)).tocsr();rd=np.asarray(B.sum(1)).ravel();G=u.copy();on=(rd==2)&(y<nk-.35)
        for _ in range(60): # the edge itself runs straight: there and back again along the rim
            for l_ in(.55,-.565): G=G+np.where(on,l_,0)[:,None]*((B@G)/np.maximum(rd,1)[:,None]-G)
        L=identity(N)-diags(1/d)@A;S=(L.T@L);lam=90.;M=(diags(1+hold)+lam*S).tocsc();lu=splu(M);X=np.stack([lu.solve((1+hold)*G[:,i]) for i in range(3)],1)
        mv=X-u;ln=np.linalg.norm(mv,axis=1,keepdims=True);X=u+mv*np.minimum(1,.16/np.maximum(ln,1e-9))
        def light(X):
            f=np.cross(X[T[:,1]]-X[T[:,0]],X[T[:,2]]-X[T[:,0]]);V=np.zeros((N,3));[np.add.at(V,T[:,j],f) for j in range(3)];return V/np.maximum(np.linalg.norm(V,axis=1,keepdims=True),1e-12)
        V=light(X);O=np.zeros((N,3));np.add.at(O,k,m['NORMAL'][:,:3].astype(float));sg=1 if (V*O).sum()>0 else -1;V=V*sg;x,y,z=X.T;ax=np.abs(x);D=np.zeros(N);dark=np.zeros(N)
        bump=lambda t,s:np.exp(-(t/s)**2)
        for s in('R','L'):
            e=np.sign(b.B['UpperArm'+s][0]);a=w('UpperArm'+s,'LowerArm'+s);U,Lo=b.B['UpperArm'+s],b.B['LowerArm'+s]
            if suit or tun: # the sleeve
                H=b.B['Hand'+s];g=ss(.45,.85,a);t=np.clip((U[1]-y)/(U[1]-H[1]),0,1);cx=U[0]+(H[0]-U[0])*t;cz=U[2]+(H[2]-U[2])*t;th=np.arctan2(x-cx,-(z-cz)) # 0 = in front
                el=y-Lo[1];inn=.5+.5*np.cos(th-.5*e)
                for o,am,sl in((.085,.020,.10),(.0,.026,-.06),(-.085,.018,.13),(.19,.010,.20)): h=el-o-sl*np.sin(th)*.5;D+=g*inn*am*(bump(h-.030,.028)-bump(h,.020));dark+=g*inn*.34*bump(h,.020)*(am/.026)
                for o in(-.9,.0,.9): D+=g*.013*bump(th-o-.5*(U[1]-y),.16)*ss(.02,.12,U[1]-y)*ss(.55,.15,U[1]-y) # it hangs from the shoulder
                sm=bump(np.abs(np.angle(np.exp(1j*(th-np.pi*.86*e))))*.28,.012);D-=g*.006*sm;dark+=g*.22*sm # the seam behind
            lo=[j for j in('UpperLeg'+s,'LowerLeg'+s,'Foot'+s) if j in b.B]
        ft=b.B['FootR'];kn=(hip+ft[1])*.5+.06;cro=hip-.42
        if tun: # a loose tunic, belted: gathered above and below the belt, hanging in folds to the hem
            from folk_robe import pleats
            th=np.arctan2(x,z-zc);bd=ss(.5,.15,arm);by=hip+.10
            for d_,s_,r_,a_ in((y-by,21,.62,.030),(by-y,22,.95,.046),(nk-.16-y,23,.60,.020)): h_,v_=pleats(th,d_,26,s_,r_);f=bd*ss(-.01,.04,d_);D+=f*a_*h_;dark+=f*.26*v_
        elif y.min()<hip-.9: # the legs
            for e in(1,-1):
                g=ss(cro+.05,cro-.16,y)*(x*e>0);t=np.clip((hip-y)/(hip-ft[1]),0,1);cx=e*(.27+(abs(ft[0])-.27)*t)
                row=np.round(y*12).astype(int);cz=np.zeros(N)
                for r in np.unique(row[g>.1]): h=(row==r)&(g>.1);cx=np.where(h,(x[h].max()+x[h].min())/2,cx);cz[h]=(z[h].max()+z[h].min())/2
                th=np.arctan2(x-cx,-(z-cz));top=ss(cro-.10,cro-.45,y)
                D+=g*top*(.020*bump(th*.24,.022)+.016*bump(np.abs(np.angle(np.exp(1j*(th-np.pi))))*.24,.024));dark-=g*top*.07*bump(th*.24,.016);dark+=g*top*.10*bump(np.abs(th)*.24-.055,.03) # pressed: a crease before and behind
                for o,am,sl in((.34,.022,.10),(.24,.026,-.08),(.14,.020,.12)): h=y-ft[1]-o-sl*np.sin(th);D+=g*am*(bump(h-.028,.030)-bump(h,.022))*(.55+.45*np.cos(th));dark+=g*.30*bump(h,.022)*(.55+.45*np.cos(th)) # the break over the shoe
                bk=.5-.5*np.cos(th)
                for o,am in((.07,.018),(-.03,.020)): h=y-kn-o-.05*np.sin(th);D+=g*bk*am*(bump(h-.028,.03)-bump(h,.022));dark+=g*bk*.28*bump(h,.022)
                sd=bump(np.abs(np.angle(np.exp(1j*(th-np.pi/2*e))))*.24,.010);dark+=g*.16*sd
                fan=ss(cro-.45,cro-.05,y)*ss(cro+.30,cro+.05,y)*ss(.36,.05,ax)*(x*e>0)*ss(zc,zc-.1,z);r=np.arctan2(y-cro+.02,ax+.02)
                for o in(-.55,-.05,.45): D+=fan*.016*(bump(r-o-.10,.09)-bump(r-o,.06));dark+=fan*.20*bump(r-o,.06) # from the fork
        if suit: # the coat
            bd=ss(.5,.2,arm);fr=ss(zc-.05,zc-.2,z);by=hip+.52
            for e in(1,-1): # two pulls each side of the button, soon gone
                q_=x*e-.05;
                for sl,o in((.42,.05),(-.34,-.05)): h=y-by-o-sl*q_;f=bd*fr*ss(.02,.10,q_)*ss(.46,.16,q_);D+=f*.018*(bump(h-.03,.032)-bump(h,.024));dark+=f*.20*bump(h,.024)
                px,py=.335*e,hip+.17;inx=ss(.155,.140,np.abs(x-px));iny=ss(.062,.050,np.abs(y-py-.03*(ax-.33)));f=bd*fr*inx*iny;D+=.030*f;dark+=bd*fr*.42*inx*bump(y-py+.068-.03*(ax-.33),.012)+bd*fr*.22*iny*bump(np.abs(x-px)-.152,.010) # flaps
            px,py=-.33,b.B['Chest'][1]+.50;f=bd*fr*ss(.095,.082,np.abs(x-px))*ss(.022,.015,np.abs(y-py-.10*(x-px)));D+=.012*f;dark+=bd*fr*ss(.095,.082,np.abs(x-px))*.38*bump(y-py+.028-.10*(x-px),.010) # where a handkerchief goes
            dark+=bd*ss(zc+.05,zc+.2,z)*.22*bump(x,.012)*ss(nk-.05,nk-.25,y);D-=bd*ss(zc+.05,zc+.2,z)*.008*bump(x,.018) # the seam down the back
            s0=b.B['UpperArmR'];ah=np.abs(arm-.5);dark+=.16*ss(.16,.02,ah)*ss(s0[1]-.45,s0[1]-.2,y) # where the sleeve is set in
        fr_=np.where(rim,0,1.);D*=fr_*(1-keep);X=X+V*D[:,None]
        for _ in range(1): X=X+.25*fr_[:,None]*(1-keep)[:,None]*((A@X)/d[:,None]-X)
        sk=next((q_ for n_,q_ in b.M.items() if n_.startswith('skirt_')),None)
        if tun and sk is not None: # over a skirt it lies on the skirt, all the way round (Mags: it dipped between her legs and the skirt came through in rags)
            from folk_robe import profile,look
            from scipy.ndimage import gaussian_filter1d as gf
            SP=sk['POSITION'].astype(float);tri=SP[sk['I'].reshape(-1,3).astype(int)];SP=np.concatenate([SP,tri.mean(1)]);Y=np.arange(max(SP[:,1].min(),X[:,1].min()-.1),SP[:,1].max()-.02,.04);cx=np.zeros(len(Y));cz=np.full(len(Y),zc);R=profile(SP,Y,cx,cz,tall=.06,wide=.12,pct=97,soft=(2.2,1.5))
            own=X[(arm<.4)&(X[:,1]<hip+.3)];RT=profile(own,Y,cx,cz,tall=.06,wide=.12,pct=92,soft=(4,2));r0,r,a_=look(np.maximum(R+.045,gf(RT,3,axis=1,mode='wrap')),Y,X,cx,cz)
            go=ss(.5,.2,arm)*ss(Y[-1]+.03,Y[-1]-.10,X[:,1])*(r>.05);r1=np.where(go>0,r+(np.maximum(r,r0)-r)*go,r);X[:,0]*=r1/np.maximum(r,1e-6);X[:,2]=zc+(X[:,2]-zc)*r1/np.maximum(r,1e-6)
            from folk_cloth import near,back
            SF=full(sk,len(b.names));i,_=near(X,sk['POSITION'].astype(float),6);SW=SF[i].mean(1);FN=FO/np.maximum(FO.sum(1,keepdims=True),1e-9);FN=FN*(1-go[:,None])+SW*go[:,None];back(m,FN[k],np.arange(len(P))) # and goes where the skirt goes
            hem=X[(arm<.3)&used&rim&(X[:,1]<hip)][:,1];hem=(np.percentile(hem,92) if len(hem) else X[(arm<.3)&used][:,1].min())+.14;ST=sk['I'].reshape(-1,3).astype(int);sk['I']=ST[~(sk['POSITION'][:,1][ST]>hem).all(1)].ravel().astype(np.uint32) # what is under it nobody sees
        V=light(X)*sg;g=u8(m['NORMAL']);m['POSITION'][:]=X[k].astype(m['POSITION'].dtype);VV=V[k];hard=(VV*(m['NORMAL'][:,:3].astype(float)/g)).sum(1)<.2;VV[hard]=m['NORMAL'][:,:3][hard].astype(float)/g;m['NORMAL'][:,:3]=(VV if g==1 else np.round(VV*g)).astype(m['NORMAL'].dtype)
        C=m['COLOR_0'];h=np.clip(1-dark*(1-.6*keep),.5,1.1)[k][:,None];C[:,:3]=(C[:,:3]*h) if C.dtype==np.float32 else np.clip(np.round(C[:,:3]*h),0,np.iinfo(C.dtype).max).astype(C.dtype)
