#!/usr/bin/env python3
"""python3 tools/folk_trade.py [who ...] : what working people wear. Eight of them had one and the same modern field jacket with four patch pockets (sent back 2 Jan). Some go in shirtsleeves with a waistcoat and a neckcloth (Front's tools/tailor.py), some in a town coat with lapels.
Works on FINISHED bodies: run after tools/folk_smile.py pack and tools/folk_kin.py, before folk_bones and folk_far. One who has changed already is left alone. Nothing downloaded, no pictures. Owner: characters."""
import lzma,os,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_kin import Body
from folk_cloth import full
have=lambda w:Body(lzma.open(f'assets/people/{w}.glb.xz').read())
# shirtsleeves: colours of waistcoat, its edge, neckcloth, shirt; belt; how far down it goes
SLEEVES=dict(ned=dict(body='#5d4a33',edge='#241a10',neck='#8a3b2c',shirt='#c2b494',hem=-.34),walter=dict(body='#4c5058',edge='#1f2226',neck='#6e3a2a',shirt='#d4c9b0',hem=.02,cutaway=False),tobias=dict(body='#37455c',edge='#161d28',neck='#c9a24a',shirt='#cfc4aa',hem=-.36),
    nib=dict(body='#4b3a2c',edge='#1d140d',neck='#c2b494',shirt='#b3a68a',hem=-.28),pip=dict(body='#8a5a33',edge='#3b2413',neck='#cdbb9a',shirt='#cdbb9a',hem=-.26))
COATS=dict(silas=('#6b5a3e',1.0),fitch=('#7a5a30',1.25),rafe=('#47542f',1.4)) # colour, how long
def lay(b,o,start,top=None): # a piece of o's, moved onto b's bones, each corner with the bones it hangs from
    for n,m in list(o.M.items()):
        if not n.startswith(start): continue
        m={k:(v.copy() if isinstance(v,np.ndarray) else v) for k,v in m.items()}
        if top: # one of the parts that are not sewn together
            from scipy.sparse import coo_matrix;from scipy.sparse.csgraph import connected_components as cc
            u,k=np.unique(m['POSITION'].round(4),axis=0,return_inverse=True);k=k.ravel();T=m['I'].reshape(-1,3).astype(int);t=k[T];_,l=cc(coo_matrix((np.ones(2*len(t)),(np.r_[t[:,0],t[:,1]],np.r_[t[:,1],t[:,2]])),(len(u),)*2),False)
            low={i for i in np.unique(l) if u[l==i][:,1].min()<o.B['Hips'][1]-1.2};T=T[~np.isin(l[t[:,0]],list(low))];q=np.unique(T);r=np.zeros(len(k),int);r[q]=np.arange(len(q))
            for a in m:
                if isinstance(m[a],np.ndarray) and a!='I': m[a]=m[a][q]
            m['I']=r[T].ravel().astype(np.uint32)
        W=full(m,len(o.names));A=np.stack([o.B[x] for x in o.names]);Z=np.stack([b.B[x] if x in b.B else o.B[x] for x in o.names]);s=(b.B['Neck'][1]-b.B['Hips'][1])/(o.B['Neck'][1]-o.B['Hips'][1]);wd=abs(b.B['UpperArmR'][0]/o.B['UpperArmR'][0]);k=np.array([wd,s,(s+wd)/2])
        P=m['POSITION'].astype(float);m['POSITION']=sum(W[:,i:i+1]*((P-A[i])*k+Z[i]) for i in range(len(A)) if W[:,i].any()).astype(np.float32);ix=np.array([b.names.index(x) for x in o.names]);m['JOINTS_0']=ix[m['JOINTS_0'].astype(int)].astype(m['JOINTS_0'].dtype);b.M[n]=m
def sleeve(b,band='#2a1c12'): # the loose shirt had a short sleeve over a long one and looked like today's. The short one is gathered into the long one, and a sleeve garter sits on the seam, as people wore them at work
    from folk_kin import ss
    n=next(n for n in b.M if n.startswith('tunic'));m=b.M[n];P=m['POSITION'].astype(float);F=full(m,len(b.names));L=[]
    for s in 'RL':
        U,E=b.B['UpperArm'+s],b.B['LowerArm'+s];arm=F[:,[b.names.index(x+s) for x in('UpperArm','LowerArm')]].sum(1)>.5;h=U[1]-E[1];y0=E[1]+.20*h;y=P[:,1];c=E+(U-E)*((y-E[1])/h)[:,None]
        ring=lambda Y,w:(lambda q:np.median(P[q],0)-(E+(U-E)*((Y-E[1])/h)))(arm&(np.abs(y-Y)<w));c=c+(ring(y0-.18*h,.10)*[1,0,1]) # the middle of the sleeve, not of the bone
        dx,dz=P[:,0]-c[:,0],P[:,2]-c[:,2];r=np.hypot(dx,dz);lo=np.percentile(r[arm&(np.abs(y-y0+.20*h)<.09*h)],80);hi=np.percentile(r[arm&(np.abs(y-y0-.62*h)<.08*h)],85)
        most=np.where(y<y0,lo+.01,lo+(hi-lo)*ss(y0,y0+.62*h,y))-.022*np.exp(-((y-y0)/(.07*h))**2);k=arm*ss(y0-.24*h,y0-.10*h,y)*ss(y0+.62*h,y0+.45*h,y);f=1+k*(np.minimum(1,most/np.maximum(r,1e-6))-1);P[:,0]=c[:,0]+dx*f;P[:,2]=c[:,2]+dz*f
        cc=E+(U-E)*((y0-E[1])/h)+ring(y0-.18*h,.10)*0+(c[np.argmin(np.abs(y-y0)+~arm*9)]-(E+(U-E)*((y[np.argmin(np.abs(y-y0)+~arm*9)]-E[1])/h)));a=np.linspace(0,2*np.pi,23);R=lo-.006;L.append((np.stack([cc[0]+R*np.sin(a),y0+0*a,cc[2]+R*np.cos(a)],1),np.full(23,.013),.8))
    m['POSITION']=P.astype(np.float32);return L
