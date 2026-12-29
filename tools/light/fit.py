# Fits the game's lamps to a real light simulation of the same room (scene.py). Owner: third chat.
#   python3 tools/light/fit.py Shop3 [Shop4 ...]   build the map first, then this, then the map again. Writes art/light/<Map>.json, read by world/lib/shop_light.luau
# For each room: points all over what a player can see; what light truly falls on each (path traced: lamps, fire, sky, every bounce); then lamps as Roblox has them, brightness * (1 - d / range)^2 * cosine: the room's
# own lamps (with shadows) keep their place and get the range, brightness and colour that fit best, and a few soft lamps without shadows are placed wherever the bounced light needs them. What is left over goes into the tint of each part.
import sys,json,os,time;sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from scene import *
import drjit as dr
from scipy.optimize import nnls
EV,WB=float(os.environ.get('EV',8)),np.array([.76,1,1.62]) # the eye opens in a dim room, and calls lamplight nearly white
AMB=hexl('151a27')*1.0;UP=13.8;LOW=-12.9
def rooms(step):
    r=[('front',-14.5,14.5,0,13.2,1,24.2)]
    if step>=2:r.append(('work',-14.5,14.5,0,15,24.6,45.8))
    if step>=3:r.append(('hall',15.3,43.6,0,43 if step>=6 else 14.6,3.2,45.8))
    if step>=4:r+=[('vault',-14.5,-.3,LOW,LOW+11.6,6.8,24.4),('well',.8,14.5,LOW,-.7,11.8,24.4)]
    if step>=5:r.append(('up',-14.5,14.5,UP,UP+9.4,-1.2,24.4))
    return r
F=lambda a:mi.Float(np.asarray(a,np.float32).ravel())
P3=lambda a:mi.Point3f(F(a[:,0]),F(a[:,1]),F(a[:,2]));V3=lambda a:mi.Vector3f(F(a[:,0]),F(a[:,1]),F(a[:,2]))
def clear(s,p,q): # nothing between p and q
    d=q-p;L=np.linalg.norm(d,axis=1);r=mi.Ray3f(P3(p),V3(d/L[:,None]));r.maxt=F(np.maximum(L-.62,.01));return ~np.array(s.ray_test(r))
def cosdir(n,R):
    u,v=R.random(len(n)),R.random(len(n));r=np.sqrt(u);f=2*np.pi*v;a=np.where(np.abs(n[:,:1])>.8,[[0,1,0]],[[1,0,0]]);t=np.cross(n,a);t/=np.linalg.norm(t,axis=1)[:,None];b=np.cross(n,t);return t*(r*np.cos(f))[:,None]+b*(r*np.sin(f))[:,None]+n*np.sqrt(1-u)[:,None]
def shoot(s,it,r,n,sd):
    sm=mi.load_dict({'type':'independent'});sm.seed(sd,n);q=it.sample(s,sm,r);c=q[0];return c[0] if isinstance(c,(tuple,list)) else c
