"""The phoenix: a golden eagle's build, a pheasant's train, and she is FIRE in the shape of a bird (31 Dec, nights): every feather is barbs on a quill, hot at the quill and black at the tip, and light comes from inside her: skin, quills and inner barbs glow (pieces flame, blaze, coal); and the same bird worn out, bald in patches, grey as ash. Both in one body: groups form-dying and form-reborn. python3 beasts/phoenix.py → assets/people/phoenix.glb. 4 studs.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
import bird
# ── a feather of separate barbs. A colour over 1 is a mark: 2.. = flame, 3.. = blaze, 4.. = coal (split off as Glow at the end, see fire())
FL,BZ,CO=2.,3.,4.
def barbed(P,N,F,L,W,col,R,nb=8,lift=.08,droop=.10,rake=.26,jit=.05,quad=False,glow=(.62,.10),inner=0,under=False,ragged=.16,taper=1.,bend=0.):
    n=len(P);L=np.asarray(L)*np.ones(n);W=np.asarray(W)*np.ones(n);T=unit(F-(F*N).sum(1,keepdims=True)*N+R.normal(0,jit,(n,3)));D=unit(T+N*(np.asarray(lift)*np.ones(n))[:,None]);S=unit(np.cross(D,N));Up=np.cross(S,D);V=[];C=[];M=[];I=[];o=0
    sh=lambda t:P+D*(L*t)[:,None]-Up*(droop*L*t*t)[:,None]+S*(bend*L*t*t)[:,None]
    pf=lambda t:(.30+.70*ss(0,.28,t))*np.sqrt(np.maximum(.02,1-.97*ss(.55,1.02,t)*taper))
    def put(vs,cs,ms):
        nonlocal o
        k=len(vs);V.extend(vs);C.extend([np.broadcast_to(c,(n,3)) for c in cs]);M.extend(ms);I.extend([(o,o+1,o+2)] if k==3 else [(o,o+1,o+2),(o+1,o+3,o+2)]);o+=k
    dt=.62/nb
    for j in range(nb):
        for s in(-1,1):
            t=.05+.93*(j+.5+.22*s)/nb;tt=t+rake*(1-.45*t);w=W*.5*pf(t)*(1+R.normal(0,ragged,n));e=sh(tt)+S*(s*w)[:,None]-Up*(.10*w)[:,None];mm=unit(N*.8+S*(s*.34));c0,c1=col(t,0),col(min(1,tt),1);a,b=sh(max(0,t-dt)),sh(min(1,t+dt))
            if quad: g=D*(L*dt*.42)[:,None];put([a,b,e-g,e+g],[c0,c0,c1,c1],[mm]*4)
            else: put([a,b,e],[c0,c0,c1],[mm]*3)
    for u in((1,-1) if under else (1,)): # the quill: hot at the root, and light running out along the inner barbs
        off=N*(.05*W.mean()*u*.5+.02*u);w=S*(W*glow[1]*.5)[:,None];te=glow[0]
        put([sh(0)-w+off,sh(0)+w+off,sh(te*.72)+off],[flag(FL,1.)]*2+[flag(FL,.75)],[N*u]*3);put([sh(.12)-w*.8+off*.9,sh(.12)+w*.8+off*.9,sh(te)+off*.9],[flag(BZ,1.)]*2+[flag(BZ,.5)],[N*u]*3)
        for j in range(inner):
            for s in(-1,1): t=.03+te*(j+.5)/inner;q=W*.5*pf(t)*.62*(1-.55*(t/te))*(1+R.normal(0,.2,n));put([sh(t-.012)+off,sh(t+.020)+off,sh(t+rake*.75)+S*(s*q)[:,None]+off*.8],[flag(BZ if t<te*.6 else CO,1.)]*2+[flag(BZ if t<te*.6 else CO,.55)],[N*u]*3)
    V=np.stack(V,1);C=np.stack(C,1);M=np.stack(M,1);I=np.array(I);k=o;idx=np.arange(n)[:,None,None]*k+I[None];g=np.cross(V[:,I[:,1]]-V[:,I[:,0]],V[:,I[:,2]]-V[:,I[:,0]]);bad=(g*M[:,I[:,0]]).sum(2)<0;idx[bad]=idx[bad][:,::-1]
    return dict(v=V.reshape(-1,3),n=M.reshape(-1,3),c=C.reshape(-1,3),i=idx.reshape(-1,3),src=np.repeat(P,k,0))
dbl=lambda q:q # (feathers are drawn from both sides by BeastRig: a second copy only flickers)
def flag(k,b): return A(k+.45*b,k+.45*b,k+.45*b)
def fire(q,g): # takes the marked triangles out of a joined piece: feathers, and three heats of light
    m=q['c'][q['i'][:,0],0];out=[]
    for k,nm,mat in((0,None,None),(FL,'flame','Glow'),(BZ,'blaze','Glow'),(CO,'coal','Glow')):
        t=q['i'][(m<1.5) if k==0 else (np.abs(m-k-.25)<.45)]
        if not len(t): continue
        u,r=np.unique(t,return_inverse=True);d=dict(v=q['v'][u],n=q['n'][u],c=q['c'][u] if k==0 else np.clip(.45+.55*(q['c'][u]-k)/.45,0,1),i=r.reshape(-1,3),src=q['v'][u],W=q['W'][u]);'u' in q and d.update(u=q['u'][u]);out.append((nm,mat,d))
    return out
U=12.;J,PAR=old('phoenix');J={b:p*U for b,p in J.items()};BN=list(J);OUT='assets/people/phoenix.glb'
for q in('R','L'): J['Tip'+q+'_']=J['Hand'+q]+A(8.2*(1 if q=='R' else -1),.0,-.6)
for s,q in((1,'R'),(-1,'L')):
    e_,w_,t_=J['Fore'+q],J['Hand'+q],J['Tip'+q+'_']
    for i in range(5): J[f'Pr{i+1}{q}']=w_+(t_-w_)*(.10+.21*i);PAR[f'Pr{i+1}{q}']='Prim'+q;J[f'Se{i+1}{q}']=e_+(w_-e_)*(.94-.21*i);PAR[f'Se{i+1}{q}']='Fore'+q
    J['Te'+q]=J['Arm'+q]+(e_-J['Arm'+q])*.55;PAR['Te'+q]='Arm'+q;J['WTip'+q]=t_;PAR['WTip'+q]='Hand'+q
BN=[b for b in J if not b.endswith('_')]
one=lambda b,q:bird.only(BN,b,q);a=lambda b,s=1:A(J[b+'R'][0]*s,*J[b+'R'][1:])
B=Body()
B.egg((0,22.2,-3.0),(5.7,6.0,7.4),flow=(0,-.35,1),rot=(.32,0,0)).egg((0,19.9,4.2),(4.7,4.5,7.0),2.5,flow=(0,-.25,1),rot=(.12,0,0)).cone((0,19.6,8),(0,19.2,13),3.3,1.5,2,flow=(0,-.1,1))
B.cone((0,24.6,-4.8),(0,31.5,-8.4),4.9,3.3,2.5,flow=(0,-1,.35)).cone((0,31.5,-8.4),(0,38,-9.2),3.3,2.8,1.2,flow=(0,-1,.2)).egg((0,40.6,-10.6),(2.75,2.55,3.3),1.3,flow=(0,.05,1)).cone((0,40.6,-12),(0,40.3,-13.9),1.95,.92,.8,flow=(0,.15,1)).both(lambda s:B.cone((1.0*s,42.2,-13.2),(2.3*s,42.0,-11.2),.55,.7,.6,flow=(0,.2,1)).egg((2.35*s,41.25,-12.24),(.72,.62,.75),.25,cut=True))
B.both(lambda s:B.cone((3.2*s,18.6,1.2),(3.75*s,13.0,-.6),3.5,2.3,1.8,flow=(0,-1,.15)).cone((3.75*s,13.0,-.6),(3.72*s,8.2,3.2),2.0,.75,1.2,flow=(0,-1,.35)))
lo,hi=(-10,6,-16),(10,45,16);v,n,f=mesh(B,lo,hi,.5,8000);vf,nf,ff=mesh(B,lo,hi,.45)
sd=lambda s:(lambda p:ss(-.2,1.6,p[:,0]*s));SG={'Body':((0,21.5,-3),(0,19.6,7),4.4),'Neck1':((0,26.5,-5.6),(0,31.5,-8.2),2.9),'Neck2':((0,33,-8.7),(0,37.4,-9.2),2.4),'Head':((0,40.5,-10),(0,40.4,-13),2.2),'Tail':((0,19.3,12),(0,19.2,14),1.4)}
for s,q in((1,'R'),(-1,'L')): SG.update({'Thigh'+q:((3.3*s,17.6,1),(3.7*s,13.8,-.3),2.4,sd(s)),'Shin'+q:((3.75*s,12.4,-.4),(3.72*s,8.4,3.0),1.3,sd(s))})
W=lambda p:weights(p,BN,SG,3.,.4);parts=[]
eye_=lambda c:np.hypot(np.hypot(c[:,1]-41.25,c[:,2]+12.24),(np.abs(c[:,0])-2.3)*.5)<1.02
ln=lambda p:.74*np.where(p[:,1]>37,1.8+.9*ss(-12,-8,p[:,2]),np.where(p[:,1]>25.5,3.0,np.where((np.abs(p[:,0])>2.2)&(p[:,1]<16),2.4,4.0)))
ramp=lambda h:(lambda t:(lambda C:C[np.clip(t*(len(C)-1),0,len(C)-1.001).astype(int)]+(C[np.clip(t*(len(C)-1),0,len(C)-1.001).astype(int)+1]-C[np.clip(t*(len(C)-1),0,len(C)-1.001).astype(int)])*((np.clip(t*(len(C)-1),0,len(C)-1.001))%1)[:,None])(np.array([hexc(x) for x in h])))
FIRE=ramp(('#430d08','#74190c','#a62f10','#d85516','#f5932f','#ffd878'));ASH=ramp(('#3f3a37','#5d5651','#7a726b','#938a80','#a89d90'))
for form in('reborn','dying'):
    D=form=='dying';R=np.random.RandomState(12 if D else 9);bird.unit=unit;C=ASH if D else FIRE
    def place(p): x,y,z=p.T;return np.clip(.28+.40*ss(-1,-8,z)*ss(33,20,y)+.35*ss(17,11,y)+.25*(y>38)*ss(-9,-13,z)-.12*ss(-2,8,z)+.22*fbm(p*.12,3),0,1)
    P,N=scatter(vf,nf,ff,52000,lambda c:np.where(eye_(c)|((c[:,2]<(-14.0 if D else -14.5))&(c[:,1]>38)),0,1)*np.where(c[:,1]>37,2.6 if D else 5.0,1),R);P,N=spaced(P,N,lambda p:ln(p)*(.34 if D else .285),R)
    if D: q=(noise(P*.22,5)+.22*(P[:,1]<30)-.25*(P[:,1]>33)*(P[:,1]<39))>-.10;P,N=P[q],N[q]
    o=np.argsort(P[:,1]*.8-P[:,2]);P,N=P[o],N[o];m=len(P);F=B.flow(P)+(.28 if D else .08)*np.stack([noise(P*.4,k_) for k_ in(1,2,3)],1);L=ln(P)*(1+R.normal(0,.09,m))*(.9 if D else 1);t0=place(P)+R.normal(0,.06,m)
    if not D: ax=np.interp(P[:,1],[20,24.6,31.5,38,41],[-3.5,-4.8,-8.4,-9.2,-10.6]);t0=t0+.62*ss(.5,-3.2,P[:,2]-ax)*ss(19,25,P[:,1])*(1-.45*(P[:,1]>43)) # a throat and face of gold, as in Jamie's picture
    def fc(t0,m,D=D,C=C):
        k_=(1+R.normal(0,.08,(m,1)));return lambda t,e:C(np.clip(t0+(.26*t-.10 if not D else .05*t),0,1))*k_*(.52 if t<.05 else 1)*(.62 if e==0 else 1)*(1-.42*(t>.9)*(1 if not D else .3))
    hot=lambda t0,m,C=C: (lambda q:(lambda t,e:C(np.clip(.20+.62*t0+.42-.98*np.asarray(t)-.10*e,0,1))*q))(1+R.normal(0,.10,(m,1)))
    if not D: # thin long flames for a coat; the head has hair-fine ones
        hd=P[:,1]>36.5;P=P+N*.22;b_=~hd
        def sleek(t0,m): # one feather: deep red at the root, lit orange down the vane, gold along its edges (Jamie's picture, 1 Jan)
            k_=(1+R.normal(0,.07,(m,1)));return lambda t,e:C(np.clip(.06+.50*t0+.14*t+(.30*e*min(1,t*1.6) if t<1 else .26),0,1))*k_*(.50+.50*min(1,t*2.4))*(.70 if e==0 and t>.05 else 1)
        bl=L[b_]*1.62*(.80+.42*ss(-7,3,P[b_][:,2])*ss(34,24,P[b_][:,1]));q0=plume(P[b_],N[b_],F[b_],bl,bl*.40,sleek(t0[b_],b_.sum()),R,lift=.085,rows=(0,.28,.60,.85,1),wide=(.45,1,.88,.48,0),camber=.16,jit=.045,droop=.08);lay(q0,10.,.7);q=[q0,(lambda hl:lay(plume(P[hd],N[hd],F[hd],hl,hl*.36,sleek(t0[hd]*.9,hd.sum()),R,lift=.06,rows=(0,.35,.75,1),wide=(.5,1,.7,0),camber=.14,jit=.05,droop=.10),10.,.7))(L[hd]*(1.15+.9*ss(-12.5,-8.5,P[hd][:,2])))];ct=join(*q)
    else: ct=plume(P,N,F,L,L*(.42 if D else .56),fc(t0,m),R,lift=np.where(R.rand(m)<(.3 if D else .0),.35,.10),rows=(0,.45,.84,1),wide=(.4,1,.70,0),jit=.14 if D else .05)
    ct['W']=W(ct['src'])
    P,N=scatter(vf,nf,ff,3600 if D else 6000,lambda c:np.where(eye_(c)|(c[:,2]<-13.6),0,1)*np.where((c[:,1]<17)|(c[:,1]>31),1.8,.6),R);m=len(P);c=C(np.clip(place(P)+.12,0,1))*(1+R.normal(0,.12,(m,1)));dn=coat(P,N,B.flow(P)+.4*R.normal(0,1,(m,3)),ln(P)*R.uniform(.5,1.15,m)*(.6 if D else 1),np.full(m,.17),c*.5,c,R,lift=.35 if D else .2,clump=.4,per=6,seg=1);dn['W']=np.repeat(W(P),3,0)
    if not D: dn['c']=np.clip(dn['c']*A(1.0,.8,.7),0,1)
    if not D: # a skirt of belly feathers on the body alone: it hangs over the crease when a leg moves, where there was a black hole
        m2=300;an=R.uniform(0,2*np.pi,m2);rr=R.uniform(.45,1,m2);P=np.c_[np.sin(an)*4.9*rr,18.2-2.9*np.sqrt(np.maximum(0,1-rr**2*.9))+R.uniform(-.3,.6,m2),-1.2+np.cos(an)*6.4*rr];N=unit(np.c_[np.sin(an)*rr,-.12*np.ones(m2),np.cos(an)*rr]);F=np.c_[np.sin(an)*.15,-.8*np.ones(m2),.6*np.ones(m2)];sg_=np.where(np.arange(m2)%2==0,1,-1)
        fl_=np.arange(m2)<130;P[fl_]=np.c_[sg_*R.uniform(4.3,5.3,m2),R.uniform(17.2,21.6,m2),R.uniform(-3.5,8.5,m2)][fl_];N[fl_]=np.c_[sg_,0*an-.1,0*an][fl_]
        sh_=(np.arange(m2)>=130)&(np.arange(m2)<210);a_=J['ArmR'];P[sh_]=np.c_[sg_*(a_[0]+R.uniform(.2,1.3,m2)),a_[1]+R.uniform(-1.6,1.9,m2),a_[2]+R.uniform(-3.2,1.2,m2)][sh_];N[sh_]=unit(np.c_[sg_,.25+0*an,-.15+0*an])[sh_];F[sh_]=np.c_[sg_*.06,-.55+0*an,.8+0*an][sh_]
        t2=np.clip(R.normal(.28,.08,m2)+.35*ss(-2,-6,P[:,2]),0,1.2);l2=R.uniform(4.2,6.0,m2);o=np.argsort(P[:,1]);k2=lay(plume(P[o],N[o],F[o],l2,l2*.42,sleek(t2[o],m2),R,lift=.07,rows=(0,.28,.60,.85,1),wide=(.45,1,.88,.48,0),camber=.16,jit=.07,droop=.10),10.,.7);k2=dbl(k2);k2['W']=one('Body',k2)['W'];ct=joinw(ct,k2)
    # wings on the old bones: bird.wing builds with a fan of its own, which is then hung on Prim, Fore and Arm
    J2={b:p for b,p in J.items()};B2=list(BN)
    for s,q in((1,'R'),(-1,'L')): J2['Tip'+q]=J['Tip'+q+'_'];B2+=['Tip'+q]
    def pc(i,t,e,C=C,D=D): t=np.asarray(t);b=.10*ss(.2,.6,np.sin(t*24+i*.6));u=(.34-.02*i%2*0+.42*t if not D else .25+.35*t);return C(np.clip(u+(.10 if e<0 else 0)-b,0,1))*(.60 if e==0 else 1)*(1-.55*ss(.88,1,t)*(not D))[:,None]
    def cov(k_,m,side,C=C,D=D): return fc(np.clip(R.normal(.30+.07*k_ if k_<9 else .22,.07,m),0,1)*(1 if side>0 else 1.15),m)
    qk,pl=bird.quill,bird.plume
    if not D:
        def quill_(root,dirn,nrm,L,w,col,seg=9,bend=.05,lead=.33,blunt=.8,notch=0,sag=.03):
            h=R.normal(0,.05);q=qk(root,dirn,nrm,L*1.06,w*1.0,lambda t,e:C(np.clip(.16+h+.60*np.asarray(t)**1.3+.16*abs(e)+.05*np.sin(np.asarray(t)*26+h*90)*abs(e),0,1))*(.62 if e==0 else 1),seg=11,bend=bend,lead=lead,blunt=.45,notch=max(notch,.25),sag=sag);return dbl(q)
        bird.quill=quill_;bird.plume=lambda P,N,F,L,W,c,R,lift=.06,**_:lay(plume(P,N,F,L*1.22,W*.92,sleek(np.clip(R.normal(.22,.10,len(P)),0,1),len(P)),R,lift=lift+.02,rows=(0,.28,.60,.85,1),wide=(.45,1,.88,.48,0),camber=.14,jit=.04,droop=.06),10.,.7)
    fl,sm=bird.wing(J2,B2,dict(prim=[25,26.5,28,29.5,30.5,31,30.5,28.5,25,20],sec=22.0,w=(4.4,4.9),pc=pc,sc=pc,cov=cov,notch=.40,skin=hexc('#5b3a31') if D else hexc('#b5401a'),rows=[(11.,3.7,1.4,13),(7.2,2.9,.6,16),(4.4,2.2,-.1,20)]),R)
    if D: fl=[q for i,q in enumerate(fl) if R.rand()>.36]
    def hang(q):
        w=np.zeros((len(q['v']),len(BN)))
        for i in np.where(q['W'].any(0))[0]: b=B2[i];w[:,BN.index(b)]+=q['W'][:,i]
        q['W']=w;return q
    fl=[hang(q) for q in fl];sm=[hang(q) for q in sm]
    # tail: a fan, and three long streamers that end in an eye
    tl=[]
    for i in range(12):
        if D and R.rand()<.4: continue
        x=(i/11-.5)*2;tl.append(one('Tail',bird.quill(J['Tail']+A(x*1.4,-.05*abs(i-5.5),0),(x*.42,-.06,1),(0,1,0),(24 if not D else 15)*(1-.14*x*x),4.6,lambda t,e,i=i:pc(i,t,e),bend=.03*np.sign(x),seg=8)))
    if not D or 1:
        for b,x0,Ln in(('C',0,43.),('R',1,36.),('L',-1,36.)):
            if D and b!='C': continue
            if D: Ln=20
            p0,p1=J['Plume'+b],J['Tip'+b];end=p1+(p1-p0)*1.05+A(x0*2.5,-2.2,0);sh=curve([p0,(p0+p1)/2+A(0,.3,0),p1,(p1+end)/2,end] if not D else [p0,(p0+p1)/2,p1],40);ps=lambda t:sh[np.clip((t*39).astype(int),0,39)]
            def ww(z,b=b,x0=x0): w=np.zeros((len(z),len(BN)));r=ss(p1[2]-2.5,p1[2]+2.5,z);w[:,BN.index('Plume'+b)]=1-r;w[:,BN.index('Tip'+b)]=r;return w
            q=tube(sh,lambda t:.36*(1-.85*t),(lambda u,vv,p:C(np.clip(.2+.3*vv,0,1))) if D else (lambda u,vv,p:np.where((vv<.55)[:,None],flag(FL,.8),flag(BZ,.8))),5,40);q['W']=ww(q['src'][:,2]);tl.append(q)
            m=560 if not D else 90;t=np.sort(R.uniform(.03,.97,m));P=ps(t);d=unit(ps(np.minimum(1,t+.05))-ps(np.maximum(0,t-.05)));s=np.where(np.arange(m)%2==0,1,-1);side=unit(np.cross(d,A(0,1,0)))*s[:,None];l=np.where(t<.72,2.4+2.2*np.sin(t*4),6.2*np.sqrt(np.maximum(.03,1-((t-.86)/.15)**2)))*(1+R.normal(0,.08,m))*(1 if not D else .6);cc=C(np.clip(.25+.55*t+R.normal(0,.05,m),0,1));
            if not D: cc=C(np.clip(.80-.55*t+R.normal(0,.06,m),0,1))
            q=coat(P,np.repeat(A(0,1,0)[None],m,0),side+d*.75,l,np.full(m,.42),cc if not D else cc*.55,cc*.18 if not D else cc,R,lift=.05,clump=.15,seg=2,per=8);q['W']=ww(q['src'][:,2]);tl.append(q)
            if not D: # the light in them
                mm=300;t=np.sort(R.uniform(.02,.95,mm));P=ps(t)+R.choice([-.12,.14],mm)[:,None]*A(0,1,0);d=unit(ps(np.minimum(1,t+.05))-ps(np.maximum(0,t-.05)));s=np.where(np.arange(mm)%2==0,1,-1);side=unit(np.cross(d,A(0,1,0)))*s[:,None];q=coat(P,np.repeat(A(0,1,0)[None],mm,0),side*.8+d,np.where(t<.72,1.6+1.2*np.sin(t*4),3.0)*(1+R.normal(0,.2,mm)),np.full(mm,.26),np.zeros((mm,3)),np.zeros((mm,3)),R,lift=.0,clump=0,seg=1);q['c']=np.repeat(np.where((t>.70)[:,None],flag(BZ,.9),np.where((np.arange(mm)%3==0)[:,None],flag(BZ,.7),flag(CO,.8))),3,0);q['W']=ww(q['src'][:,2]);tl.append(q)

            if not D:
                c0=ps(np.array([.86]))[0]+A(0,.35,0);dd=unit(end-p1);sx_=unit(np.cross(dd,A(0,1,0)))
                for rr,cl_,h in((3.3,'#7a1d0c',.0),(2.4,BZ,.10),(1.5,'#1a0705',.20),(.95,FL,.30)):
                    m=90;an=R.uniform(0,6.283,m);r1=rr*np.sqrt(R.uniform(.25,1,m));P=c0+dd*(np.cos(an)*r1*1.35)[:,None]+sx_*(np.sin(an)*r1)[:,None]+A(0,h,0);c=flat(cl_,m)*(1+R.normal(0,.12,(m,1))) if isinstance(cl_,str) else np.zeros((m,3));q=coat(P,np.repeat(A(0,1,0)[None],m,0),dd+(P-c0)*.2,np.full(m,rr*.65),np.full(m,rr*.28),c*.8,c,R,lift=.04,clump=0,seg=1);q['c']=q['c'] if isinstance(cl_,str) else np.repeat(flag(cl_,.8)[None],len(q['v']),0);q['W']=ww(q['src'][:,2]);tl.append(q)
    if not D: # the train: long locks of flame that pour away behind her and curl over at the ends, as in every picture of her there ever was
        R_,R=R,np.random.RandomState(4) # its own dice, so that a change elsewhere leaves the train as it was
        for i in range(13):
            x=(i/12-.5)*2;b=('L','C','R')[int(np.clip(round(x*1.2)+1,0,2))];p0=J['Tail']+A(x*2.0,.3-.5*abs(x),-.5);ln_=R.uniform(66,108)*(1-.18*abs(x));turn=R.choice([-1,1])*R.uniform(.7,1.25);up_=R.uniform(-.25,.35);cu=R.uniform(2.0,3.8)
            tt=np.linspace(0,1,48);an=x*.30+turn*.55*np.sin(tt*2.6)+turn*cu*np.maximum(0,tt-.62)**1.6*2.6;el=-.10-.32*tt+up_*np.sin(tt*5)+.55*np.maximum(0,tt-.6);st=A(1,1,1)*np.stack([np.sin(an)*np.cos(el),np.sin(el),np.cos(an)*np.cos(el)],1)*ln_/47;sh=p0+np.r_[np.zeros((1,3)),np.cumsum(st,0)[:-1]]
            p1=J['Tip'+b];pb=J['Plume'+b]
            def wt(z,b=b,p1=p1,pb=pb): w=np.zeros((len(z),len(BN)));r=ss(p1[2]-6,p1[2]+4,z);r0=ss(pb[2]-1,pb[2]+5,z)*(1-r);w[:,BN.index('Tip'+b)]=r;w[:,BN.index('Plume'+b)]=r0;w[:,BN.index('Tail')]=1-r-r0;return w
            d_=unit(np.gradient(sh,axis=0));sd_=unit(np.cross(d_,A(0,1,0)[None]));uv=np.cross(sd_,d_)
            for j in range(24): # one lock is many threads; they part toward the end
                e=R.normal(0,1,2);k0=int(R.uniform(0,9));k1=int(R.uniform(26,48));sp=(.35+2.9*tt**1.3);wv=.35*np.sin(tt*R.uniform(9,15)+R.rand()*6)*tt;path=sh+sd_*((e[0]*sp+wv)[:,None])+uv*((e[1]*sp*.6)[:,None]);path=path[k0:k1:3];n_=len(path)
                if n_<5: continue
                hot_=R.rand()<.22;wd=R.uniform(.34,.80)*(.7 if hot_ else 1);T_=np.linspace(k0/47,k1/47,n_);dd=unit(np.gradient(path,axis=0));ax_=unit(np.cross(dd,unit(R.normal(0,1,3)+A(0,.6,0))[None]));hw=(wd*np.sin(np.pi*np.clip(.10+.90*np.linspace(0,1,n_),0,1))**.7)[:,None]*.5
                V_=np.stack([path-ax_*hw,path+ax_*hw],1).reshape(-1,3);nn_=np.repeat(np.cross(ax_,dd)*1.,2,0);nn_*=np.sign(nn_[:,1:2]+1e-6)
                c_=np.repeat(C(np.clip(1.02-.80*T_+R.normal(0,.07),0,1)),2,0)*(1+R.normal(0,.06)) if not hot_ else flag(FL if j%2 else BZ,.95)*np.ones((2*n_,3))
                I_=np.concatenate([[(2*q,2*q+1,2*q+3),(2*q,2*q+3,2*q+2)] for q in range(n_-1)]);I_=np.concatenate([I_,I_[:,::-1]]);g_=dict(v=V_,n=unit(nn_),c=c_,i=I_,src=np.repeat(path,2,0));g_['W']=wt(V_[:,2]);tl.append(g_)
        R=R_
    # crest
    m=4 if D else 0;cr=[]
    for i in range(m): x=(i/(m-1)-.5)*2;l=(R.uniform(6,13)*(1-.3*x*x)) if not D else R.uniform(3,6);cr.append(one('Crest',bird.quill(J['Crest']+A(x*1.3,-.3*x*x,abs(x)*.8),(x*.34+R.normal(0,.08)*(not D),R.uniform(-.75,-.15) if not D else .15,1),(0,1,-.8),l,.8 if not D else .7,lambda t,e:C(np.clip(.35+.6*np.asarray(t),0,1))*(.65 if e==0 else 1),seg=6,bend=.05*x,sag=.18,blunt=.5)))
    if not D:
        def wisp(b,p,d,l,w,lift,fall,side,hue): # one thread of flame: it leaves along d, rises, then falls back and curls
            t=np.linspace(0,1,9);d=unit(A(*d));q=A(*p)+d*(l*t)[:,None]+A(0,1,0)*(l*(lift*np.sin(t*np.pi*.55)-fall*t**2.2))[:,None]+A(1,0,0)*(l*side*t**1.6)[:,None];dd=unit(np.gradient(q,axis=0));ax=unit(np.cross(dd,unit(R.normal(0,.5,3)+A(.25*np.sign(side+1e-6),1,0))[None]));hw=(w*.5*np.sin(np.pi*np.clip(.14+.86*t,0,1))**.8)[:,None];V=np.stack([q-ax*hw,q+ax*hw],1).reshape(-1,3);n=np.repeat(np.cross(ax,dd),2,0);n*=np.sign(n[:,1:2]+1e-6);c=np.repeat(C(np.clip(hue+.55*t,0,1)),2,0)
            I=np.concatenate([[(2*k,2*k+1,2*k+3),(2*k,2*k+3,2*k+2)] for k in range(8)]);q=dbl(dict(v=V,n=unit(n),c=c,i=I,src=np.repeat(q,2,0),u=np.c_[np.tile([0,.06],9),np.repeat(t*l/10,2)]+R.rand()));return one(b,q)
        for i in range(150): x=R.uniform(-1,1);z=R.uniform(0,1);cr.append(wisp('Crest',J['Crest']+A(x*1.35,-.35*x*x-.05+.0*z,-1.2+2.8*z),(x*.22,.22-.42*z,1),R.uniform(5,11)*(1-.3*x*x),R.uniform(.30,.62),R.uniform(.05,.32),R.uniform(.10,.45),x*.10+R.normal(0,.05),R.uniform(.12,.34)))
        for i in range(150): s_=1 if i%2 else -1;h=R.uniform(37.0,41.9);cr.append(wisp('Head',(s_*(2.1+.35*np.sin((h-37)*.64)),h,R.uniform(-10.6,-8.0)),(s_*R.uniform(.05,.25),R.uniform(-1.15,-.35),1),R.uniform(3.2,7),R.uniform(.28,.55),R.uniform(0,.15),R.uniform(.05,.3),s_*.05,R.uniform(.12,.34)))
    bird.quill,bird.plume=qk,pl
    g='form-'+form+'_'
    if D: parts+=split(joinw(ct,dn),g+'coat','Feather')+split(joinw(*fl,*tl,*cr),g+'quills','Feather')+split(joinw(*sm),g+'coverts','Feather')
    glows={'flame':[],'blaze':[],'coal':[]}
    if not D:
        for nm,q in(('coat',joinw(ct,dn)),('quills',joinw(*fl,*tl,*cr)),('coverts',joinw(*sm))):
            for k_,mat,d_ in fire(q,g):
                if k_ is None: parts+=split(d_,g+nm,'Feather')
                else: glows[k_].append(d_)
    if D: # embers under the bald skin
        c=v[f].mean(1);t=f[(np.abs(noise(c*.32,8))<.045)&(c[:,1]<34)&(c[:,1]>14)];u,r=np.unique(t,return_inverse=True);q=dict(v=v[u]+n[u]*.12,n=n[u],c=np.ones((len(u),3)),i=r.reshape(-1,3),src=v[u]);q['W']=W(v[u]);parts+=split(q,g+'ember','Glow')
    else: # her skin is a bed of coals: dull red all over, brighter in the breast and along the cracks. It shows only between the feathers
        c=v[f].mean(1);bd=(c[:,1]>11.5)&(c[:,1]<37.5);cr_=np.abs(noise(c*.30,8))<.028;br=np.zeros(len(c),bool)
        for sel,k_ in((bd&~(cr_|br),'coal'),(bd&(cr_|br),'blaze')): t=f[sel];u,r=np.unique(t,return_inverse=True);q=dict(v=v[u]+n[u]*.10,n=n[u],c=np.clip(.72+.5*fbm(v[u]*.25,2),.4,1)[:,None]*np.ones((len(u),3)),i=r.reshape(-1,3),src=v[u]);q['W']=W(v[u]);glows[k_].append(q)
        for k_,l in glows.items(): parts+=split(joinw(*l),g+k_,'Glow')
R=np.random.RandomState(3);sc=hexc('#4a241c')*(1+.35*noise(v*1.6,2)+.25*np.abs(np.sin(noise(v*.8,4)*8)))[:,None]*.75
sc=np.where((v[:,1:2]>11.5)&(v[:,1:2]<39),hexc('#c8521e')*(1+.3*noise(v*1.6,2))[:,None],sc) # warm under the feathers, so no gap is a black hole
sk=dict(v=v,n=n,c=sc,i=f,src=v,W=W(v))
hc=lambda u,vv,p:mix(flat('#a8762c',len(u)),flat('#1a1210',len(u)),ss(.18,.85,vv))*(1+.2*noise(p*A(2,2,.7),3))[:,None]
bs_=lambda L_:[tuple(A(0,40.35,-13.3)+(A(*q)-A(0,40.35,-13.2))*.74) for q in L_]
bill=[one('Head',tube(bs_([(0,40.7,-13.2),(0,40.85,-14.9),(0,40.35,-16.4),(0,38.95,-17.2)]),lambda t:.74*.98*(1-t**1.8)+.03,hc,16,18)),one('Jaw',tube(bs_([(0,39.6,-13.0),(0,39.4,-14.5),(0,39.3,-15.5)]),lambda t:.52*(1-.85*t**2),hc,12,8)),one('Head',tube(bs_([(-.95,40.8,-14.3),(0,41.75,-14.2),(.95,40.8,-14.3)]),lambda t:.13+.06*np.sin(np.pi*t),lambda u,vv,p:flat('#8a4a1c',len(u)),7,12))]
eyes=[];lid_=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q]+A(.02*s,-.02,0);lid_.append(one('Head',tube([(1.15*s,41.55,-14.0),(2.15*s,41.95,-13.05),(2.75*s,42.0,-12.0),(2.55*s,41.75,-10.9)],lambda t:.23*np.sin(np.pi*(.12+.8*t))+.03,lambda u,vv,p:flat('#1b0b08',len(u))*(1+.3*noise(p*2,1))[:,None],8,14)));d=A(s,.0,-.42);eyes.append(one('Eye'+q,eye(o,d,.70,('#e08a1e','#5c2206'),pup=.46,bulge=.05)));lid_.append(one('Lid'+q,lid(o,d,.76,(np.cos(1.2),0,np.sin(1.2)*s),-1.29,'#160a08','#3a1a12',cover=(-.6,1.1),wide=1.3)))
    lc=lambda p:flat('#4a2a1e',len(p))*(1+.3*noise(p*1.2,3))[:,None]*(1-.35*ss(1.2,.1,p[:,1]))[:,None]
    J3=dict(J);J3['Shank'+q]=J['Tars'+q];B3=BN+['Shank'+q,'Toes'+q,'Hallux'+q]
    for x in bird.leg(J3,B3,q,lc,(2.6,'#17120f'),r=(.72,.62),rt=.62,toe=(4.0,5.0,4.0,3.0)): w=x['W'];nw=w[:,:len(BN)].copy();nw[:,BN.index('Tars'+q)]+=w[:,len(BN)];nw[:,BN.index('Foot'+q)]+=w[:,len(BN)+1]+w[:,len(BN)+2];x['W']=nw;lid_.append(x)
parts+=split(sk,'skin','Skin')+split(joinw(*bill,*lid_),'horn','Horn')+split(joinw(*eyes),'eyes','Eyes')
# ── an eagle, not a cockerel (1 Jan, the PM beside Jamie's picture): a short thick neck carried forward, broad shoulders, a bigger head, heavy feathered thighs, strong feet. Everything is redrawn here at once: feathers, skin, glow and bones
def eagle(p):
    x,y,z=p.T;zc=np.interp(y,[19,24.6,31.5,38,41],[-3,-4.8,-8.4,-9.2,-10.6]);hd=ss(37.,40.,y)
    k_=1+.50*ss(23,28.5,y)*(1-hd)+.16*hd;sh=1+.24*ss(15.5,20,y)*ss(29,24,y)*ss(7,-3,z);g=np.where(y<25,y,25+(np.minimum(y,38.5)-25)*.60)+np.maximum(0,y-38.5)*1.10
    return np.c_[x*k_*sh,g,zc+(z-zc)*k_-1.6*ss(26,38,y)]
wing_=lambda b:b[:3] in('Arm','For','Han','Pri','WTi','TeR','TeL') or (b[:2] in('Pr','Se') and b[2:3].isdigit())
leg_=lambda b:b[:5] in('Thigh','Shin'+b[4:5]) or b[:4] in('Shin','Tars','Foot')
side=lambda b:1 if b[-1]=='R' else -1
def moved(b,p): # how the points that hang on bone b are redrawn
    if b=='Root' or b[:2]=='Ti' or b[:3]=='Plu' or b=='Tail': return p
    if wing_(b): a_=J0['Arm'+b[-1]];return p+(eagle(a_[None])[0]-a_)
    if leg_(b):
        s=side(b);ax=np.c_[np.interp(p[:,1],[2,8,13,18],[3.66,3.72,3.75,3.2])*s,p[:,1],np.interp(p[:,1],[1.4,7.4,13,18],[1.2,3.4,-.6,1.2])];k_=np.interp(p[:,1],[0,7,9.5,13,17,20],[1.34,1.40,1.42,1.36,1.24,1.0])[:,None];return ax+(p-ax)*np.c_[k_,np.ones(len(p)),k_]
    return eagle(p)
J0={b:J[b].copy() for b in J}
for d in parts:
    if 'dying' in d['name']: pass
    v0=d['v'];o=np.zeros_like(v0)
    for j_,b in enumerate(BN):
        w=d['W'][:,j_];m=w>0
        if m.any(): o[m]+=w[m,None]*moved(b,v0[m])
    d['v']=o/np.maximum(1e-6,d['W'].sum(1))[:,None]
for b in J:
    if not b.endswith('_') and not leg_(b): J[b]=moved(b,J0[b][None])[0]
for q in('R','L'): del J['Tip'+q+'_']
save(OUT,parts,J,PAR,1/U);json.dump({b:[PAR[b] or '',*[round(float(x)/U,5) for x in J[b]]] for b in J},open('build/phoenix_skel.json','w'))
