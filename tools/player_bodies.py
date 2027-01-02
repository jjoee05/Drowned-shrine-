#!/usr/bin/env python3
"""python3 tools/player_bodies.py : the four players as others see them -> assets/people/mate1..4.glb.xz. Made from FINISHED bodies we already have (light and smile are baked in): other cloth, other hair, and each a cloak in the colour of his coat (Theme.ink) with a clasp that is left white,
so that client/RankClasp can turn it to the metal of his Guild rank. Nothing downloaded, no pictures, the same every time. Until they are uploaded the game draws the old kit. Owner: front (bodies and kin tool: characters)."""
import lzma,os,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from folk_kin import Body
have=lambda w:Body(lzma.open(f'assets/people/{w}.glb.xz').read())
def save(b,who):
    g=b.bytes()
    with lzma.open(f'assets/people/{who}.glb.xz','wb',preset=9) as q:q.write(g)
    print(who,sum(len(m['I'])//3 for m in b.M.values()),'triangles',os.path.getsize(f'assets/people/{who}.glb.xz')//1024,'KB')
def tuck(b): # the legs of the breeches go INTO the boots: below the rim they are narrower than the boot, and came through it in teeth before (characters, 2 Jan)
    B=next((m['POSITION'].astype(float) for n,m in b.M.items() if n.startswith('vboots')),None)
    if B is None: return
    def f(p):
        q=p.copy()
        for e in(1,-1):
            L=B[B[:,0]*e>0];top=np.percentile(L[:,1],96);rim=L[(L[:,1]>top-.16)];c=np.array([(rim[:,0].max()+rim[:,0].min())/2,(rim[:,2].max()+rim[:,2].min())/2]);th=np.arctan2(rim[:,0]-c[0],rim[:,2]-c[1]);rr=np.hypot(rim[:,0]-c[0],rim[:,2]-c[1]);g=np.linspace(-np.pi,np.pi,25);R=np.array([np.percentile(rr[h],15) if (h:=np.abs(np.angle(np.exp(1j*(th-x))))<.3).sum()>3 else np.nan for x in g]);R=np.where(np.isnan(R),np.nanmedian(R),R)
            s=p[:,0]*e>0;a=np.arctan2(p[:,0]-c[0],p[:,2]-c[1]);r=np.hypot(p[:,0]-c[0],p[:,2]-c[1]);k=np.clip((top+.16-p[:,1])/.14,0,1);k=k*k*(3-2*k);want=np.minimum(r,np.interp(a,g,R)-.035);z=np.where(s,(r+(want-r)*k)/np.maximum(r,1e-6),1);q[:,0]=np.where(s,c[0]+(p[:,0]-c[0])*z,q[:,0]);q[:,2]=np.where(s,c[1]+(p[:,2]-c[1])*z,q[:,2])
        return q
    b.shape(f,'breeches')
    from folk_cloth import edge,full,back,near
    bn=next(n for n in b.M if n.startswith('vboots'));m=b.M[bn];P=m['POSITION'];ed=edge(m)
    for e in(1,-1): # and the rim of the boot is cut level: it was torn
        s=(P[:,0]*e>0);h=P[s&ed][:,1];h=h if len(h) else P[s][:,1];top=np.array([P[s&(np.abs(np.angle(np.exp(1j*(np.arctan2(P[:,0]-P[s][:,0].mean(),P[:,2]-P[s&(P[:,1]>P[s][:,1].max()-.3)][:,2].mean())-x))))<.3)][:,1].max() for x in np.linspace(-3,3,16)]);cap=np.percentile(top,15);P[s&(P[:,1]>cap),1]=cap
    q=next(x for n,x in b.M.items() if n.startswith('breeches'));y=q['POSITION'][:,1];cap=P[:,1].max();i,_=near(q['POSITION'].astype(float),P.astype(float),6);k=np.clip((cap+.22-y)/.20,0,1)[:,None];F=full(q,len(b.names))*(1-k)+full(m,len(b.names))[i].mean(1)*k;back(q,F,np.arange(len(y))) # the cloth in the boot goes where the boot goes
# who: whose body, whose shirt and breeches (None = his own), what is taken off, whose boots, cloak, hair, clothes (tools/tailor.py)
LIST=[('mate1','rafe','ben',('waist','suit','tie','button','shirt','trousers','cuff','cloak','lining','clasp'),'tam','#1f4a9a','#4a2f1c','#6a5f4e',dict(shirt='#b5a88c',body='#6b4a2a',edge='#2c1c12',neck='#e6dfd0')),
      ('mate2','jack','ben',('jumper','breeches'),'tam','#a3202c','#a8834c','#5d4a34',dict(shirt='#a99d84',body='#3a2618',kind='Leather',edge='#1d120b',neck='#7c2a22',belt='#54331b',hem=-.50,cutaway=False)),
      ('mate3','ben',None,('apron',),'tam','#1f7046',None,'#54503c',dict(shirt='#b0a387',body='#8a6a26',edge='#4a3512',neck='#d9d0bd',belt='#3b2415',hem=-.36)),
      ('mate4','posy',None,('scarf',),'tam','#b0620f','#33201a','#70583c',dict(shirt='#b9ad93',body='#2f4a4c',edge='#16282a',neck='#c9a24a',hem=-.30))]
if __name__=='__main__':
    import tailor,tempfile;sys.path.insert(0,'people');from far import far
    lend=have('rafe');only=sys.argv[1:]
    for who,base,shirt,off,boots,ink,hair,legs,kit in LIST:
        if only and who not in only:continue
        b=have(base);b.drop(*off)
        if shirt:
            for s in('tunic','breeches'):b.borrow(have(shirt),s,'Chest' if s=='tunic' else 'Hips')
        if boots:b.drop('boots');t=have(boots);q=b.B['Hips'][1]/t.B['Hips'][1];b.borrow(t,'vboots','Hips',scale=(q,q,q));top=max(m['POSITION'][:,1].max() for n,m in b.M.items() if n.startswith('vboots'));b.cut('breeches',lambda p:p[:,1]>top-.60) # what is in the boot is not drawn
        w=lambda q:q.B['UpperArmL'][0]-q.B['UpperArmR'][0];k=abs(w(b)/w(lend));h=b.B['Chest'][1]/lend.B['Chest'][1]
        for s in('cloak','lining','clasp'):b.borrow(lend,s,'Chest',scale=(k,h,1.06))
        tailor.iron(b,'breeches',9);tuck(b);b.paint('breeches',legs,keep=.5);b.paint('cloak',ink);b.paint('lining','#2b2622')
        if hair:
            for s in('hair','locks','brow'):b.paint(s,hair)
        from folk_trade import sleeve,garters;L=sleeve(b);tailor.outfit(b,**kit);garters(b,L,kit['edge']);tailor.drape(b);tailor.clasp(b);tailor.hem(b,'#b08a3e');save(b,who)
        for q in('browhair','placket'):b.drop(q) # seen from twenty studs and more: client/SkinRig:range changes him into this one (people/far.py is craft's)
        tailor.clasp(b,plain=True);f=tempfile.mkdtemp();open(f+'/a.glb','wb').write(b.bytes());far(f+'/a.glb',f+'/b.glb',9000);save(Body(open(f+'/b.glb','rb').read()),who+'_far')
