"""The first customer: an older gentleman, tweed suit gone at the elbows, travelling cloak. python3 people/gent.py [out.glb]"""
import sys;sys.path.insert(0,'people')
from make import *
import cloth as C
out=sys.argv[1] if len(sys.argv)>1 else '/tmp/wz/gent.glb';W=WARD;N=1024
b=body(dict(male=True,age=.78,muscle=.42,weight=.56,height=.5,targets={'nose/nose-scale-horiz-incr':.25,'nose/nose-hump-incr':.55}));J=b['joints']
extra=['CloakFL','CloakFR','CloakBL','CloakBR','SkirtB','SkirtFL','SkirtFR','Beard1','Beard2','HairB'];names=sorted(b['W'])+extra
full=lambda w,nm:np.stack([w[:,nm.index(k)] if k in nm else np.zeros(len(w)) for k in names],1)
P={};hide=set()
for n,i in dict(suit='outfit/toigo_male_suit_tie_and_jacket',beard='facial_hair/beard_viking',tash='facial_hair/moustache_viking',hair='hair/short02',eyes='eyes/high-poly',brow='eyebrows/eyebrow001',shoes='shoes/toigo_ankle_boots_male').items():
    q=fit(b,i)
    if n in('suit','shoes'): hide|=set(q['hide'])
    if n=='beard': # shorter and closer to the face than the Viking's: gather the ends up and in
        v=q['v'];t=np.clip((J['Jaw'][1]-.02-v[:,1])/.45,0,1);v[:,1]+=t*.16;v[:,0]*=1-.22*t;v[:,2]+=.03*t
    if n=='brow': # shorter tails
        v=q['v'];m=np.abs(v[:,0]).min();v[:,0]=np.sign(v[:,0])*(m+(np.abs(v[:,0])-m)*.84);v[:,1]-=.004
    P[n]=part(n,q['v'],q['f'],q['fuv'],q['uv'],full(q['W'],q['names']),names,n)
sel=[i for i,g in enumerate(b['g']) if g=='body' and not any(x in hide for x in b['faces'][i])]
s=part('skin',b['v'],[b['faces'][i] for i in sel],[b['fuv'][i] for i in sel],b['uv'],full(np.stack([b['W'][k] for k in sorted(b['W'])],1),sorted(b['W'])),names,'skin')
def sub(p,keep,name,mat,box=None):
    t=p['i'].reshape(-1,3)[keep];u,inv=np.unique(t,return_inverse=True);q={**p,'name':name,'mat':mat,'v':p['v'][u],'n':p['n'][u],'uv':p['uv'][u].copy(),'W':p['W'][u],'i':inv.reshape(-1),'src':p['src'][u]}
    if box: q['uv'][:,0]=(q['uv'][:,0]-box[0])/(box[1]-box[0]);q['uv'][:,1]=(q['uv'][:,1]-box[2])/(box[3]-box[2])
    return q
u0,u1,v0,v1=box=(.632,1.,.172,.858);c=s['uv'][s['i']].reshape(-1,3,2).mean(1);h=(c[:,0]>u0)&(c[:,1]>v0)&(c[:,1]<v1)
P['head']=sub(s,h,'head','head',box);P['hands']=sub(s,~h,'hands','hands')
e=P['eyes'];P['eyes']=sub(e,e['uv'][e['i']].reshape(-1,3,2).mean(1)[:,0]<.87 if 0 else ~((e['uv'][e['i']].reshape(-1,3,2).mean(1)>.87).all(1)),'eyes','eyes')
def swing(p,bone1,bone2,y1,y2): # hang the low part of the beard on its pendulum
    y=p['v'][:,1];k=np.clip((y1-y)/(y1-y2),0,1)[:,None];i=names.index(bone1);j=names.index(bone2);p['W']=p['W']*(1-np.clip(k*1.4,0,1));p['W'][:,i]+=(np.clip(k*1.4,0,1)*(1-np.clip(k*2-1,0,1)))[:,0];p['W'][:,j]+=(np.clip(k*1.4,0,1)*np.clip(k*2-1,0,1))[:,0]
