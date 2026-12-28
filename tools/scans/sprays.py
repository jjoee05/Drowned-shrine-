# Sprays: photographs of needles, leaves on a twig, and bracken, each cut out along its own outline, so that a crown is made of real foliage without see-through pictures (Roblox would need a baked pack for those).
# → assets/textures/wild_sprays_c|n|r.jpg and art/scans/sprays.json {name: {cell, outline [[u,v]..], tris, stem [u,v]}}. Owner: ground chat. Run after tools/scans/fetch.sh:  python3 tools/scans/sprays.py
import cv2,json,os,numpy as np,runpy,sys
sys.argv=[sys.argv[0]]
HERE=os.path.dirname(os.path.abspath(__file__))
src=open(HERE+'/sheets.py').read().split('# ── floors')[0]
exec(compile(src.replace('__file__',repr(HERE+'/sheets.py')),'sheets','exec'))
K=Sheet();meta={};rg=np.random.default_rng(9)
def tex(m,part,res='1k'):
    d=f'{S}{m}/{res}/textures/{m}_{part}_';r=lambda k:cv2.imread(f'{d}{k}_{res}.jpg').astype(np.float32)/255
    a=r('arm');return[r('diff')*(.45+.55*a[...,2:3]),r('nor_gl'),a[...,1]]
def black(c): return (c.max(2)>.11).astype(np.uint8)
def sharp(c,t=.03): # needles against a smeared background: where the picture is full of detail
    g=c@np.float32([.11,.59,.30]);e=cv2.GaussianBlur(np.abs(g-cv2.GaussianBlur(g,(0,0),2.2)),(0,0),2.6);return (e>t*.62).astype(np.uint8)
