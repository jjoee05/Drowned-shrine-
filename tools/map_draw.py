"""python3 tools/map_draw.py : the map of the game, in ink on parchment (assets/images/world_map.png, 1024 by 704). Owner: nights. Drawn by these lines: no photograph, no words, no marks.
Where things are (the same numbers as shared/WorldMap.luau, 0..1 across and down): PLACES below. The names, the pins and the fog are laid over it by client/UI/Map."""
import numpy as np,random,math
from PIL import Image,ImageDraw,ImageFilter
W,H,S=1024,704,3
PLACES=dict(road=(.452,.600),lane=(.612,.560),oak=(.372,.440),wood=(.245,.290),glade=(.478,.245),bridge=(.690,.345),church=(.560,.815),cliffs=(.146,.655),dragon=(.868,.215),hall=(.800,.575))
R=random.Random(11)
def nz(shape,f,seed,o=5):
    r=np.random.default_rng(seed);h,w=shape;out=np.zeros(shape,np.float32);a=1;t=0
    for k in range(o):
        g=Image.fromarray((r.random((int(f*2**k*h/w)+3,int(f*2**k)+3))*255).astype('uint8')).resize((w,h),Image.BICUBIC);out+=a*np.asarray(g,np.float32)/255;t+=a;a*=.55
    return out/t
# the sheet
n=nz((H,W),4,1);f=nz((H,W),60,2,3);y,x=np.mgrid[0:H,0:W];e=np.minimum(np.minimum(x,W-1-x)/W*1.45,np.minimum(y,H-1-y)/H);edge=np.clip(1-e/.10,0,1)**1.7
base=np.float32([222,199,152])*(.90+.20*(n-.5)[...,None]*2)*(.97+.06*f[...,None]);base=base*(1-.42*edge[...,None])+np.float32([120,78,38])*(.30*edge[...,None])
for cx,cy,r in((830,560,64),(215,120,48)): # where a mug has stood
    d=np.hypot(x-cx,(y-cy)*1.03);base-=np.exp(-((d-r)/2.6)**2)[...,None]*np.float32([26,34,40])*(.35+.8*nz((H,W),9,5+cx))[...,None]
for fx in(W/3,2*W/3):base-=(np.exp(-((x-fx)/1.6)**2)*16-np.exp(-((x-fx-3)/2)**2)*9)[...,None]
base-=(np.exp(-((y-H/2)/1.6)**2)*14-np.exp(-((y-H/2-3)/2)**2)*8)[...,None]
# the ink
I=Image.new('L',(W*S,H*S),0);D=ImageDraw.Draw(I);WA=Image.new('L',(W*S,H*S),0);DW=ImageDraw.Draw(WA);GR=Image.new('L',(W*S,H*S),0);DG=ImageDraw.Draw(GR);BL=Image.new('L',(W*S,H*S),0);DB=ImageDraw.Draw(BL);CUT=[]
def ln(p,w=1.5,a=235,j=.5,d=None): # a stroke of a pen that is pressed and let go
    q=[];
    for i in range(len(p)-1):
        (x0,y0),(x1,y1)=p[i],p[i+1];m=max(1,int(math.hypot(x1-x0,y1-y0)/5))
        for k in range(m):q.append((x0+(x1-x0)*k/m+R.uniform(-j,j),y0+(y1-y0)*k/m+R.uniform(-j,j)))
    q.append(p[-1])
    for i in range(len(q)-1):
        u=i/max(1,len(q)-1);ww=w*(.65+.5*math.sin(min(1,u*1.15)*math.pi)+R.uniform(-.1,.1));(d or D).line([(q[i][0]*S,q[i][1]*S),(q[i+1][0]*S,q[i+1][1]*S)],fill=a,width=max(1,round(ww*S)))
def hide(p): # paper again, so that what stands in front covers what is behind
    for im,dr in((I,D),(GR,DG)):dr.polygon([(a*S,b*S) for a,b in p],fill=0)
