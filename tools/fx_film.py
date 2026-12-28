# python3 tools/fx_film.py in.json out.jpg : draws what tools/fx_film.luau wrote, one row per effect. Additive light over a lamplit wall and floor. Owner: core fixes.
import json,sys,numpy as np
from PIL import Image,ImageDraw,ImageFilter
D=json.load(open(sys.argv[1]));W,H=430,330;rng=np.random.default_rng(3)
def soft(n):
    y,x=np.mgrid[0:n,0:n]/(n-1)*2-1;return x,y,np.hypot(x,y)
def noise(n,f):
    a=rng.random((f,f));return np.asarray(Image.fromarray((a*255).astype('uint8')).resize((n,n),Image.BICUBIC))/255.
x,y,r=soft(96);puffs=[np.clip(1-r,0,1)**1.25*np.clip(.55+.75*noise(96,5)+.35*(noise(96,12)-.5),0,1.2) for _ in range(5)]
dot=np.clip(1-r,0,1)**1.6;star=np.clip(np.exp(-np.abs(x)*22)*np.clip(1-np.abs(y),0,1)**2+np.exp(-np.abs(y)*22)*np.clip(1-np.abs(x),0,1)**2+np.exp(-r*r*40),0,1)
flame=np.clip(1-np.hypot(x*1.7/(np.clip(.95-(-y)*.5,.2,2)),y),0,1)**1.1*np.clip(.5+noise(96,6),0,1.2)
def scene(s,wide,cy):
    k=W/wide;px=lambda X,Y:(W/2+X*k,H*.78-Y*k)
    yy,xx=np.mgrid[0:H,0:W];hor=H*.78-0*k
    wall=np.stack([.115+.03*noise(max(H,W),9)[:H,:W]]*3,-1)*np.array([1.15,.95,.8]);fl=(yy>hor-6)
    wall[fl]=(np.array([.2,.145,.1])*(.75+.35*noise(max(H,W),30)[:H,:W,None]))[fl]
    lit=np.full((H,W,3),.75)
    for L in s['light']:
        lx,ly=px(L[0],L[1]);d=np.hypot(xx-lx,(yy-ly))/k;lit+=np.array(L[5:8])*(L[3]*1.3*np.clip(1-d/L[4],0,1)**2.2)[...,None]
    img=wall*lit;amb=float(np.clip(.55+sum(L[3]*.16 for L in s['light']),0,1.6))
    im=Image.fromarray((np.clip(img,0,1)*255).astype('uint8'));dr=ImageDraw.Draw(im)
    for b in sorted(s['bits'],key=lambda b:-b['c'][0][2]):
        P=[px(c[0],c[1]-c[2]*.12) for c in b['c']]
        import itertools
        # convex hull
        Q=sorted(set((round(a,1),round(c,1)) for a,c in P));h=[]
        for pts in(Q,Q[::-1]):
            q=[]
            for p in pts:
                while len(q)>1 and (q[-1][0]-q[-2][0])*(p[1]-q[-2][1])-(q[-1][1]-q[-2][1])*(p[0]-q[-2][0])<=0:q.pop()
                q.append(p)
            h+=q[:-1]
        if len(h)>2:dr.polygon(h,fill=tuple(int(min(1,v*amb*.95)*255) for v in b['col']))
    img=np.asarray(im).astype(float)/255;add=np.zeros_like(img)
    for p in sorted(s['parts'],key=lambda p:-p[2]):
        X,Y,Z,sz,tr,cr,cg,cb,glow,br,st,vx,vy,tex,rot,li=p
        if sz<=0 or tr>=.995:continue
        cx,cyy=px(X,Y-Z*.05);n=max(2,int(sz*k*st*1.15));w=max(2,int(sz*k*1.15/(1+.35*(st-1))))
        a=puffs[int(rot*5)%5] if tex==0 and glow<.5 else dot if tex==0 else star if tex==1 else flame
        g=Image.fromarray((np.clip(a,0,1)*255).astype('uint8')).resize((w,n),Image.BILINEAR)
        ang=np.degrees(np.arctan2(vx,vy)) if st>1 else (0 if tex==2 else np.degrees(rot))
        g=np.asarray(g.rotate(-ang,expand=True))/255.;hh,ww=g.shape;x0,y0=int(cx-ww/2),int(cyy-hh/2);X0,Y0,X1,Y1=max(0,x0),max(0,y0),min(W,x0+ww),min(H,y0+hh)
        if X1<=X0 or Y1<=Y0:continue
        g=g[Y0-y0:Y1-y0,X0-x0:X1-x0,None]*(1-tr);c=np.array([cr,cg,cb])*(1-li+li*amb)
        reg=slice(Y0,Y1),slice(X0,X1);img[reg]=img[reg]*(1-g*(1-glow))+c*g*(1-glow);add[reg]+=c*g*glow*min(br,5)*.62
    la=Image.new('RGB',(W,H));ld=ImageDraw.Draw(la)
    for l in s['lines']:
        P=[px(q[0],q[1]-q[2]*.3) for q in l['p']];o=(1-l['t'])*min(1,.35*l['b']);ld.line(P,fill=tuple(int(255*min(1,v*o)) for v in l['col']),width=max(1,int(l['w']*k)))
    add+=np.asarray(la.filter(ImageFilter.GaussianBlur(1.2)))/255.*1.1
    bl=np.asarray(Image.fromarray((np.clip(add,0,1)*255).astype('uint8')).filter(ImageFilter.GaussianBlur(9)))/255.
    o=img+add+bl*.7;return Image.fromarray((np.clip(o/(1+.18*o),0,1)**.88*255).astype('uint8'))
T=D['times'];out=Image.new('RGB',(W*len(T),H*len(D['list'])))
for i,e in enumerate(D['list']):
    for j,s in enumerate(e['shots']):
        m=scene(s,e['wide'],e['y'])
        if j==0:ImageDraw.Draw(m).text((8,6),e['name'][:58],fill='#f3e1b8')
        ImageDraw.Draw(m).text((W-44,H-16),f"{T[j]:.2f}s",fill='#b9a789');out.paste(m,(j*W,i*H))
out.save(sys.argv[2],quality=90)