def truth(s,src,P,N,spp=192,seed=1): # what a white thing there would send back
    R=np.random.default_rng(seed);E=np.zeros((len(P),3));it=mi.load_dict({'type':'path','max_depth':7,'hide_emitters':True});K=64
    for k in range(spp//K):
        p=np.repeat(P,K,0);n=np.repeat(N,K,0);d=cosdir(n,R);r=mi.Ray3f(P3(p+n*.02),V3(d));c=shoot(s,it,r,len(p),seed*100+k);miss=~np.array(s.ray_test(mi.Ray3f(P3(p+n*.02),V3(d))));c=np.stack([np.array(c.x),np.array(c.y),np.array(c.z)],1);c=np.minimum(np.nan_to_num(c),.6)
        c[miss]=0;E+=c.reshape(len(P),K,3).mean(1)/(spp//K)
        E+=(miss.reshape(len(P),K).mean(1)[:,None]*SKY*.045)/(spp//K)
    for c,k,b in src: # straight from each flame, with a soft edge
        r0=.45 if k=='fire' else .16;I={'fire':46,'oil':34,'wax':7}[k];col=FIRE if k=='fire' else FLAME;col=col/col.max();S=6;v=np.zeros(len(P));c=np.array(c)
        d=c-P;L=np.linalg.norm(d,axis=1);cs=np.maximum(0,(d*N).sum(1)/L)
        for i in range(S):
            g=R.normal(size=(len(P),3));g/=np.linalg.norm(g,axis=1)[:,None];q=c+g*r0*1.2;w=q-P;l=np.linalg.norm(w,axis=1);rr=mi.Ray3f(P3(P+N*.02),V3(w/l[:,None]));rr.maxt=F(np.maximum(l-r0*2.6,.01));v+=(~np.array(s.ray_test(rr)))/S
        E+=(np.minimum(I/np.maximum(L,.5)**2,40)*cs*v/np.pi)[:,None]*col
    return E*EV*WB
def run(name):
    t0=time.time();step=int(name[-1]);out={'lamps':[],'wax':[],'fill':[],'tint':{}}
    for room,x0,x1,y0,y1,z0,z1 in rooms(step):
        s,d,src=build(name,box=(x0,x1,y0,y1,z0,z1),seen=False);lo,hi=np.array([x0,y0,z0]),np.array([x1,y1,z1]);R=np.random.default_rng(3)
        if not src: continue
        eye=lo+(hi-lo)*R.random((400,3))*[1,0,1]+[0,5,0];
        if room=='hall' and step==6: eye[:,1]=R.choice([5,18.8,32],400)
        si=s.ray_intersect(mi.Ray3f(P3(eye),V3(np.tile([0,-1.,0],(400,1)))));dn=np.array(si.t);eye=eye[(dn>3.5)&(dn<9)] # stand on a floor, not in a wardrobe
        n=26000;o=eye[R.integers(0,len(eye),n)];g=R.normal(size=(n,3));g/=np.linalg.norm(g,axis=1)[:,None];si=s.ray_intersect(mi.Ray3f(P3(o),V3(g)));ok=np.array(si.is_valid());
        P=np.stack([np.array(si.p.x),np.array(si.p.y),np.array(si.p.z)],1);N=np.stack([np.array(si.n.x),np.array(si.n.y),np.array(si.n.z)],1);N*=np.where((N*g).sum(1)>0,-1,1)[:,None]
        ok&=((P>lo-.6)&(P<hi+.6)).all(1);P,N=P[ok],N[ok]
        for c,_,_ in src: k=np.linalg.norm(P-np.array(c),axis=1)>.9;P,N=P[k],N[k]
        P,N=P[:5200],N[:5200];T=truth(s,src,P,N)
        lamp=[l for l in d['lights'] if l['kind']=='PointLight' and l['r']>3 and not l.get('fl') and all(lo[i]-.5<l['p'][i]<hi[i]+.5 for i in range(3))]
        def col(c,r,vis=None):
            dd=np.array(c)-P;L=np.linalg.norm(dd,axis=1);v=np.maximum(0,1-L/r)**2*np.maximum(0,(dd*N).sum(1)/np.maximum(L,.05));return v if vis is None else v*vis
        A=[];info=[]
        for i,l in enumerate(lamp):
            c=np.array(l['p']);vis=clear(s,P+N*.05,np.tile(c,(len(P),1))).astype(float)
            for r in(14,20,28,40): A.append(col(c,r,vis));info.append(('lamp',i,r))
        fl=[np.array(p['c'][:3]) for p in d['parts'] if (p.get('e')or'').endswith('__flame') and all(lo[i]-.5<p['c'][i]<hi[i]+.5 for i in range(3))];wax=[] # every group of candles is a lamp of its own
        for f in fl:
            if any(np.linalg.norm(f-np.array(l['p']))<2.5 for l in lamp): continue
            q=next((g for g in wax if np.linalg.norm(np.mean(g,0)-f)<4.2),None)
            if q is None: wax.append([f])
            else: q.append(f)
        for g in wax:
            c=np.mean(g,0)+[0,.45,0];lamp.append({'p':[round(float(v),2) for v in c],'wax':len(g)});i=len(lamp)-1;vis=clear(s,P+N*.05,np.tile(c,(len(P),1))).astype(float)
            for r in(9,13,18,26): A.append(col(c,r,vis));info.append(('lamp',i,r))
        nl=len(A);G=lambda a,b,st:np.linspace(a,b,max(2,int(round((b-a)/st))+1))
        for x in G(x0+2.5,x1-2.5,6):
            for y in G(y0+1.2,min(y1-1.2,y0+40),4.5 if y1-y0<16 else 7):
                for z in G(z0+2.5,z1-2.5,6):
                    if np.sort(np.linalg.norm(P-np.array([x,y,z]),axis=1))[3]<2.4: continue # not up against a shelf
                    for r in(14,20,28,40,60): A.append(col([x,y,z],r));info.append(('fill',[float(x),float(y),float(z)],r))
        A=np.stack(A,1);base=np.tile(AMB,(len(P),1))
        for f in[p['c'][:3] for p in d['parts'] if (p.get('e')or'').endswith('__flame')]: # the small lamp client/Flames puts at every wick
            if np.linalg.norm(P-np.array(f),axis=1).min()<4.5: base+=1.0*col(f,4.5)[:,None]*hexl('ffa35c')
        W=1/(T.mean(1)+.12)**.8;Y=np.maximum(T-base,0)*W[:,None];AW=A*W[:,None]
        def solve(ix):
            X=np.stack([nnls(AW[:,ix],Y[:,k])[0] for k in range(3)]);return X,((AW[:,ix]@X.T-Y)**2).sum()
        ch=[]
        for i in range(len(lamp)): # each lamp picks its reach, best first
            opt=[j for j in range(nl) if info[j][1]==i];ch.append(min(opt,key=lambda j:solve(ch+[j])[1]) if i<9 else opt[1])
        nf=7 if room in('hall',) else 5
        for _ in range(nf):
            X,e=solve(ch);Rr=Y-AW[:,ch]@X.T;sc=(np.maximum(AW[:,nl:].T@Rr,0)**2).sum(1)/(AW[:,nl:]**2).sum(0).clip(1e-6);top=np.argsort(-sc)[:14]+nl
            j=min((j for j in top if j not in ch),key=lambda j:solve(ch+[j])[1]);ch.append(int(j))
            for a in range(len(lamp)): # and may think again
                opt=[q for q in range(nl) if info[q][1]==info[ch[a]][1]]
                if len(lamp)<9: ch[a]=min(opt,key=lambda q:solve(ch[:a]+[q]+ch[a+1:])[1])
        for a in range(len(lamp)): # nothing so strong that it burns a hole beside itself: rather a longer reach
            while solve(ch)[0][:,a].max()>5.5 and info[ch[a]][2]<(18 if 'wax' in lamp[a] else 28): ch[a]+=1
        for q in range(len(lamp),len(ch)): # bounced light is weak and wide
            while solve(ch)[0][:,q].max()>1.1 and info[ch[q]][2]<60 and info[ch[q]+1][1]==info[ch[q]][1]: ch[q]+=1
        X,e=solve(ch);X=np.minimum(X,7);X[:,len(lamp):]=np.minimum(X[:,len(lamp):],1.6);fit=base+A[:,ch]@X.T;lum=np.array([.21,.72,.07]);err=np.abs(np.log2((fit@lum+.02)/(T@lum+.02)))
        print(name,room,'points',len(P),'lamps',len(lamp),'true mean %.2f'%(T@lum).mean(),'fit %.2f'%(fit@lum).mean(),'typical miss %.2f stops'%np.median(err),'%ds'%(time.time()-t0),flush=True)
        # what no lamp can give (the dark under a table, the glow over a hearth) goes into the tint of each part
        n=90000;o=eye[R.integers(0,len(eye),n)];g=R.normal(size=(n,3));g/=np.linalg.norm(g,axis=1)[:,None];si=s.ray_intersect(mi.Ray3f(P3(o),V3(g)));ok=np.array(si.is_valid());own=np.array(si.prim_index)
        P=np.stack([np.array(si.p.x),np.array(si.p.y),np.array(si.p.z)],1);N=np.stack([np.array(si.n.x),np.array(si.n.y),np.array(si.n.z)],1);N*=np.where((N*g).sum(1)>0,-1,1)[:,None];ok&=((P>lo-.6)&(P<hi+.6)).all(1)&(own<len(d['own']))
        for c,_,_ in src: ok&=np.linalg.norm(P-np.array(c),axis=1)>.9
        P,N,own=P[ok],N[ok],d['own'][own[ok]];o=np.argsort(own,kind='stable');first=np.concatenate([[0],np.where(np.diff(own[o]))[0]+1]);rank=np.arange(len(o))-np.repeat(first,np.diff(np.concatenate([first,[len(o)]])));keep=o[rank<90];P,N,own=P[keep],N[keep],own[keep]
        T2=truth(s,src,P,N,64,5)@lum;f2=np.tile(AMB,(len(P),1))
        for fl in[p['c'][:3] for p in d['parts'] if (p.get('e')or'').endswith('__flame')]:
            if np.linalg.norm(P-np.array(fl),axis=1).min()<4.5: f2=f2+col(fl,4.5)[:,None]*hexl('ffa35c')
        for q,j in enumerate(ch):
            i=info[j];c=np.array(lamp[i[1]]['p'] if i[0]=='lamp' else i[1]);f2=f2+col(c,i[2],clear(s,P+N*.05,np.tile(c,(len(P),1))) if i[0]=='lamp' else None)[:,None]*X[:,q]
        f2=f2@lum;a=np.bincount(own,T2,len(d['pk']));b=np.bincount(own,f2,len(d['pk']));m=np.bincount(own,minlength=len(d['pk']))
        for i in np.where(m>=4)[0]:
            w=m[i]/(m[i]+6);q=float(np.clip(((a[i]+.02*m[i])/(b[i]+.02*m[i]))**w,.55,1.4))
            if abs(q-1)>.04: out['tint'][d['pk'][i]]=round(q,2)
        print('   tinted',len(out['tint']),flush=True)
        for q,j in enumerate(ch):
            c=X[:,q];b=c.max()
            if b<.01: 
                if info[j][0]=='lamp': c=np.array([.05,.035,.02]);b=.05
                else: continue
            sr=lambda v:v*12.92 if v<.0031 else 1.055*v**(1/2.4)-.055;h=''.join('%02x'%int(round(255*sr(v))) for v in np.clip(c/b,0,1))
            e={'b':round(float(b),3),'r':info[j][2],'k':h}
            if info[j][0]=='lamp' and 'wax' in lamp[info[j][1]]:
                if b>.06: e['p']=lamp[info[j][1]]['p'];out.setdefault('wax',[]).append(e);print('   wax',e)
            elif info[j][0]=='lamp': e['p']=lamp[info[j][1]]['p'];out['lamps'].append(e);print('   lamp',e)
            else: e['p']=info[j][1];e['room']=room;out['fill'].append(e);print('   fill',e)
    os.makedirs(R_+'art/light',exist_ok=True);json.dump(out,open(R_+f'art/light/{name}.json','w'),indent=0)
R_=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../')
for n in sys.argv[1:]: run(n)