def wash(p,a=90,d=None):(d or DG).polygon([(u*S,v*S) for u,v in p],fill=a)
def curve(p,n=14):
    q=[];P=[p[0]]+list(p)+[p[-1]]
    for i in range(1,len(P)-2):
        for k in range(n):
            t=k/n;q.append(tuple(.5*((2*P[i][c])+(-P[i-1][c]+P[i+1][c])*t+(2*P[i-1][c]-5*P[i][c]+4*P[i+1][c]-P[i+2][c])*t*t+(-P[i-1][c]+3*P[i][c]-3*P[i+1][c]+P[i+2][c])*t**3) for c in(0,1)))
    q.append(p[-1]);return q
at=lambda k:(PLACES[k][0]*W,PLACES[k][1]*H)
# the coast, and the sea with its combed lines
coast=curve([(58,-10),(96,90),(66,190),(120,290),(104,380),(168,430),(176,500),(120,560),(196,610),(300,600),(372,650),(430,714)],22)
wash([(-10,-10)]+coast+[(-10,714)],120,DB);ln(coast,2.6)
for k,off in enumerate((7,15,25,38)):
    ln([(a-off*1.1,b+off*.35) for a,b in coast],1.0,150-24*k,.8)
for _ in range(34):
    a,b=R.uniform(10,330),R.uniform(20,690);c=min(coast,key=lambda q:abs(q[1]-b))
    if a<c[0]-60:ln(curve([(a-9,b),(a-4,b-3),(a,b),(a+5,b-3),(a+10,b)],5),1.1,150,.2)
# the river: out of the mountains, through the gorge, past the church in its marsh, to the sea
river=curve([(812,196),(770,232),(712,238),(704,268),(700,300),(742,345),(736,410),(712,470),(660,520),(600,548),(520,590),(470,640),(452,714)],20)
for s in(-1,1):ln([(a+s*(3+3.2*i/len(river)),b+s*1.2) for i,(a,b) in enumerate(river)],1.5,220,.5)
DB.line([(a*S,b*S) for a,b in river],fill=120,width=8*S)
def fir(a,b,h,w=1.2):
    hide([(a,b-h),(a-h*.34,b),(a+h*.34,b)]);wash([(a,b-h),(a-h*.3,b-1),(a+h*.3,b-1)],R.randint(60,110))
    for s in(-1,1):
        q=[(a,b-h)]
        for i in range(1,5):q+=[(a+s*h*.082*i,b-h+h*.235*i),(a+s*h*.045*i,b-h+h*.215*i)]
        ln(q,w,225,.35)
    ln([(a,b),(a,b+h*.13)],w*1.5)
    for i in range(3):ln([(a+h*.05,b-h*(.2+.2*i)),(a+h*(.22-.05*i),b-h*(.12+.2*i))],.8,170,.2)
def round_(a,b,r,w=1.2,t=90):
    p=[(a+math.cos(q)*r*(1+.13*math.sin(q*6+a)),b-r*.9+math.sin(q)*r*.86*(1+.1*math.sin(q*5+b))) for q in np.linspace(0,2*math.pi,26)];hide(p);wash(p,t);ln(p,w,225,.5);ln([(a,b-r*.5),(a,b+r*.45)],w*2.1);ln([(a,b-r*.5),(a-r*.35,b-r*.95)],w*.9);ln([(a,b-r*.6),(a+r*.3,b-r*1.1)],w*.9)
    for i in range(5):q=R.uniform(-.4,1.2);ln([(a+math.cos(q)*r*.45,b-r*.9+math.sin(q)*r*.45),(a+math.cos(q)*r*.78,b-r*.9+math.sin(q)*r*.7)],.8,160,.2)
