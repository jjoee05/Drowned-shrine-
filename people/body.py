"""Real people. A MakeHuman body (CC0, makehumancommunity/mpfb2) shaped by face and body targets, posed with the arms down, on OUR skeleton's bone names, so that src/client/Anim/_human.luau drives it.
body(spec) -> dict(v, faces, uv, fuv, groups, joints, W) in studs, y up, facing -Z, right hand at +X. Owner: home lead."""
import numpy as np, json, gzip, os
D=os.environ.get('MPFB','/tmp/mh/mpfb2/src/mpfb/data')
_base=None
def base():
    global _base
    if _base: return _base
    v=[];vt=[];f=[];ft=[];g=[];cur=None
    for l in open(D+'/3dobjs/base.obj'):
        p=l.split()
        if not p: continue
        if p[0]=='v': v.append([float(x) for x in p[1:4]])
        elif p[0]=='vt': vt.append([float(x) for x in p[1:3]])
        elif p[0]=='g': cur=p[1]
        elif p[0]=='f':
            a=[q.split('/') for q in p[1:]]
            f.append([int(q[0])-1 for q in a]);ft.append([int(q[1])-1 if len(q)>1 and q[1] else 0 for q in a]);g.append(cur)
    _base=(np.array(v),np.array(vt),f,ft,g);return _base
def target(v,path,w):
    if abs(w)<1e-4: return
    p=f'{D}/targets/{path}.target.gz'
    if not os.path.exists(p): print('no target',path);return
    for l in gzip.open(p,'rt'):
        if l[0]=='#': continue
        q=l.split()
        if len(q)==4: v[int(q[0])]+=w*np.array([float(x) for x in q[1:]])
def blend(x,names): # x 0..1 over a list of stops -> weights
    x=min(max(x,0),1)*(len(names)-1);i=min(int(x),len(names)-2);k=x-i
    return {names[i]:1-k,names[i+1]:k}
MAP={'Root':'Hips','pelvis':'Hips','spine_01':'Hips','spine_02':'Chest','spine_03':'Chest','neck_01':'Neck','head':'Head'}
for s,S in (('l','L'),('r','R')):
    MAP.update({f'clavicle_{s}':'Chest',f'upperarm_{s}':'UpperArm'+S,f'lowerarm_{s}':'LowerArm'+S,f'hand_{s}':'Hand'+S,f'thigh_{s}':'Thigh'+S,f'calf_{s}':'Shin'+S,f'foot_{s}':'Foot'+S,f'ball_{s}':'Foot'+S})
    for n in ('01','02','03'):
        MAP[f'thumb_{n}_{s}']='Hand'+S
        for q in ('index','middle','ring','pinky'): MAP[f'{q}_{n}_{s}']='Fingers'+S
def rot(a,b): # rotation taking direction a to b
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b);c=np.cross(a,b);d=a@b
    K=np.array([[0,-c[2],c[1]],[c[2],0,-c[0]],[-c[1],c[0],0]]);return np.eye(3)+K+K@K/(1+d)
