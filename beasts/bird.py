"""Birds: everything a crow, an owl (and one day a phoenix) have in common. Owner: creatures chat.
The wing is built spread, along x, every flight feather on a bone of its own fan (Pr1..5 on the hand, Se1..5 on the forearm, Te on the upper arm), so it shuts as a real one does: feather over feather. The coverts ride on the same bones."""
from core import *
def wingbones(J,PAR,sh,la,lf,lh,rise=0.,sweep=.06,body='Body'): # shoulder (right), lengths of arm, forearm, hand
    for s,q in((1,'R'),(-1,'L')):
        p=A(sh[0]*s,sh[1],sh[2]);d=lambda y,z:unit(A(s,y,z));e=p+d(rise,.42)*la;w=e+d(rise,-.38)*lf;t=w+d(rise*.5,.22)*lh
        J.update({'Arm'+q:p,'Fore'+q:e,'Hand'+q:w});PAR.update({'Arm'+q:body,'Fore'+q:'Arm'+q,'Hand'+q:'Fore'+q})
        for i in range(5): J[f'Pr{i+1}{q}']=w+(t-w)*(.10+.21*i);PAR[f'Pr{i+1}{q}']='Hand'+q
        for i in range(5): J[f'Se{i+1}{q}']=e+(w-e)*(.94-.21*i);PAR[f'Se{i+1}{q}']='Fore'+q
        J['Te'+q]=p+(e-p)*.55;PAR['Te'+q]='Arm'+q
        J['Tip'+q]=t;PAR['Tip'+q]='Hand'+q
shut=lambda t:np.sqrt(np.clip(t*(1-t)*9,.0,1))+.01 # a limb closes at its ends: no open pipe at the shoulder
def quill(root,dirn,nrm,L,w,col,seg=9,bend=.05,lead=.33,blunt=.8,notch=0,sag=.03):
    """one flight feather. lead = share of the width in front of the shaft. col(t,e) with e -1 (front edge) .. 0 shaft .. 1 (back edge)"""
    D=unit(A(*dirn));N=unit(A(*nrm)-D*(A(*nrm)@D));S=np.cross(D,N);t=np.linspace(0,1,seg+1);pw=np.minimum(1,(t*5+.16))*np.where(t>.72,np.sqrt(np.maximum(0,1-((t-.72)/.285)**2))*blunt+(1-blunt)*(1-(t-.72)/.28),1);pw[-1]=.04
    fr=lead*np.where(t>.55,1-notch*ss(.5,.62,t),1);c=A(*root)+D*(L*t)[:,None]-S*(bend*L*t*t)[:,None]-N*(sag*L*t*t)[:,None];V=[];C=[];M=[]
    for e,off,h in((-1,-fr,0.),(0,0*t,.07),(.5,(1-lead)*.5+0*t,.045),(1,(1-lead)+0*t,0.)): V.append(c+S*(w*off*pw)[:,None]+N*(h*w));C.append(col(t,e));M.append(unit(N*np.ones((seg+1,1))+S*(.35*e)))
    V=np.stack(V,1).reshape(-1,3);C=np.stack(C,1).reshape(-1,3);M=np.stack(M,1).reshape(-1,3);I=[]
    for j in range(seg):
        for k in range(3): a=j*4+k;I+=[(a,a+1,a+5),(a,a+5,a+4)]
    I=np.array(I);g=np.cross(V[I[0][1]]-V[I[0][0]],V[I[0][2]]-V[I[0][0]])
    if g@N<0: I=I[:,::-1]
    x=np.stack([np.abs(o_)*w*pw for o_ in(-fr,0*t,(1-lead)*.5+0*t,(1-lead)+0*t)],1).reshape(-1);y=np.repeat(L*t,4);T_=10.;return dict(v=V,n=M,c=np.clip(C,0,1),i=I,src=V,u=np.c_[x*.77-y*.64,x*.64+y*.77]/T_+(L*7.13%1)) # strands along the barbs (core.lay)