def peak(a,b,h,w,snow=True):
    l=curve([(a-w,b),(a-w*.62,b-h*.36),(a-w*.4,b-h*.5),(a-w*.14,b-h*.9),(a,b-h)],6);r=curve([(a,b-h),(a+w*.2,b-h*.74),(a+w*.36,b-h*.56),(a+w*.68,b-h*.25),(a+w,b)],6);hide(l+r);ln(l,1.9);ln(r,1.9);m=curve([(a,b-h),(a+w*.05,b-h*.7),(a-w*.05,b-h*.45),(a+w*.1,b-h*.1)],6);ln(m,1.2,200);wash(r+m[::-1],120)
    for i in range(11):t=(i+1)/12;u=r[int(t*(len(r)-1))];v=m[int(t*(len(m)-1))];ln([u,(u[0]+(v[0]-u[0])*R.uniform(.45,.9),u[1]+h*.07)],.9,180,.3)
# mountains in the north-east, the dragon's the highest, with his smoke
for a,b,h,w in((742,120,58,46),(800,105,76,58),(968,120,80,60),(1000,190,60,50),(790,178,66,52),(950,206,74,56)):peak(a,b,h,w)
mx,my=at('dragon');peak(mx,my+34,118,78)
for s in range(3):ln(curve([(mx+2+s*3,my-86),(mx+14+s*5,my-104),(mx+2+s*7,my-120),(mx+20+s*9,my-138)],8),1.3,170,.6)
hide([(mx-9,my+22),(mx-2,my+8),(mx+8,my+12),(mx+11,my+24)]);ln([(mx-9,my+22),(mx-2,my+8),(mx+8,my+12),(mx+11,my+24)],1.6);wash([(mx-8,my+22),(mx-2,my+10),(mx+7,my+13),(mx+10,my+23)],255)
# the forest: thick in the north-west where the wood walks, thinner along the road
T=[]
def clear(a,b,extra=0):
    for k,r in dict(road=34,lane=74,oak=46,wood=34,glade=52,bridge=54,church=62,cliffs=52,dragon=90).items():
        p=at(k)
        if math.hypot((a-p[0]),(b-p[1])*1.15)<r+extra:return False
    return min(math.hypot(a-q[0],b-q[1]) for q in river[::4])>17 and min(math.hypot(a-q[0],b-q[1]) for q in coast[::4])>20 and a>min(coast,key=lambda q:abs(q[1]-b))[0] and not(a>705 and b<235)
tries=0
while len(T)<215 and tries<9000:
    tries+=1;a,b=R.uniform(110,990),R.uniform(54,672);d=math.exp(-((a-300)/190)**2-((b-240)/150)**2)*1.5+math.exp(-((a-430)/150)**2-((b-430)/90)**2)*.55+.10
    if R.random()<d and clear(a,b) and all(math.hypot(a-t[0],(b-t[1])*1.4)>13 for t in T):T.append((a,b))
# roads first: a broken line, as on every old map
ROADS=[[at('lane'),(566,424),at('road'),(430,414),(372,402),(300,424),(226,452),(186,470),at('cliffs')],[(430,414),(398,372),at('oak'),(352,262),(300,236),at('wood')],[at('oak'),(420,262),(452,214),at('glade')],[at('lane'),(650,352),(676,300),at('bridge'),(752,214),(800,196),(840,186),at('dragon')],[at('lane'),(628,446),(604,500),at('church')]]
for r in ROADS:
    q=curve(r,26)
    for i in range(0,len(q)-3,5):ln(q[i:i+4],2.0,210,.35)
T.sort(key=lambda t:t[1])
for a,b in T:
    if R.random()<.72 if a<430 else R.random()<.4:fir(a,b,R.uniform(19,29))
    else:round_(a,b,R.uniform(7.5,11))