def turn(ax,a):
    ax=ax/np.linalg.norm(ax);K=np.array([[0,-ax[2],ax[1]],[ax[2],0,-ax[0]],[-ax[1],ax[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def relax(v,J,curl):
    """a hand at rest: fingers together and softly curled, more towards the little finger, thumb lying along the index"""
    w=json.load(open(D+'/rigs/standard/weights.game_engine.json'))['weights'];out=v.copy();mv=np.zeros_like(v)
    for s in 'lr':
        P={(i,k):J(f'{s}-finger-{i}-{k}') for i in range(1,6) for k in range(1,5)};mid=P[3,4]-P[3,1];mid/=np.linalg.norm(mid)
        wide=P[5,1]-P[2,1];wide-=mid*(wide@mid);wide/=np.linalg.norm(wide);palm=np.cross(wide,mid);palm*=-np.sign(palm[1])
        for i,q in ((1,'thumb'),(2,'index'),(3,'middle'),(4,'ring'),(5,'pinky')):
            d=P[i,4]-P[i,1];d/=np.linalg.norm(d)
            if i==1: want=mid*.93-wide*.20+palm*.32;S=rot(d,d*.25+.75*want);bend=(0,.10,.22)
            else: S=rot(d,d*.2+.8*mid+wide*(-.02,0,.02,.05)[i-2]);bend=[(.20,.30,.18),(.27,.38,.22),(.33,.44,.26),(.36,.46,.28)][i-2]
            ax=np.cross(mid,palm);R=np.eye(3);p=P[i,1].copy()
            for k in (1,2,3):
                R=(S if k==1 else np.eye(3))@R;R=turn(ax,bend[k-1]*curl)@R
                for a,x in w.get(f'{q}_0{k}_{s}',[]): mv[a]+=x*((v[a]-P[i,k])@R.T+p-v[a])
                p=p+R@(P[i,k+1]-P[i,k])
    return out+mv
def body(spec):
    v0,vt,f,ft,g=base();v=v0.copy()
    gen='male' if spec.get('male',True) else 'female'
    ages=blend(spec.get('age',.6),['young','old']);mus=blend(spec.get('muscle',.5),['minmuscle','averagemuscle','maxmuscle']);wei=blend(spec.get('weight',.5),['minweight','averageweight','maxweight'])
    h=spec.get('height',.5)
    for race,rw in spec.get('race',{'caucasian':1}).items():
        for a,aw in ages.items(): target(v,f'macrodetails/{race}-{gen}-{a}',rw*aw)
    for a,aw in ages.items():
        for m,mw in mus.items():
            for w,ww in wei.items():
                k=aw*mw*ww
                if k<1e-3: continue
                target(v,f'macrodetails/universal-{gen}-{a}-{m}-{w}',k)
                if h!=.5: target(v,f'macrodetails/height/{gen}-{a}-{m}-{w}-'+('maxheight' if h>.5 else 'minheight'),k*abs(h-.5)*2)
    for t,w in spec.get('targets',{}).items():
        d,n=t.split('/')
        if n.startswith('*'): target(v,f'{d}/l{n[1:]}',w);target(v,f'{d}/r{n[1:]}',w)
        else: target(v,t,w)
    raw=v.copy();v=v*np.array([-1,1,-1]) # face -Z
    G={}
    for i,q in enumerate(g): G.setdefault(q,set()).update(f[i])
    J=lambda n: v[sorted(G['joint-'+n])].mean(0)
    # weights: body from the game rig, face from the full rig
    n=len(v);W={}
    for b,l in json.load(open(D+'/rigs/standard/weights.game_engine.json'))['weights'].items():
        if b not in MAP: continue
        a=W.setdefault(MAP[b],np.zeros(n))
        for i,x in l: a[i]+=x
    full=json.load(open(D+'/rigs/standard/weights.default.json'))['weights']
    def part(name,src,k=1):
        a=np.zeros(n)
        for s in src:
            for i,x in full.get(s,[]): a[i]+=x*k
        W[name]=np.minimum(a,1)
    part('Jaw',['jaw','special04','oris02','oris01','oris06.L','oris06.R','tongue00','tongue01','tongue02','tongue03','tongue04','tongue05.L','tongue05.R','tongue06.L','tongue06.R','tongue07.L','tongue07.R'])
    for s,S in (('.L','L'),('.R','R')): 
        part('Lid'+S,['orbicularis03'+s]);part('Brow'+S,['oculi01'+s,'oculi02'+s],.8);part('Mouth'+S,['oris03'+s,'oris04'+s,'risorius03'+s,'risorius02'+s],.5)
    face=[k for k in W if k[:3] in('Jaw','Lid','Bro','Mou')]
    tot=sum(W[k] for k in face);over=np.maximum(tot,1)
    for k in face: W[k]/=over
    rest=1-np.minimum(tot,1);bod=[k for k in W if k not in face];s=sum(W[k] for k in bod);s[s==0]=1
    for k in bod: W[k]=W[k]/s*rest
    for s,S in (('l','L'),('r','R')): # eyeballs follow their own bone
        i=sorted(G[f'helper-{s}-eye'])
        for k in W: W[k][i]=0
        W.setdefault('Eye'+S,np.zeros(n))[i]=1
    for q,b in (('helper-upper-teeth','Head'),('helper-lower-teeth','Jaw'),('helper-tongue','Jaw')):
        i=sorted(G[q])
        for k in W: W[k][i]=0
        W[b][i]=1
    # arms down, legs straight: turn each limb about its joint
    jn={}
    for s,S,x in (('l','L',-1),('r','R',1)):
        jn['UpperArm'+S],jn['LowerArm'+S],jn['Hand'+S]=J(f'{s}-shoulder'),J(f'{s}-elbow'),J(f'{s}-hand')
        jn['Fingers'+S]=J(f'{s}-finger-3-1');jn['Tip'+S]=J(f'{s}-finger-3-4')
        jn['Thigh'+S],jn['Shin'+S],jn['Foot'+S]=J(f'{s}-upper-leg'),J(f'{s}-knee'),J(f'{s}-ankle')
        jn['Eye'+S]=J(f'{s}-eye')
    jn['Hips']=J('pelvis');jn['Chest']=J('spine-2') if 'joint-spine-2' in G else (J('pelvis')*.45+J('neck')*.55);jn['Neck']=J('neck');jn['Head']=J('head');jn['Jaw']=J('jaw')
    v=relax(v,J,spec.get('curl',1.0))
    out=np.zeros_like(v);acc=np.zeros(n);T={}
    for S,x in (('L',-1),('R',1)):
        down=np.array([.10*x,-1,0]);chain=['UpperArm'+S,'LowerArm'+S,'Hand'+S,'Fingers'+S];R=np.eye(3);p=jn[chain[0]].copy();old=p.copy()
        for i,b in enumerate(chain):
            nxt=jn[chain[i+1]] if i<3 else jn['Tip'+S]
            d=nxt-jn[b];want=np.array([.10*x,-1,-.10]) if i in(1,) else (np.array([.02*x,-1,-.08]) if i>=2 else down)
            Rb=rot(d,want)
            if i>=1: # keep the palm facing the thigh
                Rb=rot(R@d,want)@R
            R=Rb;T[b]=(R,jn[b],p.copy());p=p+R@d
        lp=jn['Thigh'+S].copy();R=np.eye(3)
        for i,b in enumerate(['Thigh'+S,'Shin'+S]):
            nxt=jn[['Shin'+S,'Foot'+S][i]];d=nxt-jn[b];Rb=rot(d,np.array([.03*x,-1,0]));T[b]=(Rb,jn[b],lp.copy());lp=lp+Rb@d
        T['Foot'+S]=(np.eye(3),jn['Foot'+S],lp)
    new={}
    for k,w in W.items():
        if k in T: R,o,p=T[k];q=(v-o)@R.T+p
        else: q=v
        out+=q*w[:,None];acc+=w
    out[acc==0]=v[acc==0];acc[acc==0]=1;v2=out/acc[:,None]
    for k,o in jn.items(): new[k]=T[k][2] if k in T else o
    sc=spec.get('studs',5.65)/(v2[sorted(G['body'])][:,1].max()-v2[sorted(G['body'])][:,1].min())
    o=np.array([0,v2[sorted(G['body'])][:,1].min(),new['Hips'][2]])
    return dict(v=(v2-o)*sc,faces=f,uv=vt,fuv=ft,g=g,G=G,joints={k:(p-o)*sc for k,p in new.items()},W=W,scale=sc,raw=raw,T=T,o=o)
