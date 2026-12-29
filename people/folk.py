"""Who they are to look at: one row each, ids as in src/shared/Story/Regulars.luau. wear = (garment, colour), hair = (cut, colour). Owner: people."""
G,W_,B,D,F,R='#8f8a84','#d8d4cc','#2a1f1a','#4a3222','#a8814f','#8a4526'   # grey white black(ish) brown fair red
def p(male,age,skin,eye,hair,wear,**k): return dict(male=male,age01=max(0,min(1,(age-22)/50)),skin=skin,eye=eye,hair=hair,wear=wear,**k)
Y,M,O='young_caucasian','middleage_caucasian','old_caucasian';YA,MA,OA='young_african','middleage_african','old_african';YS,MS,OS='young_asian','middleage_asian','old_asian'
af,az={'african':1},{'asian':1}
bt='#4a3426';bk='#2c2522'
FOLK=dict(
 wat=p(1,58,O,'blue',('short2',G),[('suit','#34435c'),('boots',bk)],hat=('top','#26262c'),beard='full',tash=1,bl=.7,tall=.7,studs=5.9),
 nan=p(0,63,O,'grey',('under',G),[('skirt','#4a4160'),('jumper','#6a5a4c'),('ladyboots',bk)],over=[('shawl','#5b3a44'),('apron','#e2dac8')],hat=('mob','#e6dfcf'),weight=.7,studs=5.2),
 hob=p(1,71,O,'lightblue',('short1',W_),[('robe','#6e6147'),('boots',bt)],over=[('cloak','#575844',1.3)],hat=('wide','#5e4d38'),beard='full',tash=1,bl=1,weight=.35,studs=5.7),
 bess=p(0,37,M,'brown',('under',D),[('skirt','#8a5a48'),('bodice','#c9b79a'),('ladyboots',bt)],over=[('apron','#efe8da')],hat=('mob','#efe8da'),weight=.8,studs=5.3),
 jory=p(1,45,MA,'brown',('short4',B),[('jumper','#33506a'),('wool','#4a4640'),('boots',bk)],over=[('scarf','#a4482f')],hat=('flat','#22303f'),beard='short',race=af,muscle=.7,weight=.6),
 mags=p(0,66,OS,'brown',('braid','#a9a49c'),[('skirt','#4d5340'),('tunic','#5d4b38'),('ladyboots',bt)],over=[('cloak','#38402f',1.5)],hat=('wide','#38402f'),race=az,studs=5.1),
 silas=p(1,51,O,'green',('messy',D),[('waist','#8a7a58'),('boots',bt)],over=[('scarf','#5d5a44')],hat=('flat','#6a5a3e'),stubble=1,weight=.2,studs=5.35),
 enoch=p(1,60,OA,'brown',('short1','#a5a099'),[('suit','#3a3a36'),('boots',bk)],hat=('bowler','#2b2a28'),beard='goat',race=af,tall=.8,studs=6.1),
 adela=p(0,54,M,'grey',('under',G),[('skirt','#46564f'),('costume','#5a6a62'),('ladyboots',bk)],over=[('shawl','#38423e')],weight=.3,tall=.7,studs=5.7),
 tam=p(1,33,MA,'brown',('short1',B),[('tunic','#4a3d33'),('breeches','#3a3430'),('vboots',bk)],over=[('cloak','#2f2a27',1.6)],hat=('hood','#3a332d'),beard='short',race=af,muscle=.8),
 strake=p(1,48,M,'blue',('short2',R),[('suit','#6b2a2a'),('boots',bk)],over=[('scarf','#d0b070')],hat=('top','#3a2a22'),beard='full',tash=1,bl=.4,weight=.8,studs=5.9),
 osric=p(1,26,YS,'brown',('short1',B),[('suit','#565b6e'),('boots',bk)],race=az,weight=.25,studs=5.5),
 fenella=p(0,41,M,'green',('long',R),[('robe','#3d5f52'),('ladyboots',bk)],over=[('scarf','#c49a4a')],studs=5.6),
 joan=p(0,39,MA,'brown',('curl',B),[('dungaree','#7a6148'),('boots',bt)],over=[('scarf','#b9542c')],hat=('flat','#6b3b2a'),race=af,muscle=.6),
 nib=p(0,22,Y,'lightblue',('short4',D),[('waist','#4a4744'),('boots',bk)],over=[('scarf','#5a2f2a')],hat=('flat','#2b2927'),weight=.25,studs=5.15),
 moll=p(0,50,M,'blue',('under',F),[('skirt','#5f7f86'),('jumper','#86929a'),('boots',bk)],over=[('apron','#b7b19c'),('shawl','#3b4f52')],weight=.85,studs=5.4),
 ezra=p(1,47,O,'ice',('short2',B),[('robe','#5a3040'),('boots',bk)],hat=('bowler','#2a1a22'),beard='goat',tash=1,weight=.2,tall=.7,studs=5.8),
 brimble=p(1,56,M,'brown',('short1',G),[('suit','#6d6577'),('boots',bk)],hat=('top','#c9c4bd'),band='#5a4a78',tash=1,weight=.65),
 fitch=p(1,29,Y,'green',('messy',R),[('waist','#9a7a4a'),('boots',bt)],over=[('cloak','#4e2f33',2.1)],stubble=.7,weight=.3),
 ada=p(0,44,MS,'brown',('pony',B),[('wool','#4c4a42'),('jumper','#94784f'),('boots',bt)],over=[('cloak','#5a5240',1.7)],hat=('wide','#6e5a3c'),race=az),
 dorcas=p(0,69,O,'grey',('short1',W_),[('robe','#4c5566'),('ladyboots',bk)],over=[('shawl','#7a7f88')],hat=('hood','#454d5c'),weight=.4,studs=5.2),
 tobias=p(1,52,M,'grey',('short1',D),[('waist','#5b6472'),('boots',bk)],weight=.3,studs=5.6,tash=1),
 avery=p(0,74,O,'lightblue',('under',W_),[('skirt','#3f3547'),('bodice','#3f3547'),('ladyboots',bk)],over=[('shawl','#6d5f78')],hat=('straw','#5b5262'),band='#7a4b6c',weight=.45,studs=5.1),
 sim=p(1,35,YA,'brown',('short4',B),[('dungaree','#4b5a6a'),('boots',bk)],hat=('flat','#3a4450'),race=af,muscle=.95,weight=.75,tall=1,studs=6.5,beard='short'),
 posy=p(0,19,YA,'brown',('curl',B),[('breeches','#5a4a3a'),('tunic','#8a4a3a'),('boots',bt)],over=[('scarf','#d0a24c')],race=af,weight=.25,studs=5.25),
 hugh=p(1,46,M,'blue',('short2',F),[('robe','#c2b48e'),('boots',bt)],hat=('straw','#d6bf86'),beard='full',tash=1,bl=.6),
 ned=p(1,44,M,'brown',('short2',D),[('waist','#7c6a55'),('boots',bt)],hat=('flat','#5b4b3a'),stubble=1,weight=.6),
 ivy=p(0,31,Y,'grey',('pony',F),[('skirt','#7486a0'),('jumper','#b7b0a2'),('ladyboots',bt)],over=[('apron','#ddd8cc')],weight=.4),
 george=p(1,55,MS,'brown',('short1','#6a6560'),[('dungaree','#6c7a4e'),('boots',bt)],hat=('straw','#cdb277'),race=az,weight=.7,studs=5.4),
 ruth=p(0,48,MA,'brown',('curl','#3a332f'),[('skirt','#5b3f54'),('costume','#7a5670'),('ladyboots',bk)],race=af,weight=.55),
 alf=p(1,39,M,'green',('messy',D),[('tunic','#6a3a2c'),('breeches','#4a4238'),('vboots',bt)],beard='full',tash=1,bl=.3,muscle=.95,weight=.6,studs=6.0),
 dora=p(0,24,Y,'blue',('braid',F),[('skirt','#6f8a6a'),('bodice','#d8cdb6'),('ladyboots',bt)],over=[('apron','#e8e2d2')],weight=.5,studs=5.4),
 fred=p(1,61,O,'blue',('short2',W_),[('suit','#2f4660'),('boots',bk)],over=[('scarf','#8d2c39')],hat=('flat','#26384e'),tash=1,weight=.5),
 ann=p(0,52,MS,'brown',('under','#3a322e'),[('skirt','#7a3f38'),('bodice','#c2a986'),('ladyboots',bk)],over=[('apron','#cfc4ac')],race=az,weight=.75,studs=5.2),
 jack=p(1,20,Y,'brown',('short4',F),[('jumper','#7a6a48'),('breeches','#4d4a40'),('boots',bt)],weight=.35,tall=.8,studs=5.9),
 hester=p(0,67,OA,'brown',('short1','#b5b0a8'),[('robe','#66683f'),('ladyboots',bt)],over=[('shawl','#a0793f')],hat=('wide','#54502f'),race=af,studs=5.2),
 walter=p(1,50,M,'ice',('bald','#4a3a2e'),[('waist','#8d857a'),('boots',bt)],over=[('apron','#7a5b3c')],beard='short',muscle=.95,weight=.7,studs=5.8),
 lil=p(0,29,YS,'brown',('long',B),[('skirt','#a0506a'),('bodice','#e0d6c6'),('ladyboots',bt)],over=[('shawl','#c9a24c')],hat=('straw','#d9c48c'),band='#a0304a',race=az,studs=5.3),
 percy=p(1,36,Y,'green',('short1',B),[('suit','#7a2f3a'),('boots',bk)],hat=('bowler','#2a2226'),band='#a0304a',tash=1,weight=.35),
 martha=p(0,45,M,'brown',('pony',R),[('wool','#5a5044'),('jumper','#7c5a3c'),('boots',bt)],over=[('cloak','#4a4a3a',1.6)],hat=('wide','#4d4230'),muscle=.6,weight=.6,studs=5.7),
 ben=p(1,21,YA,'brown',('short2',B),[('tunic','#5b5148'),('breeches','#38322d'),('boots',bk)],over=[('apron','#4e382a')],race=af,muscle=.7),
 edie=p(0,78,O,'ice',('under',W_),[('robe','#76688c'),('ladyboots',bk)],over=[('shawl','#e0d8ca')],hat=('mob','#ece5d6'),weight=.4,studs=4.95),
 crake=p(1,54,O,'ice',('short2',B),[('suit','#1c1d20'),('boots','#141416')],over=[('cloak','#15171a',.75)],hat=('wide','#121315'),band='#23312c',beard='goat',tash=1,weight=.2,tall=.9,studs=6.2),
 # the small visitors
 rafe=p(1,18,Y,'green',('messy',D),[('waist','#5a6a4c'),('boots',bt)],over=[('cloak','#6d2a2a',2.2)],shirt='#d8cdb0',weight=.25,tall=.6,studs=5.7),
 granny=p(0,80,O,'lightblue',('under',W_),[('skirt','#5a4a3e'),('jumper','#8a5f6c'),('ladyboots',bk)],over=[('shawl','#b39a72')],hat=('mob','#e4d8c4'),weight=.6,studs=4.85),
 thief=p(1,24,Y,'brown',('short1',B),[('tunic','#3c3a34'),('breeches','#2e2b28'),('boots',bk)],over=[('cloak','#33352e',2.0)],hat=('hood','#33352e'),stubble=.8,weight=.15,studs=5.3),
)
# a few faces to smile at (Jamie, 29 Dec 20:40: "make some of the people look funny somehow in their face, not many"). Dials past 1 on purpose
def _f(**k):
    M=dict(nosewide='nose/nose-scale-horiz',noselong='nose/nose-scale-vert',nosebig='nose/nose-volume',nosetip='nose/nose-point-width',nosehump='nose/nose-hump',noseout='nose/nose-scale-depth',chinlong='chin/chin-height',chinout='chin/chin-prominent',chinwide='chin/chin-width',ears='ears/*-ear-scale',wings='ears/*-ear-wing',
      eyes='eyes/*-eye-scale',bags='eyes/*-eye-bag',cheeks='cheek/*-cheek-volume',fat='head/head-fat',wide='head/head-scale-horiz',high='head/head-scale-vert',brow='forehead/forehead-scale-vert',mouth='mouth/mouth-scale-horiz',lip='mouth/mouth-lowerlip-volume');o={}
    for a,x in k.items(): o[M[a]+('-incr' if x>0 else '-decr')]=abs(x);o[M[a]+('-decr' if x>0 else '-incr')]=0
    return o
for _i,_k in dict(brimble=dict(nosebig=2,nosewide=1.6,nosetip=1.6,chinlong=-1.4,cheeks=1.2),silas=dict(ears=2.2,wings=2,wide=-1.2,chinwide=-1.2,noselong=1),nib=dict(ears=1.6,wings=1.8,eyes=1.8,mouth=1),moll=dict(cheeks=2.2,fat=1.8,mouth=-1.4,chinlong=-1),percy=dict(chinlong=2.4,chinout=2,brow=1.2,noseout=1),
    hob=dict(noselong=2,nosebig=1.4,nosehump=1.4,lip=1.8,bags=1.6,ears=1.4),edie=dict(chinout=2.2,nosehump=2,noseout=1.8,mouth=1.2)).items(): FOLK[_i]['face']=_f(**_k)
