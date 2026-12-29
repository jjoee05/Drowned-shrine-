"""The brown rat of the lane. python3 beasts/rat.py → assets/people/rat.glb. 22 cm and a tail of 18: grizzled coat with long guard hairs, bare pink hands, a ringed tail with a kink in it, one torn ear.  Owner: creatures chat."""
import sys,os;sys.path.insert(0,os.path.dirname(__file__))
from core import *
S=.0326*1.25;R=np.random.RandomState(4);OUT='assets/people/rat.glb'
J={'Root':(0,0,0),'Hips':(0,5.0,5.2),'Spine':(0,5.6,1.6),'Chest':(0,4.7,-2.6),'Neck':(0,4.6,-5.6),'Head':(0,4.9,-7.4),'Jaw':(0,3.9,-8.2),'EarR':(1.25,6.1,-7.7),'EarL':(-1.25,6.1,-7.7)};PAR={'Root':None,'Hips':'Root','Spine':'Hips','Chest':'Spine','Neck':'Chest','Head':'Neck','Jaw':'Head','EarR':'Head','EarL':'Head'}
for s,q in((1,'R'),(-1,'L')):
    J.update({'UpArm'+q:(1.5*s,3.7,-4.6),'LoArm'+q:(1.9*s,2.3,-3.0),'Hand'+q:(1.6*s,.55,-4.4),'Thigh'+q:(1.7*s,4.3,5.6),'Shin'+q:(2.6*s,2.7,3.2),'Foot'+q:(2.1*s,.75,6.0)});PAR.update({'UpArm'+q:'Chest','LoArm'+q:'UpArm'+q,'Hand'+q:'LoArm'+q,'Thigh'+q:'Hips','Shin'+q:'Thigh'+q,'Foot'+q:'Shin'+q})
