"""The phoenix: a golden eagle's build, a pheasant's train, colours of embers; and the same bird worn out, bald in patches, grey as ash. Both in one body: groups form-dying and form-reborn. python3 beasts/phoenix.py → assets/people/phoenix.glb. 4 studs.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from big import *
import bird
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
B.cone((0,24.6,-4.8),(0,31.5,-8.4),4.9,3.3,2.5,flow=(0,-1,.35)).cone((0,31.5,-8.4),(0,38,-9.2),3.3,2.8,1.2,flow=(0,-1,.2)).egg((0,40.6,-10.6),(2.75,2.55,3.3),1.3,flow=(0,.05,1)).cone((0,40.6,-12),(0,40.2,-14.2),2.0,1.25,.8,flow=(0,.15,1)).both(lambda s:B.cone((1.0*s,42.2,-13.2),(2.3*s,42.0,-11.2),.55,.7,.6,flow=(0,.2,1)).egg((2.35*s,41.25,-12.24),(.85,.80,.85),.3,cut=True))
B.both(lambda s:B.cone((3.2*s,18.6,1.2),(3.75*s,13.0,-.6),3.5,2.3,1.8,flow=(0,-1,.15)).cone((3.75*s,13.0,-.6),(3.72*s,8.2,3.2),2.0,.75,1.2,flow=(0,-1,.35)))
lo,hi=(-10,6,-16),(10,45,16);v,n,f=mesh(B,lo,hi,.5,8000);vf,nf,ff=mesh(B,lo,hi,.45)
sd=lambda s:(lambda p:ss(-.2,1.6,p[:,0]*s));SG={'Body':((0,21.5,-3),(0,19.6,7),4.4),'Neck1':((0,26.5,-5.6),(0,31.5,-8.2),2.9),'Neck2':((0,33,-8.7),(0,37.4,-9.2),2.4),'Head':((0,40.5,-10),(0,40.4,-13),2.2),'Tail':((0,19.3,12),(0,19.2,14),1.4)}
for s,q in((1,'R'),(-1,'L')): SG.update({'Thigh'+q:((3.3*s,17.6,1),(3.7*s,13.8,-.3),2.4,sd(s)),'Shin'+q:((3.75*s,12.4,-.4),(3.72*s,8.4,3.0),1.3,sd(s))})
W=lambda p:weights(p,BN,SG,3.,.4);parts=[]
eye_=lambda c:np.hypot(np.hypot(c[:,1]-41.25,c[:,2]+12.24),(np.abs(c[:,0])-2.3)*.5)<1.02
ln=lambda p:.74*np.where(p[:,1]>37,1.8+.9*ss(-12,-8,p[:,2]),np.where(p[:,1]>25.5,3.0,np.where((np.abs(p[:,0])>2.2)&(p[:,1]<16),2.4,4.0)))
ramp=lambda h:(lambda t:(lambda C:C[np.clip(t*(len(C)-1),0,len(C)-1.001).astype(int)]+(C[np.clip(t*(len(C)-1),0,len(C)-1.001).astype(int)+1]-C[np.clip(t*(len(C)-1),0,len(C)-1.001).astype(int)])*((np.clip(t*(len(C)-1),0,len(C)-1.001))%1)[:,None])(np.array([hexc(x) for x in h])))
FIRE=ramp(('#2a0e0b','#4c1510','#742414','#96491a','#b98436'));ASH=ramp(('#3f3a37','#5d5651','#7a726b','#938a80','#a89d90'))
for form in('reborn','dying'):
    D=form=='dying';R=np.random.RandomState(12 if D else 9);bird.unit=unit;C=ASH if D else FIRE
    def place(p): x,y,z=p.T;return np.clip(.28+.40*ss(-1,-8,z)*ss(33,20,y)+.35*ss(17,11,y)+.25*(y>38)*ss(-9,-13,z)-.12*ss(-2,8,z)+.22*fbm(p*.12,3),0,1)
    P,N=scatter(vf,nf,ff,42000,lambda c:np.where(eye_(c)|((c[:,2]<-14.0)&(c[:,1]>38)),0,1)*np.where(c[:,1]>37,2.6,1),R);P,N=spaced(P,N,lambda p:ln(p)*.30,R)
    if D: q=(noise(P*.22,5)+.22*(P[:,1]<30)-.25*(P[:,1]>33)*(P[:,1]<39))>-.10;P,N=P[q],N[q]
    o=np.argsort(P[:,1]*.8-P[:,2]);P,N=P[o],N[o];m=len(P);F=B.flow(P)+(.28 if D else .08)*np.stack([noise(P*.4,k_) for k_ in(1,2,3)],1);L=ln(P)*(1+R.normal(0,.09,m))*(.9 if D else 1);t0=place(P)+R.normal(0,.06,m)
    def fc(t0,m,D=D,C=C):
        k_=(1+R.normal(0,.08,(m,1)));return lambda t,e:C(np.clip(t0+(.26*t-.10 if not D else .05*t),0,1))*k_*(.52 if t<.05 else 1)*(.62 if e==0 else 1)*(1-.42*(t>.9)*(1 if not D else .3))
    ct=plume(P,N,F,L,L*(.42 if D else .56),fc(t0,m),R,lift=np.where(R.rand(m)<(.3 if D else .0),.35,.10),rows=(0,.45,.84,1),wide=(.4,1,.70,0),jit=.14 if D else .05);ct['W']=W(ct['src'])
    P,N=scatter(vf,nf,ff,3600 if D else 6000,lambda c:np.where(eye_(c)|(c[:,2]<-13.6),0,1)*np.where((c[:,1]<17)|(c[:,1]>31),1.8,.6),R);m=len(P);c=C(np.clip(place(P)+.12,0,1))*(1+R.normal(0,.12,(m,1)));dn=coat(P,N,B.flow(P)+.4*R.normal(0,1,(m,3)),ln(P)*R.uniform(.5,1.15,m)*(.6 if D else 1),np.full(m,.17),c*.5,c,R,lift=.35 if D else .2,clump=.4,per=6,seg=1);dn['W']=np.repeat(W(P),3,0)
    # wings on the old bones: bird.wing builds with a fan of its own, which is then hung on Prim, Fore and Arm
    J2={b:p for b,p in J.items()};B2=list(BN)
    for s,q in((1,'R'),(-1,'L')): J2['Tip'+q]=J['Tip'+q+'_'];B2+=['Tip'+q]
    def pc(i,t,e,C=C,D=D): t=np.asarray(t);b=.10*ss(.2,.6,np.sin(t*24+i*.6));u=(.34-.02*i%2*0+.42*t if not D else .25+.35*t);return C(np.clip(u+(.10 if e<0 else 0)-b,0,1))*(.60 if e==0 else 1)*(1-.55*ss(.88,1,t)*(not D))[:,None]
    def cov(k_,m,side,C=C,D=D): return fc(np.clip(R.normal(.30+.07*k_ if k_<9 else .22,.07,m),0,1)*(1 if side>0 else 1.15),m)
    fl,sm=bird.wing(J2,B2,dict(prim=[25,26.5,28,29.5,30.5,31,30.5,28.5,25,20],sec=22.0,w=(4.4,4.9),pc=pc,sc=pc,cov=cov,notch=.40,skin=hexc('#5b3a31'),rows=[(11.,3.7,1.4,13),(7.2,2.9,.6,16),(4.4,2.2,-.1,20)]),R)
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
            q=tube(sh,lambda t:.36*(1-.85*t),lambda u,vv,p:C(np.clip(.2+.3*vv,0,1)),5,40);q['W']=ww(q['src'][:,2]);tl.append(q)
            m=560 if not D else 90;t=np.sort(R.uniform(.03,.97,m));P=ps(t);d=unit(ps(np.minimum(1,t+.05))-ps(np.maximum(0,t-.05)));s=np.where(np.arange(m)%2==0,1,-1);side=unit(np.cross(d,A(0,1,0)))*s[:,None];l=np.where(t<.72,2.4+2.2*np.sin(t*4),6.2*np.sqrt(np.maximum(.03,1-((t-.86)/.15)**2)))*(1+R.normal(0,.08,m))*(1 if not D else .6);cc=C(np.clip(.25+.55*t+R.normal(0,.05,m),0,1));q=coat(P,np.repeat(A(0,1,0)[None],m,0),side+d*.75,l,np.full(m,.42),cc*.55,cc,R,lift=.05,clump=.15,seg=2,per=8);q['W']=ww(q['src'][:,2]);tl.append(q)
            if not D:
                c0=ps(np.array([.86]))[0]+A(0,.35,0);dd=unit(end-p1);sx_=unit(np.cross(dd,A(0,1,0)))
                for rr,cl_,h in((3.1,'#c9782a',.0),(2.2,'#3a0f0c',.10),(1.35,'#d8a23a',.20),(.6,'#1a0705',.30)):
                    m=90;an=R.uniform(0,6.283,m);r1=rr*np.sqrt(R.uniform(.25,1,m));P=c0+dd*(np.cos(an)*r1*1.35)[:,None]+sx_*(np.sin(an)*r1)[:,None]+A(0,h,0);c=flat(cl_,m)*(1+R.normal(0,.12,(m,1)));q=coat(P,np.repeat(A(0,1,0)[None],m,0),dd+(P-c0)*.2,np.full(m,rr*.65),np.full(m,rr*.28),c*.8,c,R,lift=.04,clump=0,seg=1);q['W']=ww(q['src'][:,2]);tl.append(q)
    # crest
    m=22 if not D else 4;cr=[]
    for i in range(m): x=(i/(m-1)-.5)*2;l=(R.uniform(5,9.5)*(1-.35*x*x)) if not D else R.uniform(3,6);cr.append(one('Crest',bird.quill(J['Crest']+A(x*1.3,-.3*x*x,abs(x)*.8),(x*.28,.30 if not D else .15,1),(0,1,-.8),l,1.25 if not D else .7,lambda t,e:C(np.clip(.35+.6*np.asarray(t),0,1))*(.65 if e==0 else 1),seg=6,bend=.05*x,sag=.18,blunt=.5)))
    g='form-'+form+'_'
    parts+=split(joinw(ct,dn),g+'coat','Feather')+split(joinw(*fl,*tl,*cr),g+'quills','Feather')+split(joinw(*sm),g+'coverts','Feather')
    if D: # embers under the bald skin
        c=v[f].mean(1);t=f[(np.abs(noise(c*.32,8))<.045)&(c[:,1]<34)&(c[:,1]>14)];u,r=np.unique(t,return_inverse=True);q=dict(v=v[u]+n[u]*.12,n=n[u],c=np.ones((len(u),3)),i=r.reshape(-1,3),src=v[u]);q['W']=W(v[u]);parts+=split(q,g+'ember','Glow')
    else: # fire between the feathers: skin under breast, neck and wing root
        c=v[f].mean(1);t=f[(noise(c*.30,8)>.10)&(c[:,1]>17)&(c[:,1]<36)];u,r=np.unique(t,return_inverse=True);q=dict(v=v[u]+n[u]*.18,n=n[u],c=np.ones((len(u),3)),i=r.reshape(-1,3),src=v[u]);q['W']=W(v[u]);parts+=split(q,g+'flame','Glow')
R=np.random.RandomState(3);sc=hexc('#4a241c')*(1+.35*noise(v*1.6,2)+.25*np.abs(np.sin(noise(v*.8,4)*8)))[:,None]*.75
sk=dict(v=v,n=n,c=sc,i=f,src=v,W=W(v))
hc=lambda u,vv,p:mix(flat('#a5813f',len(u)),flat('#2b221c',len(u)),ss(.45,.95,vv))*(1+.2*noise(p*A(2,2,.7),3))[:,None]
bill=[one('Head',tube([(0,40.7,-13.2),(0,40.95,-15.2),(0,40.4,-17.1),(0,38.6,-18.2)],lambda t:1.35*(1-t**1.8)+.04,hc,16,18)),one('Jaw',tube([(0,39.6,-13.0),(0,39.35,-14.8),(0,39.2,-16.2)],lambda t:.85*(1-.85*t**2),hc,12,8)),one('Head',tube([(-1.1,40.9,-14.6),(0,42.0,-14.5),(1.1,40.9,-14.6)],lambda t:.25+.1*np.sin(np.pi*t),lambda u,vv,p:flat('#b98c3a',len(u)),7,12))]
eyes=[];lid_=[]
for s,q in((1,'R'),(-1,'L')):
    o=J['Eye'+q]+A(.12*s,0,0);d=A(s,.0,-.42);eyes.append(one('Eye'+q,eye(o,d,.88,('#d8922a','#a3521a'),pup=.40)));lid_.append(one('Lid'+q,lid(o,d,.95,(np.cos(1.2),0,np.sin(1.2)*s),-1.29,'#2a1c18','#7d5347',cover=(-.6,1.1),wide=1.3)))
    lc=lambda p:flat('#a37b34',len(p))*(1+.3*noise(p*1.2,3))[:,None]*(1-.35*ss(1.2,.1,p[:,1]))[:,None]
    J3=dict(J);J3['Shank'+q]=J['Tars'+q];B3=BN+['Shank'+q,'Toes'+q,'Hallux'+q]
    for x in bird.leg(J3,B3,q,lc,(2.6,'#17120f'),r=(.72,.62),rt=.62,toe=(4.0,5.0,4.0,3.0)): w=x['W'];nw=w[:,:len(BN)].copy();nw[:,BN.index('Tars'+q)]+=w[:,len(BN)];nw[:,BN.index('Foot'+q)]+=w[:,len(BN)+1]+w[:,len(BN)+2];x['W']=nw;lid_.append(x)
parts+=split(sk,'skin','Skin')+split(joinw(*bill,*lid_),'horn','Horn')+split(joinw(*eyes),'eyes','Eyes')
for q in('R','L'): del J['Tip'+q+'_']
save(OUT,parts,J,PAR,1/U);json.dump({b:[PAR[b] or '',*[round(float(x)/U,5) for x in J[b]]] for b in J},open('build/phoenix_skel.json','w'))