swing(P['beard'],'Beard1','Beard2',J['Jaw'][1]-.1,P['beard']['v'][:,1].min())
for p in C.cloak(b,J,part,names,P['suit']): P[p['name']]=p
C.shade(list(P.values()),{'suit','head','hands','shoes','cloak','lining','eyes'})
read=lambda p:cv2.imread(p,-1);R=lambda v,n=N:np.full((n,n),v,np.float32);M={}
def facts(n,S=N): a,m=C.page(P[n],np.concatenate([P[n]['v'],P[n]['n'],P[n]['ao'][:,None]],1),S);return a[...,:3],a[...,3:6],np.clip(np.where(m,a[...,6],1),0,1)
soft=lambda ao,lo=.42,g=.8:(lo+(1-lo)*np.clip(ao*1.35,0,1)**g)[...,None]
# ── skin: the photograph, cooled a little, redder where blood is near, pores from its own fine detail
sk=read(SK+'skin_old_caucasian_male.jpg').astype(np.float32)
def flesh(im,n,k):
    pos,nr,ao=facts(n);g=im.mean(2);hi=g-cv2.GaussianBlur(g,(0,0),7);lin=np.clip(im/255,0,1)**1.32;m=lin.mean(2,keepdims=True);lin=m+(lin-m)*.70;lin*=np.float32([1.0,.91,.88])
    if n=='head':
        E=J['EyeR'];red=np.exp(-((np.abs(pos[...,0])-.17)**2/.006+(pos[...,1]-E[1]+.17)**2/.010+(pos[...,2]-E[2])**2/.03))*.22+np.exp(-(pos[...,0]**2/.0025+(pos[...,1]-E[1]+.16)**2/.004+(pos[...,2]-E[2]+.10)**2/.02))*.30
        from scipy.spatial import cKDTree # a beard starts in the skin: grey shadow and short hairs where the cards begin
        d=np.minimum(cKDTree(P['beard']['v']).query(pos.reshape(-1,3))[0],cKDTree(P['tash']['v']).query(pos.reshape(-1,3))[0]).reshape(ao.shape);st=np.random.default_rng(3).random((N,N)).astype(np.float32);st=cv2.filter2D(st,-1,np.ones((7,1),np.float32)/7);st=(st-st.mean())/st.std()
        k=np.clip(1-(d-.012)/.075,0,1)*(np.abs(pos[...,0])<.36)*np.clip((E[1]-.02-pos[...,1])/.06,0,1);k=k*np.clip(.62+.30*st,0,1);lin=lin*(1-k[...,None]*.82)+np.float32([.25,.265,.285])*k[...,None]*.82
        lin*=1-red[...,None]*np.float32([.55,.50,.02])
    return dict(color=lin*255*soft(ao,.45),normal=C.mix_normals(bump(np.clip(128+hi*1.1,0,255),k),bump(np.full(ao.shape,128,np.float32),0)),rough=np.clip(158-hi*1.5,105,225))