# the oak: one tree far too big
a,b=at('oak')
for i,(u,v,r) in enumerate(((-22,-26,15),(20,-28,16),(-8,-42,19),(9,-44,17),(0,-27,17))):round_(a+u,b+v+14,r,1.5,110)
hide([(a-7,b+10),(a-4,b-22),(a+5,b-22),(a+8,b+10)]);ln(curve([(a-15,b+14),(a-7,b+7),(a-4,b-20)],8),2);ln(curve([(a+16,b+14),(a+8,b+7),(a+5,b-20)],8),2)
for s in(-.3,.1,.5):ln([(a+s*9,b+5),(a+s*7,b-17)],1,200)
# the walking wood: pale trees with faces of roots
a,b=at('wood')
for u,v,h in((-26,8,40),(4,14,52),(29,6,38)):
    hide([(a+u-4,b+v),(a+u-2,b+v-h),(a+u+2,b+v-h),(a+u+4,b+v)]);ln([(a+u-4,b+v),(a+u-2,b+v-h*.7)],1.6);ln([(a+u+4,b+v),(a+u+2,b+v-h*.7)],1.6)
    for s in(-1,1):
        for q in(.62,.8):ln(curve([(a+u,b+v-h*q),(a+u+s*h*.2,b+v-h*(q+.12)),(a+u+s*h*.3,b+v-h*(q+.34))],6),1.3)
        ln(curve([(a+u+s*3,b+v-2),(a+u+s*9,b+v+2),(a+u+s*13,b+v+7)],6),1.4)
# the glade: a ring of trees, a pool, one star in it
a,b=at('glade')
for q in np.linspace(.2,2*math.pi+.2,13)[:-1]:
    if q>1.3 and q<1.9:continue
    (round_ if int(q*7)%2 else lambda u,v,r:fir(u,v,r*2.3))(a+math.cos(q)*44,b+math.sin(q)*27+5,8.5)
p=[(a+math.cos(q)*23,b+6+math.sin(q)*11) for q in np.linspace(0,2*math.pi,30)];hide(p);ln(p,1.7);wash(p,120,DB)
for q in range(4):c=q*math.pi/4;ln([(a-math.cos(c)*(6 if q%2 else 9),b+6-math.sin(c)*(4 if q%2 else 6)),(a+math.cos(c)*(6 if q%2 else 9),b+6+math.sin(c)*(4 if q%2 else 6))],1.2,230,.1)
# the gorge and the rope bridge
a,b=at('bridge')
for s in(-1,1):
    c=curve([(a+s*18,b-36),(a+s*13,b-16),(a+s*19,b+2),(a+s*14,b+20),(a+s*22,b+40)],8);ln(c,2)
    for i in range(0,len(c),3):ln([c[i],(c[i][0]+s*R.uniform(7,13),c[i][1]+2)],1,190,.3)
for v in(-4,4):ln(curve([(a-21,b+v-3),(a,b+v+4),(a+21,b+v-3)],8),1.8)
for i in range(9):t=-18+i*4.5;ln([(a+t,b-6+6*(1-(t/20)**2)),(a+t,b+3+6*(1-(t/20)**2))],1.2,220,.1)
for s in(-21,21):ln([(a+s,b-15),(a+s,b+7)],2.4)
# the drowned church
a,b=at('church')
hide([(a-36,b+14),(a-36,b-12),(a-22,b-28),(a-8,b-28),(a-8,b-56),(a+2,b-74),(a+12,b-56),(a+12,b-26),(a+34,b-26),(a+38,b+14)])
ln([(a-34,b+12),(a-34,b-12),(a-22,b-27),(a-9,b-12),(a-9,b+12)],1.8);ln([(a-9,b-8),(a-9,b-54),(a+2,b-74),(a+12,b-54),(a+12,b+12)],1.9);ln([(a-9,b-54),(a+12,b-54)],1.4);ln([(a-22,b-27),(a-9,b-27)],1.6);ln([(a+12,b-25),(a+22,b-26),(a+26,b-20),(a+31,b-27),(a+35,b-22),(a+35,b+12)],1.7);wash([(a+2,b-74),(a+12,b-54),(a+12,b+12),(a+2,b+12)],110)
ln(curve([(a-3,b-34),(a-3,b-42),(a+2,b-47),(a+6,b-42),(a+6,b-34)],5),1.3);ln([(a-3,b-34),(a+6,b-34)],1.1)
for u in(-26,-17,20,28):ln(curve([(a+u-3,b+5),(a+u-3,b-5),(a+u,b-10),(a+u+3,b-5),(a+u+3,b+5)],4),1.1)
ln([(a+2,b-74),(a+2,b-86)],1.5);ln(curve([(a-4,b-84),(a+2,b-82),(a+8,b-87)],4),1.5)
for k in range(5):
    w=58-5*k;v=b+13+k*5;ln(curve([(a-w+i*w/4,v+(1.8 if i%2 else -1.4)) for i in range(9)],4),1.2,210-25*k,.2)