TL=[(0,3.6,8.6),(0,2.3,11.0),(.3,1.2,13.6),(.9,.62,16.4),(1.2,.50,19.2),(.9,.45,22.0),(.1,.40,24.6),(-.5,.38,27.0)]
for i in range(7): J[f'Tail{i+1}']=TL[i];PAR[f'Tail{i+1}']=f'Tail{i}' if i else 'Hips'
J={k:A(*v) for k,v in J.items()};BN=list(J)
B=Body();B.egg((0,4.9,3.8),(3.0,3.2,4.6),flow=(0,-.15,1)).egg((0,4.4,-2.2),(2.3,2.5,4.4),2.2,flow=(0,-.1,1)).cone((0,3.8,7),(0,3.4,9),1.7,.75,1.2,flow=(0,-.4,1)).cone((0,4.5,-5),(0,4.9,-7.6),2.0,1.75,1.3,flow=(0,-.1,1))
B.egg((0,5.0,-8.2),(1.6,1.6,2.2),1,flow=(0,.12,1)).cone((0,5.0,-9),(0,4.35,-11.9),1.3,.55,.8,flow=(0,.25,1)).both(lambda s:B.egg((.42*s,4.05,-11.45),(.50,.46,.75),.3,flow=(s*.6,0,1)).egg((1.0*s,4.4,-8.8),(.85,.95,1.3),.6,flow=(s*.3,0,1))).cone((0,3.75,-8.4),(0,3.65,-10.5),.85,.42,.4,flow=(0,-.2,1))
B.both(lambda s:B.cone(A(1.3*s,4.2,-4.4),J['LoArmR']*A(s,1,1),1.25,.72,.8,flow=(0,-1,.4)).cone(J['LoArmR']*A(s,1,1),J['HandR']*A(s,1,1),.66,.36,.4,flow=(0,-1,-.4)).cone(A(1.7*s,4.4,5.2),J['ShinR']*A(s,1,1),2.1,1.15,1.,flow=(0,-1,.35)).cone(J['ShinR']*A(s,1,1),J['FootR']*A(s,1,1),.95,.45,.6,flow=(0,-1,.5)))
lo,hi=(-5,.1,-13),(5,9.5,11);v,n,f=mesh(B,lo,hi,.17,9000);vf,nf,ff=mesh(B,lo,hi,.16)
sd=lambda s:(lambda p:ss(.05,1.0,p[:,0]*s));g={'Hips':((0,4.8,4),(0,4.2,7.6),2.8),'Spine':((0,5,0),(0,5,2),2.8),'Chest':((0,4.4,-4),(0,4.6,-1),2.3),'Neck':((0,4.5,-5.4),(0,4.8,-6.6),1.9),'Head':((0,5,-8),(0,4.5,-11.5),1.3),'Jaw':((0,3.7,-8.8),(0,3.65,-10.4),.4,lambda p:ss(3.85,3.65,p[:,1])),'Tail1':((0,3.5,8.8),(0,2.6,10.6),.7)}
for s,q in((1,'R'),(-1,'L')): m=sd(s);a=lambda k:J[k+q];g.update({'UpArm'+q:(a('UpArm'),a('LoArm')+A(0,.2,-.1),.9,m),'LoArm'+q:(a('LoArm'),a('Hand')+A(0,.3,0),.6,m),'Hand'+q:(a('Hand'),a('Hand')+A(0,-.3,-.5),.4,m),'Thigh'+q:(a('Thigh'),a('Shin')+A(0,.4,.4),1.6,m),'Shin'+q:(a('Shin')+A(0,-.2,.4),a('Foot')+A(0,.3,-.4),.8,m),'Foot'+q:(a('Foot'),a('Foot')+A(0,-.3,-1),.45,m)})
W=lambda p:weights(p,BN,g,3.,.3)
EY=A(1.12,5.35,-9.75);eye=lambda c:((np.abs(c[:,0])-EY[0])**2+(c[:,1]-EY[1])**2+(c[:,2]-EY[2])**2)<.40**2
BK,GZ,BL,PK=hexc('#2a231d'),hexc('#7d6a52'),hexc('#9b948a'),hexc('#b98278')
def lens(p): x,y,z=p.T;L=.35+1.0*ss(-10.6,-5,z)+.35*ss(0,5,z);L=np.where(y<2.6,np.minimum(L,.75),L);return np.where((y<1.3),.3,L)
P,N=scatter(vf,nf,ff,52000,lambda c:np.where(eye(c)|(c[:,1]<.75)|(c[:,2]<-12.32),0,1)*np.where(c[:,2]<-7,2.4,1),R);F=B.flow(P)+.35*np.stack([noise(P*.8,k) for k in(1,2,3)],1);L=lens(P);gd=R.rand(len(P))<.12;L=L*(1+R.normal(0,.12,len(P)))*np.where(gd&(P[:,2]>-6)&(P[:,1]>3),1.55,1)
def paint(p,m): k=fbm(p*.6,3)[:,None];b=ss(3.6,2.5,p[:,1]+.4*noise(p*1.2,5)+.12*(np.abs(p[:,0])))[:,None];r=R.rand(m,1);t=np.where(r<.42,GZ*1.15,np.where(r<.9,BK*1.25,hexc('#a08c70')));t=t*(1+.25*k);dirt=.35*ss(1.8,.6,p[:,1])[:,None];return (t*(1-b)+BL*(1+.1*k)*b)*(1-dirt)
c=paint(P,len(P));c=np.where(gd[:,None]&(P[:,1:2]>3.4),BK*1.1,c)*(1+R.normal(0,.08,(len(P),1)));ct=coat(P,N,F,L,.036+.02*L,c*.42,c,R,lift=.26,clump=.38,per=9,seg=1);ct['W']=W(ct['src'])
sk=dict(v=v,n=n,c=np.where((v[:,1:2]<1.0)|(v[:,2:3]<-12.3),PK*.6,paint(v,len(v))*.35+BK*.12),i=f,src=v,W=W(v))
def only(b,q): w=np.zeros((len(q['v']),len(BN)));w[:,BN.index(b)]=1;q['W']=w;return q
one=lambda h,u:hexc(h)*np.ones((len(u),3));bare=[];wh=[]
pts=np.array(TL);sg=np.linspace(0,1,len(pts))
def tcol(u,v,p): d=np.maximum(0,np.cos(u*2*np.pi)*0+p[:,1]*0+np.sin(u*2*np.pi));return mix(one('#8c6f64',u),one('#4f4039',u),np.clip(.35+.5*noise(p*A(3,3,.6),2)+.3*d,0,1))*(.70+.30*np.abs(np.sin(v*np.pi*120))[:,None]**.5)
tq=tube(TL,lambda t:.62*(1-t)**.75+.09,tcol,10,170);d=np.clip((tq['v'][:,2]-TL[0][2])/(TL[-1][2]-TL[0][2])*7,0,6.999);tw=np.zeros((len(d),len(BN)))
z=np.array([p[2] for p in TL]);k=np.clip(np.searchsorted(z,tq['v'][:,2])-1,0,6);fr=(tq['v'][:,2]-z[k])/(z[k+1]-z[k])
for j in range(len(k)): b=ss(.5,1,fr[j])*.5;tw[j,BN.index(f'Tail{k[j]+1}')]+=1-b;tw[j,BN.index(f'Tail{min(7,k[j]+2)}')]+=b
tq['W']=tw;bare.append(tq)
for s,q in((1,'R'),(-1,'L')):
    M=euler(-.25,-s*.65,-s*.55);o=J['Ear'+q]+A(-.1*s,-.2,.1)
    for kk in(0,1):
        def ear(u,v,s=s,M=M,o=o,kk=kk): a=(u-.5)*2;w=1.0*np.sin(np.pi*np.clip(.16+.84*v,0,1))**.65*(1-(.30*np.exp(-((v-.70)/.06)**2)*(a>.35) if s<0 else 0));return np.c_[a*w*s,1.95*v,.42*a*a-.25-.05*kk+.3*v]@M.T+o
        bare.append(only('Ear'+q,sheet(ear,12,10,lambda u,v,p:mix(one('#8d6a5f',u),one('#5a453d',u),np.clip(np.abs(u-.5)*1.5+.2*noise(p*3,2),0,1))*(.55+.45*v)[:,None],flip=(s>0)!=(kk==0))))
    e=EY*A(s,1,1);bare.append(only('Head',tube([e+A(s*.17,np.sin(a)*.36,np.cos(a)*.38) for a in np.linspace(0,2*np.pi,13)],lambda t:.06+0*t,lambda u,v,p:one('#1a1310',u),5,20)))
    for nm,c,nf_,sp,l in(('Hand',J['Hand'+q],4,.42,.80),('Foot',J['Foot'+q]+A(0,-.42,-1.5),5,.40,.95)): # bare hands: palm, long fingers, a small nail
        if nm=='Foot': bare.append(only('Foot'+q,tube([J['Foot'+q]+A(0,-.1,.1),J['Foot'+q]+A(0,-.38,-.7),c+A(0,0,-.1)],lambda t:.30+.12*t,lambda u,v,p:one('#93695f',u)*(.75+.2*noise(p*3,1))[:,None],8,6)))
        else: c=c+A(0,-.22,-.25);bare.append(only('Hand'+q,tube([J['Hand'+q]+A(0,.2,.05),c+A(0,.03,.1),c+A(0,0,-.15)],lambda t:.24+.10*t,lambda u,v,p:one('#93695f',u)*(.75+.2*noise(p*3,1))[:,None],8,5)))
        for i in range(nf_):
            a=(i-(nf_-1)/2)*sp;d=A(np.sin(a),0,-np.cos(a));L_=l*(1-.10*abs(i-(nf_-1)/2)**1.6);p0=c+d*.18;pt=[p0,p0+d*L_*.5+A(0,.16,0),p0+d*L_*.85+A(0,-.02,0),p0+d*L_+A(0,-.08,0)];pt=[A(x[0],max(x[1],.12),x[2]) for x in pt];bare.append(only(nm+q,tube(pt,lambda t:.115*(1-.25*t)*(1+.12*np.cos(t*14)),lambda u,v,p:one('#a5796d',u)*(.72+.28*np.abs(np.sin(v*16)))[:,None],7,9)))
            bare.append(only(nm+q,tube([pt[-1],pt[-1]+d*.13+A(0,.02,0),pt[-1]+d*.26+A(0,-.06,0)],lambda t:.06*(1-.85*t),lambda u,v,p:one('#cdbfae',u),5,4)))
    for i in range(16): p=A(s*(.62+.05*(i%4)),4.2-.13*(i%4)+.02*i,-11.6+.24*(i//4));l=(3.6-.45*(i//4))*R.uniform(.8,1.15);d=unit(A(s,.28-.17*(i%4)+R.normal(0,.05),-.25+.28*(i//4)));wh.append(only('Head',tube([p,p+d*l*.5+A(0,.05*l,0),p+d*l+A(0,-.08*l,.1*l)],lambda t:.017*(1-.8*t),lambda u,v,q:mix(one('#2a221c',u),one('#b8ad9c',u),v),3,5)))
    bare.append(only('Jaw',tube([(.09*s,3.6,-10.7),(.08*s,3.85,-11.0),(.07*s,4.02,-11.05)],lambda t:.07*(1-.5*t),lambda u,v,p:one('#c99a4e',u),5,4)));bare.append(only('Head',tube([(.09*s,4.1,-11.75),(.09*s,3.85,-11.85),(.08*s,3.62,-11.7)],lambda t:.08*(1-.5*t),lambda u,v,p:one('#c08f45',u),5,4)))
bare.append(only('Head',sheet(lambda u,v:np.c_[np.cos(u*6.2832)*.27*np.sin(v*1.7),4.40+np.sin(u*6.2832)*.22*np.sin(v*1.7),-12.18-.32*np.cos(v*1.7)],18,8,lambda u,v,p:mix(one('#8f6158',u),one('#40211d',u),np.exp(-(((np.abs(p[:,0])-.19)/.08)**2+((p[:,1]-4.36)/.08)**2))))))
ey=[only('Head',sheet(lambda u,v,s=s:np.c_[s*np.cos(v*2.2)*.40,np.sin(u*6.2832)*np.sin(v*2.2)*.40,np.cos(u*6.2832)*np.sin(v*2.2)*.40]+EY*A(s,1,1),20,12,lambda u,v,p:one('#080504',u),flip=s<0)) for s in(1,-1)]
J_=lambda *q:(lambda r:(r.__setitem__('W',np.concatenate([x['W'] for x in q])),r)[1])(join(*q))
parts=split(sk,'skin','Hair')+split(ct,'coat','Hair')+split(J_(*wh),'whisker','Hair')+split(J_(*bare),'bare','Skin')+split(J_(*ey),'eyes','Eyes')
save(OUT,parts,J,PAR,S);json.dump({k:[PAR[k] or '',*[round(float(x)*S,5) for x in J[k]]] for k in J},open('build/rat_skel.json','w'))