M['head']=flesh(cv2.resize(sk[int(v0*2048):int(v1*2048),int(u0*2048):int(u1*2048)],(N,N),interpolation=cv2.INTER_CUBIC),'head',.75);M['hands']=flesh(cv2.resize(sk,(N,N),interpolation=cv2.INTER_AREA),'hands',.8)
# ── the suit
su=read(W+'/outfit/toigo_male_suit_tie_and_jacket/Suit-tie-Jacket-diff.webp')[...,:3].astype(np.float32);lum=su.mean(2)
tie=np.zeros(lum.shape,bool);tie[215:575,760:]=True;white=np.zeros(lum.shape,bool);white[:215,760:]=True
pos,nr,ao=facts('suit');EL,ER,KL,KR=J['LowerArmL'],J['LowerArmR'],J['ShinL'],J['ShinR'];AL,AR=J['UpperArmL'],J['UpperArmR'];HP=J['Hips']
sp=[(EL,(0,1,0),.42,3.2,1,.5),(ER,(0,1,0),.42,3.2,1,-.5),(KL,(0,1,0),.48,2.4,1,.35),(KR,(0,1,0),.48,2.4,1,-.35),(AL-[0,.15,0],(.6,1,0),.34,2.8,.9,.8),(AR-[0,.15,0],(-.6,1,0),.34,2.8,.9,-.8),(HP*[1,.93,1]-[0,0,.2],(0,1,0),.36,2.6,1,.0),(J['FootL']+[0,.25,0],(0,1,0),.30,3.6,1.1,.3),(J['FootR']+[0,.25,0],(0,1,0),.30,3.6,1.1,-.3),(np.array([0,HP[1]+.85,-.4]),(0,1,0),.45,1.6,.7,.9)]
fo=C.folds(pos,sp);fo=cv2.GaussianBlur(fo,(0,0),2.2);fo[white|tie]=0
tw=tile(photo('poly_wool_herringbone','diff'),N,5);col=tint(tw,(.225,.180,.130),1.55);nor=tile(photo('poly_wool_herringbone','nor_gl'),N,5).astype(np.float32)
fleck=(np.random.default_rng(1).random((N,N))>.985).astype(np.float32);fleck=cv2.GaussianBlur(fleck,(0,0),.7)*3;col=col*(1+fleck[...,None]*np.float32([.2,.5,1.0])*.5)
wear=np.clip(np.exp(-np.linalg.norm(pos-np.float32(ER+[0,0,.15]),axis=2)**2/.05)+np.exp(-np.linalg.norm(pos-np.float32(EL+[0,0,.15]),axis=2)**2/.05),0,1);dust=np.clip((.75-pos[...,1])/.6,0,1)*.45*(.6+.4*C.noise(pos,5))
col=col*(1+.28*wear[...,None]);col=col*(1-dust[...,None])+np.float32([88,108,126])*dust[...,None]
lin=tint(tile(photo('rough_linen','diff'),N,7),(.74,.70,.60),.9);col[white]=lin[white];col[tie]=np.clip(tint(tile(photo('rough_linen','diff'),N,9),(.26,.055,.06),1.3)*(1+.35*np.sign(np.sin((np.indices((N,N)).sum(0))/9))[...,None]*.35),0,255)[tie]
col*=soft(ao,.30,1.0)*(1+.16*np.clip(fo,-1,1))[...,None];M['suit']=dict(color=col,normal=C.mix_normals(nor,bump(np.clip(128+fo*38,0,255),7)),rough=np.where(tie,120,np.where(white,205,235)).astype(np.float32))
# ── cloak: heavy dark wool, paler on the folds, muddy at the hem; lining of old red
for n,tone,ph,rep in (('cloak',(.165,.185,.170),'caban',4),('lining',(.200,.052,.050),'rough_linen',6)):
    pos,nr,ao=facts(n);c=tint(tile(photo(ph,'diff'),N,rep),tone,1.5);hem=np.clip((1.75-pos[...,1])/.6,0,1)**1.5*(.55+.45*C.noise(pos,4))*.6;c=c*(1+.14*C.noise(pos,2.2,7))[...,None];c=c*(1-hem[...,None])+np.float32([52,68,84])*hem[...,None]
    M[n]=dict(color=c*soft(ao,.25,1.1),normal=tile(photo(ph,'nor_gl'),N,rep).astype(np.float32),rough=R(238 if n=='cloak' else 200))
# ── hair: colour from root to tip, hardly any relief: hair shines along itself, it is not carved
def hair(path,n,rgb,con=.6,lift=1.,rough=150):
    a=read(path);a=cv2.resize(a,(N,N),interpolation=cv2.INTER_AREA);g=a[...,:3].astype(np.float32).mean(2)/255;al=a[...,3].astype(np.float32);g=(g/max(g[al>128].mean(),.01))**con;pos,nr,ao=facts(n)
    c=np.clip(g[...,None]*np.float32(rgb)[::-1]*255*(1+.12*C.noise(pos,9,2))[...,None],0,255)*soft(ao,.35);return dict(color=np.dstack([c,np.clip(al*lift,0,255)]),normal=bump(np.clip(g*90,0,255),.55),rough=R(rough))