def lay(name,x,y,w,h,M,mask,stem,verts=15,grow=3,g={},cols=None):
    if cols or grow==1 or name[:3] in('fir','pin'): nl,lab,st_,_=cv2.connectedComponentsWithStats(cv2.dilate(mask,np.ones((max(3,mask.shape[1]//90),)*2,np.uint8)));mask=mask*(lab==1+st_[1:,4].argmax()).astype(np.uint8) # only this one: no corner of its neighbour
    c,n,r=[cv2.resize(a,(w,h),interpolation=cv2.INTER_AREA) for a in M];m=cv2.resize(mask,(w,h),interpolation=cv2.INTER_NEAREST)
    # what shows between the leaves: the same foliage in deep shade
    bl=cv2.GaussianBlur(c*m[...,None],(0,0),9)/(cv2.GaussianBlur(m.astype(np.float32),(0,0),9)[...,None]+.02);a=cv2.GaussianBlur(m.astype(np.float32),(0,0),.7)[...,None]
    if cols: c=ramp(c,cols)
    c=grade(c,**g)*a+np.clip(bl*.30,0,1)*(1-a)
    fl=np.tile(np.float32([1,.5,.5]),(h,w,1));K.put(x,y,w,h,c,n*a+fl*(1-a),r)
    q=cv2.morphologyEx(cv2.dilate(m,np.ones((grow,grow),np.uint8)),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(max(5,w//(22 if grow>1 else 60)),)*2));cs=cv2.findContours(q,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_NONE)[0];ct=max(cs,key=cv2.contourArea)
    e=.002;P=ct
    while len(P)>verts: e*=1.12;P=cv2.approxPolyDP(ct,e*cv2.arcLength(ct,True),True)
    P=np.clip(P[:,0].astype(float),1,[w-1,h-1])
    # ear clipping
    def area(a,b,c): return (b[0]-a[0])*(c[1]-a[1])-(b[1]-a[1])*(c[0]-a[0])
    ix=list(range(len(P)));s=sum(P[i][0]*P[(i+1)%len(P)][1]-P[(i+1)%len(P)][0]*P[i][1] for i in ix)
    if s<0: ix.reverse()
    T=[];guard=0
    while len(ix)>3 and guard<999:
        guard+=1;best=None
        for k in range(len(ix)):
            a,b,d=ix[k-1],ix[k],ix[(k+1)%len(ix)]
            if area(P[a],P[b],P[d])<=0: continue
            if any(j not in(a,b,d) and area(P[a],P[b],P[j])>=0 and area(P[b],P[d],P[j])>=0 and area(P[d],P[a],P[j])>=0 for j in ix): continue
            q=np.linalg.norm(P[a]-P[d]);best=min(best,(q,k)) if best else (q,k)
        if not best: break
        k=best[1];T.append([ix[k-1],ix[k],ix[(k+1)%len(ix)]]);ix.pop(k)
    T.append(ix);meta[name]=dict(cell=[x,y,w,h],outline=[[round((x+p[0])/1024,5),round((y+p[1])/1024,5)] for p in P],tris=T,stem=[(x+stem[0]*w)/1024,(y+stem[1]*h)/1024]);print(name,len(P),'corners',len(T),'triangles')
# a twig with leaves on it, laid out by hand the way they grow: alternate, tips forward, lower leaves underneath
I=tex('island_tree_01','leaves');lb=[(15,15,145,410),(160,15,345,395),(355,20,485,365),(510,40,650,365),(690,15,820,415),(20,620,180,990),(220,570,355,985),(415,595,560,985)]
def twig(size,n,lw,cols,keep=1,seed=0,g={}):
    r=np.random.default_rng(seed);C=np.zeros((size,size,3),np.float32);N=np.tile(np.float32([1,.5,.5]),(size,size,1));R=np.ones((size,size),np.float32)*.8;M=np.zeros((size,size),np.uint8);H=I[0].shape[0]/1000
    pts=[(size*(.5+.05*np.sin(t*5+seed)),size*(.97-.62*t)) for t in np.linspace(0,1,12)]
    def stick(a,b,w): 
        for A,q in((C,(.035,.05,.075)),):cv2.line(A,tuple(int(v) for v in a),tuple(int(v) for v in b),q,w,cv2.LINE_AA)
        cv2.line(M,tuple(int(v) for v in a),tuple(int(v) for v in b),1,w)
    for a,b in zip(pts,pts[1:]): stick(a,b,max(2,size//110))
    for i in range(n):
        t=(i+.3)/n;k=min(10,int(t*11));p=np.array(pts[k])*(1-(t*11-k))+np.array(pts[k+1])*(t*11-k);sd=1 if i%2 else -1;an=np.radians(-90+sd*(78-58*t)+r.uniform(-16,16));L=size*lw*(1.05-.3*abs(t-.45))*r.uniform(.82,1.12)
        x0,y0,x1,y1=[int(v*H) for v in lb[r.integers(8)]];c=I[0][y0:y1,x0:x1];nn=I[1][y0:y1,x0:x1];m=black(c).astype(np.float32);c=ramp(c,cols[r.integers(len(cols))],1.3) if cols else c
        w,h=x1-x0,y1-y0;s=L/h;th=an+np.pi/2;co,si=np.cos(th),np.sin(th);sq=r.uniform(.72,1.15) # base of the leaf (w/2,h) goes to p, its tip along an
        A=np.float32([[co*s*sq,-si*s,0],[si*s*sq,co*s,0]]);A[:,2]=p+np.array([np.cos(an),np.sin(an)])*L*.06-A[:,:2]@np.float32([w/2,h]);f=lambda a:cv2.warpAffine(a,A,(size,size),flags=cv2.INTER_AREA)
        a=f(m)[...,None];sh=cv2.GaussianBlur(a[...,0],(0,0),size/70)[...,None];C*=1-.55*sh*(1-a);C=C*(1-a)+f(c)*r.uniform(.72,1.1)*a;v=f(nn)*2-1;vx,vy=v[...,2].copy(),v[...,1].copy();v[...,2]=co*vx+si*vy;v[...,1]=-si*vx+co*vy;N=N*(1-a)+(v*.5+.5)*a;M=np.maximum(M,(a[...,0]>.4).astype(np.uint8))
    return[C,N,R],M
GOLD=('#33230f','#7f6130','#b09258');RUS=('#26130a','#673a20','#94663c');BRO=('#1a110a','#4b3624','#7c6346');GRN=('#0e170b','#2f4221','#5f7043');GRN2=('#141b0c','#414d23','#7b7f47');YEL=('#3d3312','#8c7b34','#b8aa66')
q=dict(mul=1)
for i,(n,ct,lw,co,sd) in enumerate((('oak_rus',19,.27,(RUS,BRO,RUS,GOLD),1),('oak_bro',17,.27,(BRO,BRO,RUS),2),('oak_gold',19,.26,(GOLD,GRN2,RUS,GOLD),3),('oak_green',21,.27,(GRN,GRN,GRN2),4),('oak_green2',20,.27,(GRN2,GRN,GRN),5),('birch_yel',24,.17,(YEL,YEL,GOLD),6),('birch_green',26,.17,(GRN2,GRN2,GRN),7))):
    M,m=twig(512,ct,lw,co,seed=sd);lay(n,i%4*256,i//4*256,256,256,M,m,(.5,.97),16,3,dict(mul=.86,sat=.78))
def cut(M,b): h=M[0].shape[0]/1000;x0,y0,x1,y1=[int(v*h) for v in b];return[a[y0:y1,x0:x1] for a in M]
F=tex('fir_tree_01','twig')
for n,x,y,b,st in(('fir_a',768,256,(300,400,650,778),(.5,.97)),('fir_b',0,512,(630,440,975,835),(.48,.97)),('fir_c',256,512,(645,35,960,370),(.5,.97))): M=cut(F,b);lay(n,x,y,256,256,M,sharp(M[0]),st,16,3,dict(mul=.8,sat=.75,tint='#eef6ee'))
P=tex('pine_tree_01','twig');M=cut(P,(30,40,215,445));lay('pine_a',512,512,128,256,M,black(M[0]),(.55,.99),16,3,dict(mul=.95,sat=.9))
M=[cv2.rotate(a,cv2.ROTATE_90_COUNTERCLOCKWISE) for a in cut(P,(655,325,945,525))];M[1]=np.dstack([M[1][...,0],M[1][...,2],1-M[1][...,1]]);lay('pine_b',640,512,128,256,M,black(M[0]),(.6,.98),16,3,dict(mul=.95,sat=.9))
J_=tex('jacaranda_tree','leaves')
M=cut(J_,(150,15,995,480));lay('brk_a',0,768,512,256,M,black(M[0]),(.01,.40),64,1,dict(mul=.75,sat=.7))
M=cut(J_,(245,580,1000,1000));lay('brk_b',512,768,512,256,M,black(M[0]),(.99,.5),64,1,{},('#1c1109','#4d3319','#7a5a33')) # bracken gone brown
M=[cv2.rotate(a,cv2.ROTATE_90_CLOCKWISE) for a in cut(J_,(0,320,430,695))];M[1]=np.dstack([M[1][...,0],1-M[1][...,2],M[1][...,1]]);lay('brk_c',768,512,256,256,M,black(M[0]),(.55,.02),50,1,dict(mul=.75,sat=.7))
K.save('sprays',92);json.dump(meta,open(HERE+'/../../art/scans/sprays.json','w'))
# trunks: whole scans with their own picture
for n,m,p,g in(('pinetrunk','pine_tree_01','trunk_a',dict(mul=.85,sat=.8)),): c,nn,r=tex(m,p);k=Sheet();k.put(0,0,1024,1024,grade(c,**g),nn,r);k.save(n)
o=(K.c*255).clip(0,255).astype(np.uint8).copy()
for v in meta.values(): cv2.polylines(o,[(np.array(v['outline'])*1024).astype(np.int32)],True,(0,0,255),1)
cv2.imwrite('/tmp/sprays.jpg',o)
# birch: cherry bark (its marks run round the tree as a birch's do) turned pale, with the birch's own dark dashes and black, broken scars laid in from the oak's photograph
c,nn,r,ao=maps('sakura_bark');ok,on,orr,_=maps('bark_brown_02');g=c@np.float32([.11,.59,.30]);g=g/np.maximum(cv2.GaussianBlur(np.tile(g,(3,3)),(0,0),60)[1024:2048,1024:2048],1e-3)
rg=np.random.default_rng(3);wrap=lambda m:m
pale=np.clip(.60*g**.8,0,.92)[...,None]*np.float32([.84,.93,.97]);m=np.zeros((3072,3072),np.float32);sc=np.zeros_like(m)
def stamp(A,x,y,w,h,v,an=0):
    for dx in(0,1024,2048):
        for dy in(0,1024,2048): cv2.ellipse(A,(int(x+dx),int(y+dy)),(int(w),max(1,int(h))),an,0,360,v,-1,cv2.LINE_AA)
for i in range(420): stamp(m,rg.uniform(0,1024),rg.uniform(0,1024),rg.uniform(4,34)*(2 if i%19==0 else 1),rg.uniform(1,2.6),rg.uniform(.35,.95),rg.uniform(-3,3))
for i in range(13): # a scar: two drooping arms and a broken black heart
    x,y,w=rg.uniform(0,1024),rg.uniform(0,1024),rg.uniform(26,80)
    for j in range(26): t=rg.uniform(-1,1);stamp(sc,x+t*w,y+abs(t)**1.3*w*.42+rg.normal(0,w*.05),w*rg.uniform(.06,.2),w*rg.uniform(.05,.17)*(1.25-abs(t)),1,rg.uniform(-30,30))
m,sc=[cv2.GaussianBlur(a,(0,0),1.1)[1024:2048,1024:2048] for a in(m,sc)];sc=np.clip(sc*(.55+1.3*(ok@np.float32([.11,.59,.30]))/ok.mean()*.5),0,1);a=np.maximum(m*.8,sc)[...,None]
k=Sheet();big=cv2.resize(cv2.GaussianBlur(np.tile(rg.random((16,16)).astype(np.float32),(3,3)),(0,0),1.2)[16:32,16:32],(1024,1024),interpolation=cv2.INTER_CUBIC);k.put(0,0,1024,1024,(pale*(1-.22*np.clip((big-.5)*5,0,1)[...,None]*np.float32([1.2,1,.8])))*(1-a)+grade(ok,mul=.35,sat=.5)*a,nn*(1-sc[...,None])+on*sc[...,None],np.clip(r*(1-a[...,0])*.85+.95*a[...,0],0,1));k.save('birch')