wash([(a-60,b+10),(a+60,b+10),(a+40,b+38),(a-40,b+38)],70,DB)
# the cliffs, with something's nest on top
a,b=at('cliffs')
hide([(a-34,b+20),(a-26,b-34),(a+40,b-40),(a+52,b+14)]);ln(curve([(a-30,b+24),(a-22,b+2),(a-28,b-18),(a-18,b-36)],8),2.2);ln(curve([(a-18,b-36),(a+8,b-40),(a+34,b-34),(a+50,b-14)],8),1.9)
for i in range(8):u=a-22+i*8;ln(curve([(u,b-34+abs(i-3)),(u-3,b-14),(u+1,b+4),(u-3,b+22-i)],6),1.2,210)
ln(curve([(a-2,b-41),(a+8,b-36),(a+19,b-41)],6),2)
for i in range(7):ln([(a-4+i*3.6,b-43+R.uniform(-2,2)),(a+R.uniform(2,16),b-37)],1,220,.2)
for s in(-1,1):ln(curve([(a+8,b-60),(a+8+s*9,b-67),(a+8+s*19,b-60)],6),1.7)
# Lantern Lane: two rows of crooked houses
a,b=at('lane')
def house(u,v,w,h,c):
    g=R.uniform(-2,2);roof=h*.55;hide([(u-w/2-2,v),(u-w/2-2,v-h),(u+g,v-h-roof),(u+w/2+2,v-h),(u+w/2+2,v)]);ln([(u-w/2,v),(u-w/2+g*.3,v-h)],1.6);ln([(u+w/2,v),(u+w/2+g*.3,v-h)],1.6);ln([(u-w/2-3,v-h+2),(u+g,v-h-roof),(u+w/2+3,v-h+2)],1.9);wash([(u-w/2-3,v-h+2),(u+g,v-h-roof),(u+w/2+3,v-h+2)],130);ln([(u-w/2,v),(u+w/2,v)],1.5)
    ln([(u-1.5,v),(u-1.5,v-h*.5),(u+2.5,v-h*.5),(u+2.5,v)],1.1)
    for q in(-.28,.3):ln([(u+w*q-1.6,v-h*.62),(u+w*q+1.6,v-h*.62),(u+w*q+1.6,v-h*.88),(u+w*q-1.6,v-h*.88),(u+w*q-1.6,v-h*.62)],.9,210,.1)
    if c:ln([(u+w*.22,v-h-roof*.55),(u+w*.22,v-h-roof*1.2),(u+w*.36,v-h-roof*1.2),(u+w*.36,v-h-roof*.3)],1.3)