M['beard']=hair(W+'/facial_hair/beard_viking/BeardViking.webp','beard',(.50,.47,.43),.45,1.3);M['tash']=hair(W+'/facial_hair/moustache_viking/MoustacheViking.webp','tash',(.47,.43,.38),.45,1.3)
M['hair']=hair(W+'/hair/short02/short02_diffuse.webp','hair',(.40,.375,.345),.9,1.15);M['brow']=hair(W+'/eyebrows/eyebrow001/eyebrow001.webp','brow',(.24,.21,.18),.7,1.5)
M['clasp']=dict(color=np.full((64,64,3),(58,98,128),np.float32),normal=np.full((64,64,3),(255,127.5,127.5),np.float32),rough=np.full((64,64),92,np.float32),metal=235)
ey=cv2.resize(read(SK+'eye_grey.jpg'),(512,512)).astype(np.float32);pos,nr,ao=facts('eyes',512);ey=np.clip((ey/255)**1.1*np.float32([.80,.84,.90]),0,1)*255*soft(ao,.30,1.2);M['eyes']=dict(color=ey,normal=np.full((512,512,3),(255,127.5,127.5),np.float32),rough=R(22,512))
bo=read(W+'/shoes/toigo_ankle_boots_male/BootsAnkleM.webp')[...,:3].astype(np.float32);bo=cv2.resize(bo,(N,N));pos,nr,ao=facts('shoes');mud=np.clip((.22-pos[...,1])/.2,0,1)*.6*(.6+.4*C.noise(pos,7));bo=(bo*.8*(1-mud[...,None])+np.float32([60,76,92])*mud[...,None])*soft(ao,.35)
M['shoes']=dict(color=bo,normal=cv2.resize(read(W+'/shoes/toigo_ankle_boots_male/BootsAnkle-norm.webp')[...,:3],(N,N)).astype(np.float32),rough=100+mud*120)
# WHAT MAY LEAVE THIS MACHINE (Roblox blocked Jamie's account on 28 Dec for "MAKEHUMAN.ORG" printed in the corner of a skin and a hair sheet): of every picture, every map, only what the mesh
# itself really shows. All the rest becomes one flat colour (and see-through, for hair): no corner marks, no names, no bare body under the clothes.
def only_used(n,m):
    S=m['color'].shape[0];mk=C.page(P[n],P[n]['ao'][:,None],S)[1];_,raw=C.page({**P[n]},P[n]['ao'][:,None],S);used=cv2.dilate(mk.astype(np.uint8),np.ones((3,3),np.uint8))>0
    for k in('color','normal','rough'):
        x=np.asarray(m[k],np.float32);u=used if x.shape[0]==S else cv2.resize(used.astype(np.uint8),(x.shape[1],x.shape[0]),interpolation=cv2.INTER_NEAREST)>0;f=x[u].mean(0)
        if k=='color' and x.shape[2]==4: f[3]=0
        m[k]=np.where(u if x.ndim==2 else u[...,None],x,f)
    m['used']=float(used.mean())
for n in M: only_used(n,M[n])
if __name__=='__main__':
    os.makedirs('/tmp/wz/pages',exist_ok=True)
    for k,m in M.items():
        for q in('color','normal','rough'): cv2.imwrite(f'/tmp/wz/pages/{k}_{q}.png',np.clip(m[q],0,255).astype(np.uint8))
        print(k,'uses',round(m['used']*100),'% of its page')
    Q=skeleton(J);glb(out,list(P.values()),M,Q,PAR)
    todo=[k for k in Q];done=[] # parents first
    while todo:
        for k in list(todo):
            if PAR[k] is None or PAR[k] in done: done.append(k);todo.remove(k)
    open('src/shared/PeopleRigs.luau','w').write('-- written by people/gent.py: skeletons of the skinned people, same bone names as the old customer, so client/Anim/_human can act with them\nreturn {\n\tgent = { height = %.3f, pieces = {}, bones = {\n'%(P['hair']['v'][:,1].max())+''.join('\t\t{ "%s", %s, %.4f, %.4f, %.4f },\n'%(k,'false' if PAR[k] is None else '"%s"'%PAR[k],*Q[k]) for k in done)+'\t} },\n}\n')
