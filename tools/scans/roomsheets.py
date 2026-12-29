# The photo sheets of the ROOMS and what stands in them: assets/textures/room_s_<sheet>_c|n|r(|m).jpg. Owner: third chat (talk/rooms.md).
#   tools/scans/fetch.sh first, then: python3 tools/scans/roomsheets.py [out folder] [only these sheets...]
# kit_a..e: four scanned objects a sheet (art/scans/rooms.json says which quarter). oak, floor, hide, velvet, brass: whole photographs. paper: wand boxes, book spines, page edges, wax. rug: woven here, knot by knot.
# Real colours, the scan's own shade baked in, OpenGL normals. No words, marks, makers' names or faces: anything printed is painted out below (CLEAN), and every sheet is looked at full size before it is committed.
import cv2,glob,os,sys,numpy as np
A=[a for a in sys.argv[1:]];OUT=(A[0] if A and os.path.isdir(A[0]) else os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../assets/textures'))+'/';ONLY=[a for a in A if not os.path.isdir(a)]
S='/tmp/src/';L3=np.float32([.11,.59,.30])
def want(n): return not ONLY or n in ONLY
def img(m,*keys,pre=''):
    for k in keys:
        f=[x for x in glob.glob(f'{S}{m}/1k/**/*.jpg',recursive=True) if os.path.basename(x)==f'{pre or m}_{k}_1k.jpg']
        if f: return cv2.imread(f[0]).astype(np.float32)/255
CLEAN={'hand_plane_no4':[(778,255,862,308),(440,130,620,300),(300,540,420,660)],'wooden_hammer_01':[(330,200,400,290)]} # x0,y0,x1,y1 of 1024: letters cast in the tool
def maps(m,pre=None,ao=.6):
    pre=pre or m;c=img(m,'diff','col','albedo','coll1',pre=pre);n=img(m,'nor_gl',pre=pre);a=img(m,'arm',pre=pre)
    if a is None:
        r=img(m,'rough','roughness',pre=pre);a=np.ones_like(c);a[...,0]=0;a[...,1]=r[...,0] if r is not None else .7
    for x0,y0,x1,y1 in CLEAN.get(m,[]):
        k=np.zeros(c.shape[:2],np.uint8);g=cv2.cvtColor((c*255).astype(np.uint8),cv2.COLOR_BGR2GRAY)[y0:y1,x0:x1].astype(np.float32);hi=np.abs(g-cv2.GaussianBlur(g,(0,0),14))>9
        k[y0:y1,x0:x1]=np.maximum(k[y0:y1,x0:x1],cv2.dilate(hi.astype(np.uint8)*255,np.ones((7,7)))) if x1-x0>90 or y1-y0>60 else 255;c=cv2.inpaint((c*255).astype(np.uint8),k,5,cv2.INPAINT_TELEA).astype(np.float32)/255;n[k>0]=[1,.5,.5]
    if c.shape[:2]!=(1024,1024): c,n,a=[cv2.resize(q,(1024,1024),interpolation=cv2.INTER_CUBIC) for q in(c,n,a)]
    return c*(1-ao+ao*a[...,2:3]),n,a[...,1],a[...,0]
def grade(c,mul=1,sat=1,tint=(1,1,1),gamma=1):
    g=(c@L3)[...,None];return np.clip(((g+(c-g)*sat)**gamma)*mul*np.float32(tint[::-1]),0,1)
def save(name,c,n,r,m=None,q=92,rs=512):
    cv2.imwrite(f'{OUT}room_s_{name}_c.jpg',(np.clip(c,0,1)*255+.5).astype(np.uint8),[1,q])
    v=n*2-1;v/=np.maximum(np.linalg.norm(v,axis=2,keepdims=True),1e-4);cv2.imwrite(f'{OUT}room_s_{name}_n.jpg',((v*.5+.5)*255+.5).astype(np.uint8),[1,q])
    cv2.imwrite(f'{OUT}room_s_{name}_r.jpg',cv2.resize((np.clip(r,.05,1)*255).astype(np.uint8),(rs,rs),interpolation=cv2.INTER_AREA),[1,88])
    if m is not None: cv2.imwrite(f'{OUT}room_s_{name}_m.jpg',cv2.resize((np.clip(m,0,1)*255).astype(np.uint8),(256,256),interpolation=cv2.INTER_AREA),[1,88])
    print('room_s_'+name)
def noise(h,w,s,seed,o=4,wx=1,wy=1): # smooth 0..1 noise, tiling
    R=np.random.RandomState(seed);t=np.zeros((h,w),np.float32);a=1;tot=0
    for k in range(o):
        gh,gw=max(1,int(h/(s*wy)*2**k)),max(1,int(w/(s*wx)*2**k));g=R.rand(gh,gw).astype(np.float32);g=np.pad(g,((2,2),(2,2)),'wrap')
        yy,xx=np.mgrid[0:h,0:w].astype(np.float32);t+=a*cv2.remap(g,(xx/w*gw+1.5).astype(np.float32),(yy/h*gh+1.5).astype(np.float32),cv2.INTER_CUBIC);tot+=a;a*=.5
    t/=tot;return np.clip((t-.5)*1.7+.5,0,1)
def bump(h,k): # height → OpenGL normal (BGR)
    p=np.pad(h,1,'edge');dx=(p[1:-1,2:]-p[1:-1,:-2])*k;dy=(p[2:,1:-1]-p[:-2,1:-1])*k;n=np.dstack([np.ones_like(h),dy,-dx]);n/=np.linalg.norm(n,axis=2,keepdims=True);return n*.5+.5
def mixn(a,b): # two normal maps together
    a,b=a*2-1,b*2-1;o=np.dstack([a[...,0]*b[...,0],a[...,1]+b[...,1],a[...,2]+b[...,2]]);o/=np.maximum(np.linalg.norm(o,axis=2,keepdims=True),1e-4);return o*.5+.5
ss=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
def hexc(h): return np.float32([int(h[i:i+2],16)/255 for i in(5,3,1)])
# ── scanned objects ──
KIT={'kit_a':[('GothicCabinet_01',{},dict(mul=1.15,sat=.8)),('WoodenChair_01',{},dict(mul=.8,sat=.55,tint=(1,.9,.74))),('tea_set_01',{},dict(mul=.8,sat=.9,tint=(1,.97,.9))),('treasure_chest',{},dict(mul=.85,sat=.8,tint=(1,.97,.92)))],
     'kit_b':[('vintage_grandfather_clock_01',{},dict(mul=.78,sat=.8)),('mantel_clock_01',{},dict(mul=1,sat=.85)),('fancy_picture_frame_02',{},dict(mul=.75,sat=.8,tint=(1,.95,.85))),('fancy_picture_frame_01',dict(pre='fancy_picture_frame_01_canvas'),dict(mul=.72,sat=.8,tint=(1,.94,.8)))],
     'kit_c':[('brass_candleholders',dict(pre='brass_candleholders_03'),dict(mul=.74,sat=1.05,tint=(1,.93,.78))),('brass_candleholders',dict(pre='brass_candleholders_01'),dict(mul=.74,sat=1.05,tint=(1,.93,.78))),('brass_goblets',dict(pre='brass_goblet_02'),dict(mul=.74,sat=1.05,tint=(1,.93,.78))),('Chandelier_03',{},dict(mul=.8,sat=1.05,tint=(1,.94,.8)))],
     'kit_e':[('bench_vice_01',{},dict(mul=.85,sat=.8)),('hand_plane_no4',{},dict(mul=.95,sat=.85)),('handsaw_wood',{},dict(mul=.75,sat=.8)),('wooden_hammer_01',{},dict(mul=.9,sat=.8))]}
for name,rows in KIT.items():
    if not want(name): continue
    C=np.zeros((1024,1024,3),np.float32);N=np.tile(np.float32([1,.5,.5]),(1024,1024,1));R=np.ones((1024,1024),np.float32)*.8;M=np.zeros((1024,1024),np.float32)
    for i,(m,kw,g) in enumerate(rows):
        c,n,r,me=maps(m,**kw);x,y=i%2*512,i//2*512;f=lambda a:cv2.resize(a,(512,512),interpolation=cv2.INTER_AREA)
        C[y:y+512,x:x+512]=f(grade(c,**g));N[y:y+512,x:x+512]=f(n);R[y:y+512,x:x+512]=f(r if m!='round_wooden_table_01' else np.clip(r*1.25+.12*noise(1024,1024,200,5,5)+.06,0,1));M[y:y+512,x:x+512]=f(me)
    save(name,C,N,np.clip(R*(.85 if name=='kit_c' else 1)+(.06 if name=='kit_c' else 0),.12,1),np.full((1024,1024),.78,np.float32) if name=='kit_c' else None)
if want('chair'):
    c,n,r,_=maps('GreenChair_01');fz=noise(1024,1024,110,77,5);save('chair',grade(c,mul=1.05,sat=.9)*(.88+.22*fz[...,None]),n,r) # the armchair has a sheet to itself: you sit a yard from it
# ── whole photographs ──
def flat(c,k=.55): # evens out blotches bigger than a third of the tile, which would show as a repeat
    lo=cv2.resize(cv2.GaussianBlur(np.tile(cv2.resize(c,(64,64),interpolation=cv2.INTER_AREA),(3,3,1)),(0,0),9)[64:128,64:128],c.shape[1::-1],interpolation=cv2.INTER_CUBIC);return np.clip(c*(1-k+k*c.mean((0,1))/np.maximum(lo,1e-3)),0,1)
if want('oak'): # old polished oak and walnut of the shop's joinery: grain up the picture, waxed, with two hundred years of small knocks
    c,n,r,_=maps('fine_grained_wood');c2,n2,r2,_=maps('wood_table_worn');c=cv2.resize(c,(1024,1024));up=lambda a:np.rot90(a).copy()
    g=(c@L3);gx=np.abs(np.diff(g,axis=1)).mean();gy=np.abs(np.diff(g,axis=0)).mean()
    if gy>gx: c=up(c);v=up(n);n=v.copy();n[...,1],n[...,2]=v[...,2],1-v[...,1];r=up(r)
    base=grade(flat(c),mul=1.6,sat=.62,tint=(1,.95,.86));t=(flat(c2)@L3);t=t/t.mean();wear=ss(.62,.86,noise(1024,1024,300,5,5));pore=noise(1024,1024,90,11,4,.06,1.6);grain=noise(1024,1024,160,14,5,.035,2.6)
    rng=np.random.RandomState(3);scr=np.zeros((1024,1024),np.float32)
    for i in range(170):
        x,y=rng.rand(2)*1024;a=rng.normal(np.pi/2,.9);l=rng.gamma(2,16);cv2.line(scr,(int(x),int(y)),(int(x+np.cos(a)*l),int(y+np.sin(a)*l)),float(rng.rand()*.8+.2),1,cv2.LINE_AA)
    scr=cv2.GaussianBlur(scr,(0,0),.6);c=base*(.62+.38*t[...,None])*(.86+.26*grain[...,None])*(1-.17*ss(.55,.85,pore)[...,None])*(1+.34*wear[...,None]);c=c*(1-.0)+scr[...,None]*hexc('#a08060')*.22
    n=mixn(n,bump(cv2.GaussianBlur(-.3*ss(.55,.85,pore)-.55*scr+.25*grain,(0,0),.7),1.5));save('oak',c,n,np.clip(.44+.22*(1-wear)*(.4+grain)+.2*ss(.62,.8,pore)+.25*scr,.24,.95))
if want('walnut'): # the good furniture: dark, close-grained, french polished and then leant on for a century: glossy where hands go, clouded where cups stood. Grain up the picture
    c,n,r,_=maps('dark_wood');c,r=np.rot90(c).copy(),np.rot90(r).copy();v=np.rot90(n);n=v.copy();n[...,1],n[...,2]=v[...,2],1-v[...,1];t=flat(maps('wood_table_worn')[0])@L3;t=t/t.mean();cl=noise(1024,1024,240,51,5);rng=np.random.RandomState(8);scr=np.zeros((1024,1024),np.float32)
    for i in range(260):
        x,y=rng.rand(2)*1024;a=rng.normal(np.pi/2,1.2);l=rng.gamma(2,12);cv2.line(scr,(int(x),int(y)),(int(x+np.cos(a)*l),int(y+np.sin(a)*l)),float(rng.rand()*.8+.2),1,cv2.LINE_AA)
    c=grade(flat(c,.7),mul=.92,sat=.6,tint=(1,.93,.84),gamma=.92)*(.55+.45*t[...,None])*(.78+.36*cl[...,None])+scr[...,None]*hexc('#7a5a40')*.2;save('walnut',c,mixn(np.clip((n-.5)*.5+.5,0,1),bump(-.4*scr,1.2)),np.clip(.2+.3*(1-cl)+.12*t+.3*scr,.14,.85))
if want('plaster'): # limewash over old plaster, brushed on year after year. Nothing in it that the eye could find a second time: holes, stains and cracks are each wall's own (art/models/shop_walls.mjs)
    c,n,r,_=maps('painted_plaster_wall');c2,n2,r2,_=maps('white_plaster_02');g=flat(c,.95)@L3;g/=g.mean();h=flat(c2,.95)@L3;h/=h.mean();br=noise(1024,1024,60,61,4,2.6,.5);bl=noise(1024,1024,340,62,4);k=np.clip((.5+.5*g)*(.35+.65*h),.55,1.35)*(.965+.07*br)*(.95+.1*bl)
    a=hexc('#a3947a')*(1-bl[...,None])+hexc('#a99c86')*bl[...,None];save('plaster',a*k[...,None],mixn(mixn(n,np.clip((n2-.5)*.8+.5,0,1)),bump(cv2.GaussianBlur(br,(0,0),1.2),1.6)),np.clip(.8+.12*(1-br)+.05*h,.6,1))
BOARDS=[('wood_table',1,b) for b in((166,281),(285,388),(392,495),(716,812),(816,911))]+[('wood_floor_worn',1,b) for b in((180,268),(429,505),(829,909))]+[('wood_planks_dirt',0,b) for b in((301,413),(652,743))]
if want('floor'): # ten real boards, cut out of three photographs between their joints and laid side by side, grain up the picture: art/models gives every board of the floor one of them
    C=np.zeros((1024,1024,3),np.float32);N=np.tile(np.float32([1,.5,.5]),(1024,1024,1));R=np.ones((1024,1024),np.float32)*.7;e=np.linspace(0,1024,11).astype(int)
    for i,(m,ax,(a,b)) in enumerate(BOARDS):
        c,n,r,_=maps(m)
        if ax: c,r=np.rot90(c)[:,a:b],np.rot90(r)[:,a:b];v=np.rot90(n)[:,a:b];n=v.copy();n[...,1],n[...,2]=v[...,2],1-v[...,1]
        else: c,n,r=c[:,a:b],n[:,a:b],r[:,a:b]
        w=e[i+1]-e[i];f=lambda q:cv2.resize(q,(w,1024),interpolation=cv2.INTER_CUBIC);c,n,r=f(c),f(n),f(r)
        c=c*(np.float32([.185,.232,.282])/c.mean((0,1)))**.85*(.94+.03*(i%4))                                       # one floor: the boards agree, they do not match
        g=(c@L3)[...,None];c=g+(c-g)*.62;x=np.abs(np.linspace(-1,1,w))[None];dirt=ss(.8,1,x+.12*(noise(1024,w,120,40+i,3)-.5))      # black in the joints, and in along the edges
        walk=noise(1024,w,260,60+i,3);C[:,e[i]:e[i+1]]=np.clip(c*(1-.62*dirt[...,None])*(.86+.3*walk[...,None]),0,1);N[:,e[i]:e[i+1]]=mixn(n,bump(np.tile(-ss(.86,1,x),(1024,1)).astype(np.float32),3));R[:,e[i]:e[i+1]]=np.clip(.34+.42*r*(1.25-.6*walk)+.3*dirt,.2,.95)
    save('floor',C,N,R)
if want('hide'): # leather, nearly without a colour of its own: the piece's colour dyes it. Rubbed pale on the grain, black in the creases
    c,n,r,_=maps('brown_leather');g=flat(c)@L3;g=g/g.mean();w=noise(1024,1024,240,8,5);k=np.clip(.66*g*(.8+.4*w),0,1);save('hide',np.dstack([k*.93,k*.97,k]),n,np.clip(.75*r+.12*(1-w),.2,.9))
if want('velvet'): # pile brushed this way and that: the shade is in the picture, the dye is the piece's
    c,n,r,_=maps('velour_velvet');g=(c@L3);g=g/g.mean();br=noise(1024,1024,170,21,4,1.6,.7);cr=np.abs(noise(1024,1024,300,22,3)-.5)*2;k=np.clip(.62*g*(.62+.6*br)*(.93+.07*ss(0,.2,cr)),0,1);save('velvet',np.dstack([k]*3),mixn(n,bump(cv2.GaussianBlur(br,(0,0),3),5)),np.clip(.98-.2*br,.6,1))
if want('brass'): # old brass, a plain stretch of the scanned goblet laid out to tile (mirrored both ways): bright where it is handled, brown in the pits
    c,n,r,_=maps('brass_goblets',pre='brass_goblet_01');Q=(slice(748,925),slice(20,870));f=lambda a,fx=0,fy=0:cv2.resize(a[Q],(512,256),interpolation=cv2.INTER_CUBIC)
    def tile(a,nm=False):
        a=f(a);b=a[:,::-1].copy();
        if nm: b[...,2]=1-b[...,2]
        t=np.concatenate([a,b],1);v=t[::-1].copy()
        if nm: v[...,1]=1-v[...,1]
        return np.tile(np.concatenate([t,v],0),(2,1)+((1,) if a.ndim==3 else ()))
    p=noise(1024,1024,210,35,5);c=grade(flat(tile(c).astype(np.float32),.9),mul=.72,sat=1.1,tint=(1,.92,.74))*(.62+.5*p[...,None]);sc=noise(1024,1024,9,33,2,6,.5);save('brass',c,mixn(tile(n,True),bump(.12*sc,1)),np.clip(tile(r)*.9+.16*(1-p)+.05*sc,.2,.9),np.full((1024,1024),.78,np.float32))
if want('mirror'): # the tall mirror: our own preview of the hall from where it hangs (tools/scans/own/mirror_view.jpg), turned round, sunk in old glass: dim, a little soft, the silver gone black in spots and creeping in from the edges, dust below
    v=cv2.imread(os.path.join(os.path.dirname(os.path.abspath(__file__)),'own/mirror_view.jpg')).astype(np.float32)/255;h0,w0=v.shape[:2];cw=int(h0*3/8);v=v[:,(w0-cw)//2:(w0+cw)//2][:,::-1];v=cv2.resize(v,(1024,1024),interpolation=cv2.INTER_AREA);yy,xx=np.mgrid[0:1024,0:1024].astype(np.float32)
    wob=noise(1024,1024,300,71,3,1,.5);v=cv2.remap(v,(xx+14*(wob-.5)).astype(np.float32),(yy+6*(noise(1024,1024,260,72,3)-.5)).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT);v=cv2.GaussianBlur(v,(0,0),2.2)
    c=grade(v,mul=.78,sat=.75,tint=(.96,1,.97),gamma=1.05)+hexc('#20241f')*.35;X,Y=np.minimum(xx,1023-xx)*3/8/1024*8,np.minimum(yy,1023-yy)*8/1024;d=np.minimum(X,Y)                                    # studs from the edge
    f=noise(1024,1024,70,73,5,2.6,1);fox=np.clip(ss(.66,.86,f*.62+.55*np.exp(-d/.2)),0,1)*.9;sp=ss(.86,.95,noise(1024,1024,16,74,2,2.6,1)*.72+.45*noise(1024,1024,240,75,3));fox=np.maximum(fox,sp*.8);rim=ss(.45,.6,noise(1024,1024,40,76,4,2.6,1)+.5*np.exp(-d/.15)-.2)*(1-fox)*np.exp(-d/.5)
    dust=(.1+.22*ss(.55,1,yy/1024))*(.6+.6*noise(1024,1024,180,77,5));sm=ss(.55,.75,noise(1024,1024,150,78,4,.8,2.2));c=c*(1-fox[...,None])+hexc('#16120d')*fox[...,None];c=c*(1-.5*rim[...,None])+hexc('#6d6047')*.5*rim[...,None];c=c*(1-dust[...,None])+hexc('#6b6455')*dust[...,None]*.7
    save('mirror',c,bump(cv2.GaussianBlur(wob*6-.4*fox,(0,0),2),1),np.clip(.1+.5*fox+.4*dust+.12*sm,.08,.9))
# ── wand boxes, book spines, page edges, wax ──
if want('paper'):
    H=np.zeros((1024,1024),np.float32);C=np.zeros((1024,1024,3),np.float32);R=np.ones((1024,1024),np.float32)*.8;rng=np.random.RandomState(12)
    lin=(maps('rough_linen')[0]@L3);lin/=lin.mean();lea=(maps('brown_leather')[0]@L3);lea/=lea.mean();wal=maps('decrepit_wallpaper')[0];wg=wal@L3;wg/=wg.mean();pap=img('book_encyclopedia_set_01','diff',pre='book_encyclopedia_set_01_paper')
    lin=cv2.resize(np.tile(lin,(2,2)),(1024,1024),interpolation=cv2.INTER_AREA)
    FAM=['#5a2328','#27443a','#2c3850','#7b6038','#4a3327','#3d3b38']                                                # madder, bottle, indigo, straw, umber, soot: faded shop colours
    mott=noise(1024,1024,60,2,5);big=noise(1024,1024,260,3,4);fine=noise(1024,1024,5,4,2);marb=noise(1024,1024,46,9,3)
    def cover(y,x,h,w,col,kind): # paper or cloth over card
        q=hexc(col)*(.86+.28*rng.rand());g=q.mean();q=g+(q-g)*(.42+.3*rng.rand());q=q*.82+hexc('#5a4a36')*.18;a=np.ones((h,w,1),np.float32)*q;oy,ox=rng.randint(0,1025-h),rng.randint(0,1025-w);M=lambda t:t[oy:oy+h,ox:ox+w]
        if kind==1: a=a*np.clip(M(lin)[...,None],.55,1.4)                                                              # book cloth
        elif kind==2: v=np.abs(np.sin(M(marb)*17))[...,None];a=a*(.86+.2*ss(.05,.9,v[...,0])[...,None])                 # marbled paper
        else: a=a*np.clip(M(wg)[...,None],.6,1.3)
        return a*(.72+.42*M(mott)[...,None])*(.82+.3*M(big)[...,None]),(M(lin)*.1 if kind==1 else M(fine)*.05)
    card=hexc('#8d7553')
    def edges(a,h,w,k,seed): # the corners go first: card shows through, then grey dirt lies against the shelf
        yy,xx=np.mgrid[0:h,0:w].astype(np.float32);d=np.minimum(np.minimum(xx,w-1-xx),np.minimum(yy,h-1-yy));co=np.hypot(np.minimum(xx,w-1-xx),np.minimum(yy,h-1-yy));n=noise(h,w,22,seed,3)
        rub=ss(.5,.8,n+.55*np.exp(-d/2.2)*k+.5*np.exp(-co/8)*k-.18)[...,None]*np.exp(-d/5)[...,None];a=a*(1-rub)+card*(.75+.4*n[...,None])*rub
        return a*(1-.5*np.exp(-d/1.5))[...,None],d
    K=0
    for j in range(6):
        for i in range(6): # 36 box ends, 170 x 104: lid over the top third, a paper label, a wand drawn on it in brown ink, a lick of wax
            x0,y0,w,h=int(i*1024/6),j*104,int((i+1)*1024/6)-int(i*1024/6),104;K+=1;a,hh=cover(y0,x0,h,w,FAM[(i+j*2)%6 if rng.rand()<.8 else rng.randint(6)],rng.choice([0,0,1,2]));a,d=edges(a,h,w,.7+.6*rng.rand(),K);yy,xx=np.mgrid[0:h,0:w].astype(np.float32)
            lid=int(h*(.3+.06*rng.rand()));lx=lid+1.2*np.sin(xx/w*5+K);jl=np.exp(-((yy-lx)/1.6)**2);a*=(1-.75*jl[...,None])*(1+.12*np.exp(-((yy-lx+4)/2.5)**2))[...,None];hh=hh-1.1*jl+.6*(yy<lx)
            if rng.rand()<.9:
                lw,lh=w*(.5+.24*rng.rand()),h*(.42+.12*rng.rand());cx,cy=w/2+rng.normal(0,5),h*.55+rng.normal(0,3);an=rng.normal(0,.03);u=(xx-cx)*np.cos(an)+(yy-cy)*np.sin(an);v=-(xx-cx)*np.sin(an)+(yy-cy)*np.cos(an);wob=2.2*(noise(h,w,18,K+90,2)-.5)
                e=np.minimum(lw/2-np.abs(u),lh/2-np.abs(v))+wob;m=ss(-.6,.8,e);oy,ox=rng.randint(0,900),rng.randint(0,850);age=hexc(['#b79f74','#a98f63','#c2ad84','#9d8661'][rng.randint(4)])*(.8+.34*mott[oy:oy+h,ox:ox+w,None])*(.84+.24*big[oy:oy+h,ox:ox+w,None])*(1-.35*np.exp(-np.maximum(e,0)/3.5))[...,None]*.84
                ink=np.zeros((h,w),np.float32);bo=np.exp(-((e-5)/.75)**2)*.6;ink=np.maximum(ink,bo*(noise(h,w,14,K+7,2)>.3));b=rng.normal(0,.1);p=[(cx-lw*.3+lw*.6*t,cy+lh*(.12-.26*t)*np.sign(b+1e-3)+2.5*np.sin(t*4+K)) for t in np.linspace(0,1,22)]
                for t in range(21): cv2.line(ink,tuple(int(q*8) for q in p[t]),tuple(int(q*8) for q in p[t+1]),.85,2 if t<6 else 1,cv2.LINE_AA,3)
                for t in(2,5): cv2.circle(ink,tuple(int(q*8) for q in p[t]),18,.8,-1,cv2.LINE_AA,3)
                ink*=.55+.45*noise(h,w,20,K+50,2);lab=age*(1-.72*ink[...,None]*(1-hexc('#3a2416')));a=a*(1-m[...,None])+lab*m[...,None]*(1-.0);hh=hh*(1-m)+m*(.45+.05*fine[oy:oy+h,ox:ox+w]);a*=(1-.45*np.exp(-((e+1.6)/1.4)**2))[...,None]
                if rng.rand()<.45:
                    wx,wy=cx+lw*.36*rng.choice([-1,1]),cy+lh*.2;ta=np.arctan2(yy-wy,xx-wx);rr=np.hypot(xx-wx,(yy-wy)*(1+.12*np.sin(K)))+.7*np.sin(ta*2+K)+.45*np.sin(ta*3+K*2.1);wm=ss(9.5,7.5,rr);a=a*(1-wm[...,None])+hexc('#5d1614')*(.7+.5*ss(9,3,rr)[...,None])*wm[...,None];hh+=wm*(1.2-.6*ss(6,4,rr));R[y0:y0+h,x0:x0+w]=np.minimum(R[y0:y0+h,x0:x0+w],1-.55*wm)
            dust=ss(.35,1,1-yy/h)*.0+.16*ss(.5,.8,noise(h,w,40,K+300,4));a=a*(1-dust[...,None])+hexc('#7a6f60')*dust[...,None];C[y0:y0+h,x0:x0+w]=a;H[y0:y0+h,x0:x0+w]=hh
    for f in range(6): # the long sides and lids, one strip a colour: y 624 + 32 f, lid line along it, dust lying on top
        a,hh=cover(0,0,32,1024,FAM[f],[0,1,2,0,1,0][f]);a,d=edges(a,32,1024,.8,500+f);yy=np.arange(32,dtype=np.float32)[:,None];dust=(.18+.3*ss(.4,.75,noise(32,1024,70,600+f,4,1,.3)))[...,None];C[624+32*f:656+32*f]=a*(1-dust)+hexc('#7d7263')*dust;H[624+32*f:656+32*f]=hh
    e=np.linspace(0,840,21).astype(int);LE=['#4a2618','#5a2a1c','#2d3b30','#2a3040','#6b4a2a','#3a2a22','#54201f','#7a6240']
    for i in range(20): # twenty book spines, 42 x 208, rounded, raised bands, gold rules rubbed half away, heads and tails frayed. No titles
        x0,w,h,y0=e[i],e[i+1]-e[i],208,816;yy,xx=np.mgrid[0:h,0:w].astype(np.float32);oy,ox=rng.randint(0,800),rng.randint(0,970);q=hexc(LE[rng.randint(8)])*(.85+.35*rng.rand());a=np.ones((h,w,1),np.float32)*q*np.clip(lea[oy:oy+h,ox:ox+w,None],.6,1.5)*(.7+.5*mott[oy:oy+h,ox:ox+w,None]);u=(xx/(w-1)-.5)*2
        hh=1.5*np.sqrt(np.maximum(0,1-(u*.96)**2));nb=rng.choice([3,4,5]);gold=np.zeros((h,w),np.float32)
        for b in range(nb):
            by=h*(b+1)/(nb+1)+rng.normal(0,1);bd=np.exp(-((yy-by)/3.4)**2);hh+=.9*bd;a*=(1+.35*bd*(yy<by))[...,None];a*=(1-.4*np.exp(-((yy-by-6)/2)**2))[...,None];gold=np.maximum(gold,np.maximum(np.exp(-((yy-by-9)/.8)**2),np.exp(-((yy-by+9)/.8)**2)))
            if rng.rand()<.6: cy=by-h/(nb+1)/2;gold=np.maximum(gold,(np.abs(np.abs(u*w/2)+np.abs(yy-cy)-6)<.9).astype(np.float32))
        gold*=ss(.35,.65,noise(h,w,16,i+700,3))*(1-np.abs(u)**3);a=a*(1-gold[...,None]*.8)+hexc('#a8803e')*gold[...,None]*.8;n1=noise(h,w,18,i+800,3);en=np.minimum(yy,h-1-yy);rub=ss(.45,.75,n1+.6*np.exp(-en/5)+.35*np.exp(-((np.abs(u)-.8)/.12)**2)-.2)[...,None]*.6;a=a*(1-rub)+hexc('#8a6a48')*rub
        a*=(.32+.68*np.sqrt(np.maximum(0,1-(u*.97)**2)))[...,None];C[y0:y0+h,x0:x0+w]=a;H[y0:y0+h,x0:x0+w]=hh;R[y0:y0+h,x0:x0+w]=.62-.25*gold+.2*rub[...,0]
    pg=cv2.resize(pap[:,:600],(92,208),interpolation=cv2.INTER_AREA);y=np.arange(208)[:,None];ln=(noise(208,92,3,900,2,30,.4));C[816:,840:932]=grade(pg,mul=.78,sat=1.1,tint=(1,.9,.7))*(.62+.55*ln[...,None])*(.8+.3*mott[:208,:92,None]);H[816:,840:932]=ln*1.2
    wx=img('brass_candleholders','diff',pre='brass_candleholders_candles')[40:640,60:660];C[816:,932:]=cv2.resize(grade(wx,mul=.86,sat=1.05,tint=(1,.95,.84)),(92,208),interpolation=cv2.INTER_AREA);R[816:,932:]=.42
    C=np.clip(C*1.3,0,.86);save('paper',C,bump(cv2.GaussianBlur(H,(0,0),.6),1.7),np.clip(R+.12*(mott-.5),.2,1),q=94)
# ── the rug ── knots 228 x 152, one dye a knot: a medallion, corner pieces, a field of small flowers, a vine in the border. Abrash (each dye lot a little different), bare warps where people stand
if want('rug'):
    nx,ny=228,152;j,i=np.mgrid[0:ny,0:nx].astype(np.float32);x,y=(i+.5-nx/2),(j+.5-ny/2);X,Y=np.abs(x),np.abs(y);D={'madder':'#5b1b1a','indigo':'#1d2638','ivory':'#a8946c','ochre':'#8a6030','sage':'#46513a','rose':'#7d4034','brown':'#2b1c16'};P=np.zeros((ny,nx),np.int32);names=list(D);ix={n:k for k,n in enumerate(names)}
    def put(m,n): P[m]=ix[n]
    ed=np.minimum(nx/2-X,ny/2-Y);put(ed<99,'madder')
    fx,fy=((x+500)%16)-8,((y+500+8*(np.floor((x+500)/16)%2))%16)-8;an=np.arctan2(fy,fx);rf=np.hypot(fx,fy);k=(np.floor((x+500)/16)+np.floor((y+500)/16))%3
    pet=rf<3.6+1.5*np.cos(an*5);put(pet,'rose');put(pet&(k==1),'ochre');put(pet&(k==2),'indigo');put(rf<1.5,'ivory');vine=np.abs(fy-2.6*np.sin(fx/16*2*np.pi))<.6;put(vine&(rf>5),'sage')
    a2=np.arctan2(y/.62,x);rm=np.hypot(x,y/.62);lob=rm/(1+.07*np.cos(a2*16));put(lob<62,'ivory');put(lob<60,'indigo');sc=np.cos(a2*8)*np.cos(rm/3.4);put((lob<57)&(lob>30)&(sc>.55),'rose');put((lob<57)&(lob>30)&(sc<-.68),'sage');put((lob<57)&(lob>30)&(np.abs(np.sin(rm/5.1+a2*4))<.1),'ochre');put(lob<30,'ochre');put(lob<28.5,'madder');put((lob<27)&(np.cos(a2*8)*np.cos(rm/2.6+1)>.5),'ivory');put((lob<27)&(np.cos(a2*8)*np.cos(rm/2.6+1)<-.62),'indigo');put(lob<8,'ivory');put(lob<6.5,'indigo');put(lob<3,'ochre')
    cxx,cyy=nx/2-19-X,ny/2-19-Y;rc=np.hypot(cxx,cyy/.8)/(1+.08*np.cos(np.arctan2(cyy,cxx)*12));co=(rc<44)&(cxx>0)&(cyy>0);put(co,'ivory');put(co&(rc<42.4),'sage');s2=np.cos(np.arctan2(cyy,cxx)*12)*np.cos(rc/3.2);put(co&(rc<41)&(s2>.5),'ochre');put(co&(rc<41)&(s2<-.62),'madder')
    B=ed<19;put(B,'indigo');t=np.where(nx/2-X<ny/2-Y,j,i+7);c=ed-10;put(B&(np.abs(c-3.2*np.sin(t/24*2*np.pi))<.8),'ochre');q=((t+6)%12)-6;s=np.where(np.floor((t+6)/12)%2>0,-1,1);r2=np.hypot(q,c-s*-2.4);an=np.arctan2(c-s*-2.4,q);put(B&(r2<3.1+1*np.cos(an*6)),'rose');put(B&(r2<1.4),'ivory')
    for lo,hi,n in((17.6,19,'ivory'),(16.4,17.6,'madder'),(3.4,4.6,'madder'),(2.2,3.4,'ivory'),(-1,2.2,'brown')): put((ed>=lo)&(ed<hi),n)
    put((ed>=16.4)&(ed<17.6)&((t%4)<2),'ochre')
    R0=np.random.RandomState(5);dye=np.float32([hexc(D[n]) for n in names]);K=dye[P];lot=np.float32([np.interp(np.arange(ny),np.arange(0,ny+12,12),R0.normal(1,.09,len(range(0,ny+12,12)))) for _ in names]);K*=lot[P,j.astype(int)][...,None];K*=R0.normal(1,.075,(ny,nx,1))
    c=cv2.resize(K,(1024,1024),interpolation=cv2.INTER_NEAREST);yy,xx=np.mgrid[0:1024,0:1024].astype(np.float32);jit=noise(1024,1024,6,41,2);c=cv2.remap(c.astype(np.float32),(xx+3.2*(jit-.5)).astype(np.float32),(yy+4*(noise(1024,1024,6,42,2)-.5)).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REFLECT)
    kx,ky=1024/nx,1024/ny;tuft=np.abs(np.sin(xx/kx*np.pi))**.6*np.abs(np.sin(yy/ky*np.pi))**.7;fib=noise(1024,1024,3,43,2,.5,2.2);big=noise(1024,1024,300,44,4);u,v=xx/1024-.5,yy/1024-.5;path=np.exp(-((u-.02)/.16)**2-((v+.1)/.42)**2)+.5*np.exp(-((v+.38)/.1)**2);wear=ss(.42,.95,path*.72+.6*(noise(1024,1024,120,45,5)-.32))
    c=c*(.52+.62*tuft[...,None])*(.78+.42*fib[...,None])*(.82+.3*big[...,None]);g=(c@L3)[...,None];c=g+(c-g)*.88;warp=hexc('#8b7a5c')*(.55+.6*(.5+.5*np.sin(yy/ky*2*np.pi*1.0))[...,None])*(.8+.3*fib[...,None]);w=(wear*.55)[...,None];c=c*(1-w)+(c*.45+warp*.6)*w
    st=ss(.72,.86,noise(1024,1024,210,46,4))[...,None];c*=1-.32*st;save('rug',c,bump(cv2.GaussianBlur(tuft*(1-.6*wear)+.5*fib+.9*big*2,(0,0),.7),1.5),np.clip(.9+.1*fib-.1*wear,.7,1),q=93)
# ── the workshop's own sheet, four cells: sawn end of an oak pole, sawn end of an ash pole, the painted boards wands are tried on, sawdust and chips ──
if want('work'):
    H=512;yy,xx=np.mgrid[0:H,0:H].astype(np.float32);C=np.zeros((1024,1024,3),np.float32);Nn=np.zeros_like(C);Ro=np.ones((1024,1024),np.float32)*.85
    def endgrain(seed,heart,sap,bark,rings,cracks):
        rng=np.random.RandomState(seed);cx,cy=256+rng.normal(0,22),256+rng.normal(0,22);w=noise(H,H,150,seed,3)-.5;w2=noise(H,H,40,seed+1,3)-.5;d=np.hypot(xx-cx,yy-cy);a=np.arctan2(yy-cy,xx-cx);edge=np.hypot(xx-256,yy-256)/256
        q=(d+w*46*ss(0,160,d)+w2*3)/236;per=np.cumsum(rng.gamma(5,1/5,rings+6))/rings;k=np.searchsorted(per,q);lo=np.concatenate([[0],per])[k];hi=np.concatenate([per,[9]])[k];f=np.clip((q-lo)/np.maximum(hi-lo,1e-3),0,1)
        late=ss(.45,.96,f)*(1-ss(.97,1,f));ray=noise(H,H,8,seed+2,2,1,1);ang=((a+w*.25)/(2*np.pi)*190);r1=np.abs(np.sin(ang*np.pi));rays=ss(.12,.0,r1)*ss(.15,.5,q);pore=ss(.66,.95,noise(H,H,3,seed+3,2))*ss(.45,.1,f)
        g=ss(.38,.62,q+.25*(noise(H,H,90,seed+4,3)-.5))[...,None];c=hexc(heart)*(1-g)+hexc(sap)*g;c=c*(1-.2*late-.14*pore+.09*rays-.1*(noise(H,H,6,seed+11,3)))[...,None]*(.78+.36*noise(H,H,120,seed+5,4))[...,None]
        saw=np.sin((xx*np.cos(.5)+yy*np.sin(.5)+10*w)/3.1)*.5+.5;saw*=noise(H,H,60,seed+6,3);h=-.5*late-.7*pore+.35*saw;ck=np.zeros((H,H),np.float32)
        for i in range(cracks):
            t=rng.rand()*2*np.pi;L=232;s=rng.uniform(.15,.8)*232;s0=s;wd=rng.uniform(2.5,7.5);x,y=cx,cy;t0=t
            while s<L: x,y=cx+np.cos(t)*s,cy+np.sin(t)*s;cv2.circle(ck,(int(x*8),int(y*8)),int(8*max(.35,wd*((s-s0)/(L-s0))**1.3*.5)),1,-1,cv2.LINE_AA,3);t=t0+.05*np.sin(s/23+i)+.02*np.sin(s/7+i*2);s+=1
        ck=np.clip(cv2.GaussianBlur(ck,(0,0),.7),0,1);dirt=ss(.7,1,edge+.2*(noise(H,H,70,seed+7,3)-.5));c=c*(1-.86*ck[...,None])*(1-.45*dirt[...,None])*(1-.25*ss(.5,.8,noise(H,H,170,seed+8,4)))[...,None]
        rim=ss(.90,.935,edge+.02*w2*4)[...,None];c=c*(1-rim)+hexc(bark)*(.5+.8*noise(H,H,12,seed+9,3))[...,None]*rim;return c,bump(cv2.GaussianBlur(h-2.2*ck-1.2*rim[...,0],(0,0),.7),1.3),.78+.12*ck
    def cell(i,j,c,n,r): C[j*H:j*H+H,i*H:i*H+H]=c;Nn[j*H:j*H+H,i*H:i*H+H]=n;Ro[j*H:j*H+H,i*H:i*H+H]=r
    cell(0,0,*endgrain(21,'#4f3826','#80674a','#1f1913',34,4));cell(1,0,*endgrain(34,'#75593c','#947a58','#2f2822',26,3))
    c,n,r,_=maps('weathered_planks');f=lambda a:cv2.resize(a[:900,:900],(H,H),interpolation=cv2.INTER_AREA);c,n,r=f(grade(c,mul=.72,sat=.7)),f(n),f(r);d=np.hypot(xx-256,yy-256)/250;d=d+.012*(noise(H,H,30,61,3)-.5);wn=noise(H,H,90,62,5);wf=noise(H,H,9,63,3,.5,3);gl=(c@L3);gl=gl/gl.mean()
    keep=ss(.40,.52,wn*.45+wf*.35+.24*gl);red,cream=hexc('#6e2018'),hexc('#b5a27c');p=np.where((np.floor(d*5)%2==0)[...,None],red,cream);keep=keep*(d<1)*(.35+.65*ss(.02,.12,np.abs((d*5)%1-.5)*-1+.5))
    c=c*(1-keep[...,None])+p*(.55+.45*gl[...,None])*(.8+.3*wn[...,None])*keep[...,None];rng=np.random.RandomState(9);b=np.zeros((H,H),np.float32);ho=np.zeros((H,H),np.float32)
    for i in range(26): # scorches where a wand went off, holes where a splinter stuck
        x,y=rng.normal(256,72,2);s=rng.gamma(3,4);b=np.maximum(b,np.exp(-((xx-x)**2+(yy-y)**2)/(2*s*s))*rng.uniform(.4,.95));cv2.circle(ho,(int(x),int(y)),int(rng.uniform(1,3.4)),1,-1,cv2.LINE_AA)
    b*=.7+.6*noise(H,H,24,66,4);b=np.clip(b,0,1);c=c*(1-.93*b[...,None])*(1-.9*ho[...,None]);cell(0,1,np.clip(c,0,1),mixn(n,bump(cv2.GaussianBlur(keep*.5-2*ho,(0,0),.6),1.2)),np.clip(r-.12*keep+.1*b,.3,1))
    c,n,r,_=maps('aerial_wood_snips');rng=np.random.RandomState(4);dust=grade(cv2.resize(c[560:1000,60:500],(H,H),interpolation=cv2.INTER_CUBIC),mul=1.35,sat=.85,tint=(1,.93,.8));hh=noise(H,H,4,71,2)*.6;c=dust*(.75+.5*noise(H,H,5,72,2)[...,None])
    for i in range(2600): # small chips, each a bit of plane-shaving with its own tone and a shadow
        x,y=rng.rand(2)*H;l,w=rng.gamma(4,1.5)+2,rng.gamma(4,.55)+1;t=rng.rand()*180;box=cv2.boxPoints(((x,y),(l,w),t));k=np.zeros((H,H),np.float32) if 0 else None;x0,y0,x1,y1=[int(v) for v in(max(0,x-l-3),max(0,y-l-3),min(H,x+l+4),min(H,y+l+4))]
        if x1-x0<4 or y1-y0<4: continue
        m=np.zeros((y1-y0,x1-x0),np.float32);cv2.fillPoly(m,[((box-[x0,y0])*16).astype(np.int32)],1,cv2.LINE_AA,4);s=np.zeros_like(m);cv2.fillPoly(s,[((box-[x0-1.4,y0-1.6])*16).astype(np.int32)],1,cv2.LINE_AA,4)
        q=c[y0:y1,x0:x1];q*=(1-.55*cv2.GaussianBlur(s,(0,0),.9))[...,None];tone=hexc(['#c39a62','#d3b27c','#a87b48','#8a6238','#dcc294'][rng.randint(5)])*rng.uniform(.75,1.05);q[:]=q*(1-m[...,None])+tone*m[...,None];hh[y0:y1,x0:x1]=np.maximum(hh[y0:y1,x0:x1],m*(1+rng.rand()))
    cell(1,1,np.clip(c*.86,0,1),bump(cv2.GaussianBlur(hh,(0,0),.7),1.0),.92);save('work',C,Nn,Ro,q=94)
# ── the vault: a wall of rough blocks and lime, photographed; its height goes to art/scans/room_vault.json, so that the stones truly stand out of the wall (art/models/shop_work.mjs) ──
if want('vault'):
    c,n,r,_=maps('medieval_blocks_05',ao=.5);c=grade(flat(c,.5),mul=.86,sat=.42,tint=(1,.96,.88));d=cv2.imread(f'{S}medieval_blocks_05/1k/'+[os.path.relpath(x,f'{S}medieval_blocks_05/1k') for x in glob.glob(f'{S}medieval_blocks_05/1k/**/*_disp_1k.jpg',recursive=True)][0],0).astype(np.float32)/255
    g=noise(1024,1024,260,81,5);c=c*(.72+.5*g[...,None]);save('vault',c,n,np.clip(r*.9+.05,.35,1));import json
    h=cv2.resize(cv2.GaussianBlur(d,(0,0),3),(128,128),interpolation=cv2.INTER_AREA);h=(h-h.min())/(h.max()-h.min());json.dump([int(v) for v in (h*255).round().flatten()],open(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../art/scans/room_vault.json'),'w'),separators=(',',':'))
