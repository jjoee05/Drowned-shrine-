"""python3 tools/demo/gaitcheck.py [id ...]: does the walk hold? feet that are down stay where they are, knees and hips keep to human angles, nothing jumps at the start or the stop. Owner: people chat."""
import sys,json,numpy as np;sys.path.insert(0,'tools/demo');from frames import *
for i in sys.argv[1:] or ['ned','avery','wat','bess','sim']:
    for sp in (2.6,4.5,5.6):
        S=skel(i);dt=1/60;T=np.arange(0.2,6.6,dt);F=frames(i,'walk',','.join('%.4f'%t for t in T),json.dumps(dict(Speed=sp,Stop=4.6)))
        # the way travelled, as tools/pose does it
        now=go=0;t=0;G=[]
        while len(G)<len(T):
            now+=((0 if t>4.6 else sp)-now)*min(1,dt*6);go+=now*dt
            if t>=T[len(G)]-1e-6: G.append(go)
            t+=dt
        G=np.array(G);P=lambda b:np.array([f[b][:3] for f in F])+np.c_[0*G,0*G,-G];R=lambda b:np.array([np.array(f[b][3:]).reshape(3,3) for f in F])
        ball=S['FootR'][3]-S['ToeR'][3];ank=S['FootR'][2];slip=[];knee=[];rep=''
        for s in 'RL':
            a=P('Foot'+s);r=R('Foot'+s);b=a+(r@np.array([0,-ank,-ball]));h=a+(r@np.array([0,-ank,.085*(S['ThighR'][2]-ank)]))
            d=(b[1:]-b[:-1])[:,[0,2]];on=(np.maximum(b[1:,1],b[:-1,1])<.012);slip.append(np.linalg.norm(d,axis=1)[on].sum()/max(1,on.sum())/dt)
            k=P('Shin'+s);th=P('Thigh'+s);u=(k-th);w=(a-k);knee.append(np.degrees(np.arccos(np.clip((u*w).sum(1)/np.linalg.norm(u,axis=1)/np.linalg.norm(w,axis=1),-1,1))));rep+=f' sole {min(b[:,1].min(),h[:,1].min()):+.2f}'
        m=(T>2)&(T<4.4);kn=np.array(knee);jump=max((np.linalg.norm(np.diff(P(b),axis=0),axis=1).max()/dt,b) for b in ('Head','HandR','HandL','FootR','FootL'));y=P('Hips')[m,1]
        hs=P('FootR')[:,2]-P('Hips')[:,2];print(f"{i:6} {sp} slip {max(slip):.2f} studs/s  knee {kn[:,m].min():.0f}..{kn[:,m].max():.0f} deg  hips rise {np.ptp(y):.2f}{rep}  fastest {jump[1]} {jump[0]:.1f}")
