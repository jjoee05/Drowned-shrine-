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
# who: whose body, whose shirt and breeches (None = his own), what is taken off, whose boots, cloak, hair, clothes (tools/tailor.py)
LIST=[('mate1','rafe','ben',('waist','shirt','trousers','cuff','cloak','lining','clasp'),'tam','#1f4a9a','#4a2f1c','#6a5f4e',dict(shirt='#b5a88c',body='#6b4a2a',edge='#2c1c12',neck='#e6dfd0')),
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
        if boots:b.drop('boots');t=have(boots);q=b.B['Hips'][1]/t.B['Hips'][1];b.borrow(t,'vboots','Hips',scale=(q,q,q));top=max(m['POSITION'][:,1].max() for n,m in b.M.items() if n.startswith('vboots'));b.cut('breeches',lambda p:p[:,1]>top-.22) # what is in the boot is not drawn
        w=lambda q:q.B['UpperArmL'][0]-q.B['UpperArmR'][0];k=abs(w(b)/w(lend));h=b.B['Chest'][1]/lend.B['Chest'][1]
        for s in('cloak','lining','clasp'):b.borrow(lend,s,'Chest',scale=(k,h,1.06))
        tailor.iron(b,'breeches',9);b.paint('breeches',legs,keep=.5);b.paint('cloak',ink);b.paint('lining','#2b2622')
        if hair:
            for s in('hair','locks','brow'):b.paint(s,hair)
        tailor.outfit(b,**kit);tailor.drape(b);tailor.clasp(b);tailor.hem(b,'#b08a3e');save(b,who)
        for q in('browhair','placket'):b.drop(q) # seen from twenty studs and more: client/SkinRig:range changes him into this one (people/far.py is craft's)
        tailor.clasp(b,plain=True);f=tempfile.mkdtemp();open(f+'/a.glb','wb').write(b.bytes());far(f+'/a.glb',f+'/b.glb',9000);save(Body(open(f+'/b.glb','rb').read()),who+'_far')
