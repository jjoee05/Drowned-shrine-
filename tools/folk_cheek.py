"""Cheeks. A face smiled with its mouth alone, and that is a drawn curve. CheekR and CheekL (new bones on Head) hold what lies between the lower lid and the corner of the mouth: when somebody means it, that rises and pushes the lower lid up.
How they move: client/Anim/_human.luau, "face". Used by tools/folk_lean.py. Owner: characters."""
import numpy as np
def cheeks(b):
    from folk_lean import u8
    if 'CheekR' in b.B or 'EyeR' not in b.B or 'eyes_Eyes' not in b.M or 'MouthR' not in b.names: return
    E=b.M['eyes_Eyes']['POSITION'].astype(float);heads=[n for n in b.M if n.startswith('head') and n.endswith('_Skin')]
    mz=[];ix=b.names.index('MouthR')
    for n in heads:
        m=b.M[n];W=m['WEIGHTS_0'].astype(float);W/=np.maximum(W.sum(1,keepdims=True),1e-9);mz.append(np.c_[m['POSITION'],((m['JOINTS_0']==ix)*W).sum(1)])
    mz=np.concatenate(mz);mz=mz[mz[:,3]>.7*max(mz[:,3].max(),.05)] # under a beard there are few points near the corner
    if not len(mz): return # a body whose mouth has no corners has no smile to carry
    my=mz[:,1].mean();h=next(i for i,v in enumerate(b.N) if v['name']=='Head')
    for S,s in (('R',1),('L',-1)):
        e=E[E[:,0]*s>0];x0=abs(e[:,0]).mean();y1=e[:,1].min();z0=e[:,2].min();k=x0/.093;c=np.array([s*x0*1.10,y1*.62+my*.38,z0+.01])
        i=len(b.N);b.N.append({'name':'Cheek'+S,'translation':(c-b.B['Head']).tolist()});b.N[h].setdefault('children',[]).append(i);b.par[i]=h;b.names.append('Cheek'+S);b.B['Cheek'+S]=c;j=len(b.names)-1
        for n in heads:
            m=b.M[n];P=m['POSITION'].astype(float);x=P[:,0]*s;g=(y1-my)
            w=.85*np.exp(-((x-x0*1.10)/(.050*k))**2-((P[:,1]-c[1])/(g*np.where(P[:,1]>c[1],.46,.40)))**2)*np.clip((x-x0*.30)/(x0*.35),0,1)*np.clip(1-(P[:,2]-z0-.05)/.10,0,1)*np.clip((y1+.012*k-P[:,1])/(.016*k),0,1)
            w[w<.012]=0;on=w>0
            if not on.any(): continue
            W=m['WEIGHTS_0'];J=m['JOINTS_0'];v=W[on].astype(float);v/=np.maximum(v.sum(1,keepdims=True),1e-9);F=np.zeros((on.sum(),len(b.names)));[np.add.at(F,(np.arange(len(v)),J[on][:,q]),v[:,q]) for q in range(4)]
            F*=(1-w[on])[:,None];F[:,j]+=w[on];t=np.argsort(-F,1)[:,:4];v=np.take_along_axis(F,t,1);v/=v.sum(1,keepdims=True);G=u8(W)
            if G==1: W[on]=v
            else: z=np.round(v*G).astype(int);z[:,0]+=G-z.sum(1);W[on]=z
            J[on]=t