for i,(u,h) in enumerate(((-56,15),(-38,18),(-20,14),(-3,19),(15,16),(33,18),(50,14))):house(a+u,b-9-abs(u)*.04,15,h,i%2)
for i,(u,h) in enumerate(((-48,15),(-29,17),(28,20),(46,15))):house(a+u,b+27-abs(u)*.03,16,h,(i+1)%2)
for u in(-10,8):ln([(a+u,b+18),(a+u,b+4),(a+u+4,b+3)],1.3);ln([(a+u+3,b+4),(a+u+3,b+8),(a+u+6,b+8),(a+u+6,b+4)],1.1)
# our cart on the road
a,b=at('road')
hide([(a-16,b+8),(a-16,b-20),(a+16,b-20),(a+16,b+8)]);ln([(a-13,b-3),(a+13,b-3),(a+11,b+4),(a-11,b+4),(a-13,b-3)],1.7)
for s in(-7,7):ln([(a+s+math.cos(q)*5,b+6+math.sin(q)*5) for q in np.linspace(0,2*math.pi,14)],1.5,235,.2)
ln([(a-11,b-3),(a-11,b-18)],1.5);ln([(a+11,b-3),(a+11,b-18)],1.5);ln(curve([(a-15,b-16),(a-8,b-20),(a,b-18),(a+8,b-20),(a+15,b-16)],6),1.7);ln([(a-15,b-16),(a-15,b-13)],1.3);ln([(a+15,b-16),(a+15,b-13)],1.3)
# hills, reeds, a rose of the winds
for _ in range(46):
    u,v=R.uniform(470,985),R.uniform(330,660)
    if clear(u,v,6) and all(math.hypot(u-t[0],v-t[1])>24 for t in T):ln(curve([(u-12,v),(u-3,v-7),(u+7,v-5),(u+14,v+1)],6),1.3,190);ln([(u+3,v-4),(u+8,v)],.9,150);T.append((u,v))
cx,cy=918,586
for q in range(8):
    c=q*math.pi/4;r=44 if q%2==0 else 25;n=c+math.pi/2;ln([(cx+math.cos(n)*5,cy+math.sin(n)*5),(cx+math.cos(c)*r,cy+math.sin(c)*r),(cx-math.cos(n)*5,cy-math.sin(n)*5)],1.5)
    wash([(cx,cy),(cx+math.cos(n)*5,cy+math.sin(n)*5),(cx+math.cos(c)*r,cy+math.sin(c)*r)],170)