def garters(b,L,colour):
    import tailor
    m=b.M['tunic_Linen'];Q=m['POSITION'].astype(float);F=full(m,len(b.names))
    for s,x in zip('RL',L): # a flat band lying on the sleeve as it is, all the way round
        y0=x[0][0,1];arm=F[:,[b.names.index(j+s) for j in('UpperArm','LowerArm')]].sum(1)>.5;K=24;A=np.arange(K)*2*np.pi/K;R=[];ys=(-.045,.045)
        q=Q[arm&(np.abs(Q[:,1]-y0)<.11)];c=(q.max(0)+q.min(0))/2
        for dy in ys:
            q=Q[arm&(np.abs(Q[:,1]-y0-dy)<.085)];th=np.arctan2(q[:,0]-c[0],q[:,2]-c[2]);r=np.hypot(q[:,0]-c[0],q[:,2]-c[2]);v=np.array([np.percentile(r[h],85) if (h:=np.abs(np.angle(np.exp(1j*(th-a))))<.38).any() else np.median(r) for a in A])
            for _ in range(3): v=(np.roll(v,1)+2*v+np.roll(v,-1))/4
            R.append(v)
        P=[];I=[]
        for dy,w,o in((ys[0],0,-.02),(ys[0],0,.014),(ys[1],1,.014),(ys[1],1,-.02)): P+=[[c[0]+(R[w][k]+o)*np.sin(a),y0+dy,c[2]+(R[w][k]+o)*np.cos(a)] for k,a in enumerate(A)]
        for i in range(3):
            for k in range(K): p,q_,r_,e=i*K+k,i*K+(k+1)%K,(i+1)*K+k,(i+1)*K+(k+1)%K;I+=[[p,q_,r_],[q_,e,r_]]
        P=np.array(P);tailor.join(b,'band'+s.lower()+'_Felt','tunic_Linen',[(P,tailor.facing(P,np.array(I),c),1)],colour,'UpperArm'+s)
def room(b,name,over,gap=.02,most=.10): # what hangs over it (apron, scarf) keeps its distance from the new cloth
    from folk_cloth import near
    from folk_lean import u8
    S=b.M[name]['POSITION'].astype(float);N=b.M[name]['NORMAL'][:,:3].astype(float)/u8(b.M[name]['NORMAL'])
    for n in [n for n in b.M if n.startswith(over)]:
        from scipy.spatial import cKDTree
        P0=b.M[n]['POSITION'].astype(float);u,k=np.unique(P0.round(4),axis=0,return_inverse=True);k=k.ravel();i,d=near(u,S,6);N1=N[i].mean(1);h=((u-S[i].mean(1))*N1).sum(1);v=N1*(np.where(d[:,0]<.22+most,np.clip(gap-h,0,most),0))[:,None]
        for r in(.16,.10,.10): # the cloth moves as cloth, not thread by thread (that tore it)
            dd,j=cKDTree(u).query(u,k=40);w=np.exp(-(dd/r)**2);w/=w.sum(1,keepdims=True);v=(v[j]*w[...,None]).sum(1)
        b.M[n]['POSITION']=(u+v*1.5)[k].astype(np.float32)
def dress(who):
    import tailor
    b=have(who)
    if 'waist_Tweed' not in b.M or 'tunic_Linen' in b.M or 'trousers_Tweed' not in b.M: print(who,'has changed already');return
    if who in COATS:
        c,long_=COATS[who];o=have('osric');b.drop('waist','shirt','cuff','button');lay(b,o,'suit',True);lay(b,o,('shirt','tie','cuff','button'))
        hp=b.B['Hips'][1]
        if long_!=1: b.shape(lambda p:np.stack([p[:,0],np.where((p[:,1]<hp)&(np.abs(p[:,0])<.66),hp-(hp-p[:,1])*long_,p[:,1]),p[:,2]],1),'suit')
        b.paint('suit',c,.8);top='suit_Tweed'
    else:
        k=SLEEVES[who];b.drop('waist','shirt','cuff');lay(b,have('ben'),'tunic');L=sleeve(b);tailor.outfit(b,**k);garters(b,L,k['edge']);top='waist_Tweed'
        if any(n.startswith('scarf') for n in b.M): b.drop('tie') # not a neckcloth and a scarf: the knot came through the wool
        from folk_cloth import cover
        for n in [n for n in b.M if n.endswith('_Skin') and not n.startswith('fine')]: cover(b,b.M[n],b.M['tunic_Linen'],.14,.05,lambda P:(P[:,1]<b.B['Neck'][1]-.30)|((P[:,2]>0)&(P[:,1]<b.B['Neck'][1]-.16))) # no skin through the linen
    room(b,top,'scarf',.035);room(b,top,'apron',.02,.06);g=b.bytes()
    with lzma.open(f'assets/people/{who}.glb.xz','wb',preset=9) as q:q.write(g)
    print(who,sum(len(m['I'])//3 for m in b.M.values()),'triangles',len(g)//1024,'KB')
if __name__=='__main__':
    for w in sys.argv[1:] or [*SLEEVES,*COATS]: dress(w)