def wing(J,BN,sp,R):
    """sp: prim (lengths of 10 from the wrist outwards), sec (length), w (widths prim, sec), pc(i,t,e) primaries' colour, sc(i,t,e), cov(k, n) → colour function of small feathers for row k, rows = [(length, width, back from the bone, count)...]"""
    out=[];small=[]
    for s,q in((1,'R'),(-1,'L')):
        e,w,t=J['Fore'+q],J['Hand'+q],J['Tip'+q];up=A(0,1,0)
        for i in range(10): # primaries: a fan from straight back to nearly straight out
            f=i/9;r=w+(t-w)*(.06+.92*f);d=A(s*(.10+1.75*f**1.5),-.02,1);b=f'Pr{min(4,i//2)+1}{q}';out.append(only(BN,b,quill(r-up*(.05*i),d,(0,1,0),sp['prim'][i],sp['w'][0]*(1-.12*f),lambda t,e,i=i:sp['pc'](i,t,e*s if 0 else e),bend=-.05*s*(1),lead=.42-.24*f if s>0 else .42-.24*f,notch=sp.get('notch',0)*(i>4))))
        for i in range(12): # secondaries
            f=i/11;r=w+(e-w)*(.03+.95*f);d=A(s*(.09-.16*f),-.03,1);b=f'Se{min(4,int(i/2.4))+1}{q}';out.append(only(BN,b,quill(r-up*(.05*i+.4),d,(0,1,0),sp['sec']*(1-.10*np.sin(f*3)),sp['w'][1],lambda t,e,i=i:sp['sc'](i,t,e),bend=.03*s,lead=.4)))
        p=J['Arm'+q]
        for i in range(5): f=i/4;r=e+(p-e)*(.05+.7*f);out.append(only(BN,'Te'+q,quill(r-up*(.1*i-.1),A(-s*.12*f,-.03,1),(0,1,0),sp['sec']*(.92-.12*f),sp['w'][1]*1.05,lambda t,e,i=i:sp['sc'](12+i,t,e),bend=.03*s,lead=.45)))
        for side in(1,-1): # above and below
            for k,(L,W,back,n) in enumerate(sp['rows']):
                for b0,b1,nm in((w,t,'Pr'),(e,w,'Se'),(p,e,'Te')):
                    m=int(n*{'Pr':.75,'Se':1.,'Te':.7}[nm]);f=(np.arange(m)+.5+R.uniform(-.2,.2,m))/m;P=b0+(b1-b0)*f[:,None]+np.c_[0*f,side*(.55-.10*k)+0*f,back+0*f];
                    fan=np.c_[s*(.05+1.15*f**1.6),0*f,1+0*f] if nm=='Pr' else np.c_[s*.05+0*f,0*f,1+0*f];l=L*(1+R.normal(0,.05,m))*(1 if nm!='Pr' else 1.05)
                    idx=(np.clip((f*5).astype(int),0,4)+1) if nm=='Pr' else (5-np.clip((f*5).astype(int),0,4)) if nm=='Se' else None
                    c=sp['cov'](k,m,side);q0=plume(P,np.repeat(A(0,side,0)[None],m,0),fan,l,W*np.ones(m),c,R,lift=.06+.03*k,rows=(0,.35,.75,.93,1),wide=(.45,.95,1.,.62,0),droop=.05)
                    w0=np.zeros((len(q0['v']),len(BN)));kk=np.repeat(np.arange(m),len(q0['v'])//m)
                    for j in range(len(kk)): w0[j,BN.index((f'{nm}{idx[kk[j]]}{q}') if idx is not None else 'Te'+q)]=1
                    q0['W']=w0;small.append(q0)
            # the arm itself, under little scale-like feathers in front
            m=sp['rows'][-1][3]*3
            for b0,b1,bn in((p,e,'Arm'+q),(e,w,'Fore'+q),(w,t,'Hand'+q)):
                f=R.rand(m)*(.80 if bn[:4]=='Fore' else .84)+(.16 if bn[:4]=='Hand' else 0);a=R.uniform(-1.5,.7,m);P=b0+(b1-b0)*f[:,None]+np.c_[0*f,side*np.cos(a)*.75*np.maximum(.4,1-.3*(bn[:4]=='Hand')),np.sin(a)*.95];Nn=unit(np.c_[0*f,side*np.cos(a),np.sin(a)]);Ls=sp['rows'][-1][0]*.55;q0=plume(P,Nn,np.c_[s*.15+0*f,0*f,1+0*f],Ls*(1+R.normal(0,.1,m)),Ls*.7,sp['cov'](9,m,side),R,lift=.04);small.append(only(BN,bn,q0)) # shut, these go in under the breast feathers with the arm (Anim/_wing, sink)
        small.append(only(BN,'Arm'+q,tube([p,(p+e)/2,e],lambda t:(1.0-.25*t)*shut(t),lambda u,v,p:np.ones((len(u),3))*sp['skin'],8,4)));small.append(only(BN,'Fore'+q,tube([e,(e+w)/2,w],lambda t:(.8-.15*t)*shut(t),lambda u,v,p:np.ones((len(u),3))*sp['skin'],8,4)));small.append(only(BN,'Hand'+q,tube([w,(w+t)/2,t],lambda t:.6-.35*t,lambda u,v,p:np.ones((len(u),3))*sp['skin'],6,4)))
    return out,small
def tail(root,BN,b,n,L,w,col,spread=.55,down=-.35,seg=8,step=.05):
    o=[]
    for i in range(n):
        x=(i/(n-1)-.5)*2;k=abs(x);o.append(only(BN,b(x),quill(A(*root)+A(x*1.3,-k*step*n/2,0),A(x*spread,down,1),(0,1,-down),L*(1-.10*k**2),w,lambda t,e,i=i:col(i,t,e),seg=seg,bend=.02*np.sign(x),lead=.3 if x>0 else .3,blunt=.85)))
    return o
def leg(J,BN,q,col,claw,r=(.42,.36),toe=(3.2,3.8,3.2,2.4),rt=.30,scutes=11,ang=(-.55,0,.55),feet='Foot'): # the bare shank with its plates, four toes with joints, claws
    a,f=J['Shank'+q],J[feet+q];o=[only(BN,'Shank'+q,tube([a,(a+f)/2,f+A(0,.15,0)],lambda t:(r[0]+(r[1]-r[0])*t)*(1+.07*np.abs(np.sin(t*np.pi*scutes))**.5),lambda u,v,p:col(p)*(.72+.28*np.abs(np.sin(v*np.pi*scutes))[:,None]**.6),10,scutes*4))]
    s=1 if q=='R' else -1
    for i,(L,an) in enumerate(zip(toe,(ang[0]*s,ang[1]*s,ang[2]*s,np.pi+.12*s))):
        d=A(np.sin(an),0,-np.cos(an));b='Hallux' if i==3 else 'Toes';p=[f+A(0,.05,0),f+d*L*.34+A(0,.12,0),f+d*L*.68+A(0,-.02,0),f+d*L+A(0,-.12,0)];p=[x*A(1,0,1)+A(0,max(rt*.95,x[1]*0+rt*(1.35-.14*k)),0) for k,x in enumerate(p)]
        o.append(only(BN,b+q,tube(p,lambda t:rt*(1.12-.42*t)*(1+.17*np.cos(t*np.pi*2*3.0)),lambda u,v,p:col(p)*(.70+.30*np.abs(np.sin(v*np.pi*L*2.6))[:,None]**.5),8,int(L*7))))
        c=p[-1];l=claw[0];o.append(only(BN,b+q,tube([c-d*.12,c+d*l*.55+A(0,.10*l,0),c+d*l*.98+A(0,-rt*.72,0)],lambda t:rt*.62*(1-.92*t),lambda u,v,p:flat(claw[1],len(u))*(.7+.5*v)[:,None],6,7)))
    return o