for r in(13,31):ln([(cx+math.cos(q)*r,cy+math.sin(q)*r) for q in np.linspace(0,2*math.pi,46)],1.2,220,.2)
ln([(cx-5,cy-50),(cx,cy-60),(cx+5,cy-50)],1.9)
# the Guild Hall over the river: one long roof, two gables, a lantern on the ridge, many windows; its road and its own small bridge (drawn last, with a pen of its own, so that nothing else on the sheet moves)
R=random.Random(23);a,b=at('hall')
q=curve([(686,392),(716,404),(760,416),(a-6,b+30)],16)
for i in range(0,len(q)-3,5):ln(q[i:i+4],2.0,210,.35)
for s in(-4,4):ln(curve([(724,402+s),(738,399+s),(752,408+s)],6),1.6)
hide([(a-50,b+20),(a-50,b-14),(a-38,b-42),(a+38,b-42),(a+50,b-14),(a+50,b+20)])
ln([(a-44,b+18),(a-44,b-12)],1.9);ln([(a+44,b+18),(a+44,b-12)],1.9);ln([(a-46,b+18),(a+46,b+18)],1.7)
ln([(a-50,b-10),(a-36,b-38),(a+36,b-38),(a+50,b-10),(a-50,b-10)],2);wash([(a-48,b-11),(a-35,b-37),(a+35,b-37),(a+48,b-11)],110)
for i in range(11):u=-40+i*8;ln([(a+u*.84,b-36),(a+u*1.08,b-12)],.9,130,.3)
hide([(a-13,b+18),(a-13,b-16),(a,b-36),(a+13,b-16),(a+13,b+18)]);ln([(a-12,b+18),(a-12,b-14)],1.8);ln([(a+12,b+18),(a+12,b-14)],1.8);ln([(a-16,b-11),(a,b-35),(a+16,b-11)],1.9)
ln(curve([(a-6,b+18),(a-6,b+4),(a,b-3),(a+6,b+4),(a+6,b+18)],6),1.6);ln([(a,b-2),(a,b+18)],1,200,.2);ln([(a-3+3*math.cos(t),b-15+3*math.sin(t)) if False else (a+3.4*math.cos(t),b-15+3.4*math.sin(t)) for t in np.linspace(0,2*math.pi,12)],1.1,220,.1)
for u in(-35,-24,24,35):ln(curve([(a+u-3,b+10),(a+u-3,b-1),(a+u,b-5),(a+u+3,b-1),(a+u+3,b+10)],4),1.2);ln([(a+u-3,b+10),(a+u+3,b+10)],1.1)
hide([(a-5,b-38),(a-5,b-50),(a,b-58),(a+5,b-50),(a+5,b-38)]);ln([(a-4,b-38),(a-4,b-49)],1.4);ln([(a+4,b-38),(a+4,b-49)],1.4);ln([(a-7,b-48),(a,b-58),(a+7,b-48),(a-7,b-48)],1.5);ln([(a,b-58),(a,b-66)],1.3)
for s in(-1,1):ln([(a+s*26,b-38),(a+s*26,b-48),(a+s*31,b-48),(a+s*31,b-38)],1.4)
# a frame ruled by hand
for m,w in((20,2.2),(27,1)):ln([(m,m),(W-m,m),(W-m,H-m),(m,H-m),(m,m)],w,210,.6)
dn=lambda im,b=0:np.asarray(im.filter(ImageFilter.GaussianBlur(b*S)) if b else im).reshape(H,S,W,S).mean((1,3)).astype(np.float32)/255
ink=dn(I,.18)*(.78+.34*nz((H,W),90,8,2));g=dn(GR,1.1)*(.7+.6*nz((H,W),20,9,3));bl=dn(BL,2.4)*(.65+.7*nz((H,W),14,10,4))
o=base*(1-.34*g[...,None])+np.float32([116,94,52])*.34*g[...,None];o=o*(1-.50*bl[...,None])+np.float32([92,122,122])*.50*bl[...,None];k=np.clip(ink,0,1)[...,None];o=o*(1-k)+np.float32([46,28,20])*k
Image.fromarray(np.clip(o,0,255).astype('uint8')).save('assets/images/world_map.png',optimize=True)
# the fog over what nobody has told us of: ink and water spilt on the sheet, darker than the paper, soft, with the tide-lines a wash leaves as it dries (assets/images/map_fog.png, 512 by 384)
FW,FH=512,384;y,x=np.mgrid[0:FH,0:FW];n=nz((FH,FW),3,31,5);m=nz((FH,FW),9,32,5);f=nz((FH,FW),70,33,2)
d=np.hypot((x-FW/2)/(FW*.47),(y-FH/2)/(FH*.47))+.62*(n-.5)+.22*(m-.5);a=np.clip((1.02-d)/.46,0,1);a=a*a*(3-2*a)
rim=np.exp(-((d-.86)/.035)**2)*.5+np.exp(-((d-.64-.1*(m-.5))/.03)**2)*.28;dens=np.clip(a*(.80+.34*(m-.5))+rim*.30,0,.96)
c=np.float32([92,76,62])*(1-.0)+np.float32([62,58,52])*(n-.5)[...,None]*.9;c=c*(.86+.28*m[...,None])*(1-.28*rim[...,None])+(f[...,None]-.5)*9
edge=np.clip(np.minimum(np.minimum(x,FW-1-x),np.minimum(y,FH-1-y))/30,0,1);Image.fromarray(np.dstack([np.clip(c,0,255),dens*edge*255]).astype('uint8'),'RGBA').save('assets/images/map_fog.png',optimize=True)
