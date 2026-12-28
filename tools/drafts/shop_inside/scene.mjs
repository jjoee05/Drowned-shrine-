// THE INSIDE OF THE WAND SHOP: draft layout. One building, six steps, nothing is ever swapped.
// 1 Front Shop  2 Back Workshop  3 Upstairs  4 Vault  5 Gallery  6 Crown.   `from`/`to` = steps in which a thing exists.
import * as K from './lib.mjs';
const {box,bb,beam,turn,post,quad,prop,light,mark,wall,surround,gothic,planks,flags,bay,rail,spiral,block,floor2,withCtx,SIDE,r,R,pick,rot,marks}=K;
const {sin,cos,PI,abs,min,max,hypot,round,tan}=Math,D=PI/180;
const st=(from,o,fn)=>withCtx({from,to:6,side:0,late:0,...o},fn),side=(s,fn)=>withCtx({side:SIDE[s]},fn),late=(l,fn)=>withCtx({late:l},fn);
// shell, from world/lib/shop_front.luau
export const SH={x0:-15,x1:15,gh:13.2,door:-8,bay:{x:5,w:11},in:14.4,back:24.4,up:13.8,eave:21.2,cellar:-12.9};
const C={wal:'#5d3d28',dk:'#3f2a1d',oak:'#8a6442',hon:'#b08a5a',teal:'#33594d',teal2:'#27463d',plas:'#b99f74',vel:'#7c1526',brass:'#c79a45',iron:'#37312e',stone:'#8b8478',dstone:'#6a645b',goth:'#2f221b',goth2:'#241a15'};
const STAIR=[10.3,19.6],SR=4.1;
const lamp=(p,pow=46,o={})=>{prop('lantern_hang',p,r(0,90),o.s||1);light([p[0],p[1]-2.2*(o.s||1),p[2]],'honey',pow,{rad:.5,glow:1.1})};
const cand=(p,pow=16,s=1)=>{prop('candle_cluster',p,r(0,360),s);light([p[0],p[1]+1.1*s,p[2]],'candle',pow,{glow:.7})};
const person=(p,face,g,c,o={})=>prop('customer',p,face,o.s||1,{groups:g,colors:c});
const slim=(k,f='coat')=>({head:k,face:k+'_'+pick(['hook','snub','bulb']),brow:'soft',lips:'bare',hair:'short',hairtop:'short',fit:f+'_slim',outfit:f});

/* ================================================================ 1. THE FRONT SHOP: day one */
K.reseed(101);
st(1,{},()=>{
 // floor: wide old boards, worn pale from the door to the till; the stair well is left open (grated until the vault is dug)
 planks(-14.4,14.4,1,24.2,0,C.wal,{cols:['#6b4830','#5d3d28','#744f35','#664330'],holes:[{x:STAIR[0],z:STAIR[1],r:SR+.15}]});
 floor2(-14.4,14.4,.6,24.4,0,[{x:STAIR[0],z:STAIR[1],r:SR,from:4}]);
 bb(-10.4,-5.6,0,.12,1.2,3.6,'fabric','#4a3a2c'); // doormat
 // walls: painted panelling below, plaster above
 const E1=[{a:9.3,b:14.9,y0:0,y1:6.6,arch:3.6}];
 side('W',()=>{wall('z',-14.7,0,24.8,0,13.2,.6,[],'plaster',C.plas)});
 side('E',()=>{wall('z',14.7,0,24.8,0,13.2,.6,E1,'plaster',C.plas);
  withCtx({to:4},()=>{for(let y=0;y<10;y+=.42){const h={a:9.3,b:14.9,y1:6.6,arch:3.6};for(let z=9.3-(round(y/.42)%2)*.6;z<14.9;z+=1.2){const a=max(9.3,z),b=min(14.9,z+1.15);if(b-a<.15||y+.2>K.archTop(h,(a+b)/2)-.1)continue;box([14.72+r(-.05,.05),y+.2,(a+b)/2],[.4,.37,b-a-.04],'brick',pick(['#7a4f3f','#6d4537','#855845']),{only:['-x','+x'],seg:3})}}block(14.4,15,9.3,14.9,0,10,'bricked arch');quad([14.95,0,14.9],[14.95,0,9.3],[14.95,10,9.3],[14.95,10,14.9],'plain','#1a1512')})});
 side('E',()=>surround('z',14.7,E1[0],.55,.95,'wood',C.wal));
 // wainscot on every wall
 const wains=(ax,c,u0,u1,inn,skip=[])=>{for(let u=u0;u<u1-.3;u+=2.35){const b=min(u1,u+2.35);if(skip.some(s=>b>s[0]&&u<s[1]))continue;const P=(uu,y,f)=>ax=='x'?[uu,y,c+f*inn]:[c+f*inn,y,uu],Z=(w,h,d)=>ax=='x'?[w,h,d]:[d,h,w];box(P((u+b)/2,1.9,.06),Z(b-u,3.8,.12),'wood',C.teal,{vary:.05});box(P((u+b)/2,2,.15),Z(b-u-.7,2.5,.09),'wood',C.teal2,{vary:.05});box(P((u+b)/2,3.9,.16),Z(b-u,.25,.34),'wood',C.wal);box(P((u+b)/2,.28,.14),Z(b-u,.56,.28),'wood',C.wal)}};
 side('E',()=>{wains('z',14.4,1,2.2,-1);wains('z',14.4,15.4,24,-1)});
 side('S',()=>{ // the street wall, exactly the front chat's openings
  const H=[{a:-10.5,b:-5.5,y0:0,y1:8.5},{a:-.5,b:10.5,y0:2.8,y1:10.6}];
  wall('x',.5,-15,15,0,13.2,1,H,'plaster',C.plas);wains('x',1,-14.4,-10.9,1);wains('x',1,-5,-.9,1);wains('x',1,11,14.4,1);
  bb(-.5,10.5,0,2.75,-2.5,0,'wood',C.wal);bb(-.9,10.9,2.7,2.95,-2.7,1.6,'wood',C.teal);for(let i=0;i<5;i++)bb(-.4+i*2.2,1.6+i*2.2,.4,2.4,1,1.12,'wood',C.teal2);
  gothic('x',-2.4,{a:-.3,b:10.3,y0:2.95,y1:10.4},1,{n:4,frame:'wood',color:C.teal,step:1.15,pow:11,bars:2,accent:['#c98a3a','#7c2b35'],accentP:.05});bb(-.5,10.5,10.6,11.2,-2.7,0,'wood',C.wal);
  for(const x of[-.5,10.5])bb(x-.12,x+.12,2.9,10.6,-2.4,0,'wood',C.teal);surround('x',.5,{a:-10.5,b:-5.5,y0:0,y1:8.5},.55,1.5,'wood',C.teal,.1);
  prop('door_shop',[-10.45,.02,.9],-72,1,{colors:{paint:'#3f6d58'}});light([-8,5,.4],'dusk',22,{n:[0,0,1],rad:1.6})});
 // outer face of the front, simple: the front chat owns the real one
 side('S',()=>{for(const x of[-14.6,-11.3,-4.7,-1.1,11.1,14.6])bb(x-.4,x+.4,0,13.2,-.4,.05,'wood','#54402f');bb(-15.2,15.2,12.3,13.2,-.6,.1,'wood','#54402f')});
 withCtx({side:0,to:6},()=>{ // back wall with the arch to the workshop, straight across from the street door
  wall('x',24.4,-15,15,0,13.2,.8,[{a:-10.8,b:-5.2,y0:0,y1:6.4,arch:3.6}],'plaster',C.plas);surround('x',24.4,{a:-10.8,b:-5.2,y0:0,y1:6.4,arch:3.6},.7,1.1,'wood',C.wal);wains('x',24,-14.4,-11.3,-1)});
 st(1,{to:1},()=>{ // day one: boarded up, with a draught and a light behind it
  block(-10.8,-5.2,24,24.8,0,10,'boarded arch');quad([-5.2,0,24.7],[-10.8,0,24.7],[-10.8,10,24.7],[-5.2,10,24.7],'plain','#120d0b');
  for(let i=0;i<9;i++)box([-8+r(-.2,.2),.75+i*1.05,24-(i%2)*.12],[6.2+r(-.3,.7),.86,.16],'plank',pick(['#77684f','#8a7a62','#6c5f4a']),{rz:r(-5,5),seg:2});box([-8,5.2,23.7],[3.4,1.1,.12],'wood','#5d4a34',{rz:-4});
  prop('workbench',[-11.2,0,22.4],0,.95,{solid:0});prop('tool_rack',[-13.9,5,22.9],0,1.2);prop('axe',[-13.3,0,20.8],40,.8);prop('table_round',[-7.3,0,22.4],0,.95,{solid:0});prop('jar_samples',[-7.9,2.9,22.6],0,1);prop('wandbox_open',[-6.7,2.9,22.1],70,.8);
  prop('stove',[-3.4,0,22.3],0,.95,{solid:0});light([-3.4,1.8,20.4],'fire',20,{glow:.9});cand([-9.4,3.25,22.8],20);
  prop('crate',[-13.5,0,18.7],14,.8);prop('barrel_wands',[-12.7,0,19.7],0,.8,{solid:0})});
 // ceiling and its beams; the back half comes OUT when the upstairs is built
 withCtx({side:SIDE.CEIL},()=>{for(const z of[1.6,6.6])beam([-14.4,12.3,z],[14.4,12.3,z],.8,1,'wood',C.wal);beam([-14.4,12.1,12.2],[14.4,12.1,12.2],1.1,1.5,'wood',C.wal);
  for(let x=-13.5;x<14.4;x+=2.7)beam([x,12.9,1],[x,12.9,12],.45,.55,'wood',C.oak);bb(-14.4,14.4,13.15,13.3,-1,12.2,'plank',C.oak,{only:['-y','+y']})});
 withCtx({side:SIDE.CEIL,to:2},()=>{beam([-14.4,12.3,18.2],[14.4,12.3,18.2],.8,1,'wood',C.wal);for(let x=-13.5;x<14.4;x+=2.7)beam([x,12.9,12.6],[x,12.9,24],.45,.55,'wood',C.oak);bb(-14.4,14.4,13.15,13.3,12.2,24.2,'plank',C.oak,{only:['-y','+y']});
  for(let i=0;i<6;i++)box([STAIR[0],13.05,16.4+i*1.25],[8.6,.14,.95],'plank',pick(['#77684f','#8a7a62','#6c5f4a']),{ry:r(-4,4)})}); // the stair ends at a boarded hatch
 // posts either side of the counter hold the big beam
 for(const x of[-5.9,7.9]){prop('column_carved',[x,0,14],0,[.72,.96,.72]);block(x-.6,x+.6,13.4,14.6,0,12,'post')}
 // the counter: never moves, from the first sale to the last
 prop('counter_carved',[1,0,14],0,1,{solid:0});prop('till',[3.9,3.4,14.2],180,1);prop('ledger',[1,3.42,14.5],170,.9);prop('quill_ink',[2.3,3.42,14.6],0,.9);prop('scales',[-3.8,3.42,14],20,.85);prop('wand_cushion',[-1.7,3.42,13.6],0,.9);prop('wand_f',[-1.7,3.75,14.7],180,.62);prop('counter_bell',[-.3,3.42,13.3],0,.9);prop('truth_candle',[5.6,3.42,13.8],0,1);light([5.6,5.1,13.8],'candle',14,{glow:.6});prop('mug',[6.4,3.42,14.7],50,.8);
 prop('stool',[2.6,0,16.7],0,1);
 // what every customer faces while they wait: a wall of boxes
 bay([-2.3,0,23.95],0,5.2,11.4,{fill:.93,color:C.teal2,trim:C.teal,grow:1});bay([3.1,0,23.95],0,5.2,11.4,{fill:.93,color:C.teal2,trim:C.teal,grow:1});
 withCtx({from:2},()=>0);
 side('W',()=>{for(let i=0;i<4;i++)bay([-14.35,0,4.9+i*5.0],-90,4.9,11.4,{fill:.92,color:C.teal2,trim:C.teal,grow:1});prop('ladder_rail',[-12.6,0,9.2],-90,1);beam([-12.6,11.3,2.6],[-12.6,11.3,22],.14,.14,'metal',C.brass)});
 // the hearth, under the front chat's chimney (x 11.5, z 5.3), and Ambrose's chair
 side('E',()=>{const X=14.4,Z=5.5;block(12,14.4,2.2,8.8,0,12,'hearth');for(const z of[Z-2.6,Z+2.6])for(let y=0;y<5.6;y+=.7)bb(X-2.1+r(-.04,.04),X,y,y+.66,z-.65,z+.65,'stone',pick(['#8b8478','#7d766a','#968e80']),{seg:2});
  bb(X-2.6,X,5.6,6.3,Z-3.6,Z+3.6,'wood',C.wal);bb(X-2.75,X,6.3,6.55,Z-3.8,Z+3.8,'wood',C.dk);for(let y=0;y<9;y++)for(let i=0;i<5;i++){const w=3.6-y*.16;bb(X-1.5,X,6.6+y*.72,7.25+y*.72,Z-w+i*w*.4,Z-w+(i+1)*w*.4-.04,'brick',pick(['#7a4f3f','#6d4537','#855845']),{seg:2,only:['-x','+z','-z']})}
  bb(X-.25,X,0,5.6,Z-2,Z+2,'brick','#2a1f1b');bb(X-3.3,X,0,.25,Z-3.3,Z+3.3,'stone','#6f675b');for(let i=0;i<4;i++)turn([X-1.2,.7+(i>2?.5:0),Z-1.2],[[.28,0],[.28,2.4]],'wood','#3a2a20',{rx:90,ry:r(-14,14),n:8});for(let i=0;i<9;i++)box([X-1.1+r(-.4,.4),.55+r(0,.5),Z+r(-1,1)],[.32,.25,.32],'neon',pick(['#ff7a2a','#d2501a','#ffab4a']),{rx:r(0,90),ry:r(0,90)});light([X-1.9,1.9,Z],'fire',62,{rad:.8,glow:1.6});
  prop('clock_wall',[X-1.55,9.6,Z],90,1.1);prop('teapot_set',[X-1.5,6.56,Z+1.6],-90,.8);prop('certificate_frame',[X-1.55,6.7,Z-1.4],90,.8);cand([X-1.5,6.56,Z-2.7],12,.8)});
 prop('armchair',[10.3,0,9.0],20,.95,{solid:-.3,colors:{}});prop('table_round',[7.9,0,4.4],0,[.55,.72,.55]);prop('mug',[7.9,2.18,4.4],0,.9);prop('book_open',[8.2,2.18,4.0],30,.7);
 prop('shop_rug',[1,.02,8.2],0,[1.05,1,1.1]);
 // in the bay: three wands on show to the street and to the queue
 for(const[x,w]of[[2,'wand_a'],[5,'wand_g'],[8,'wand_c']]){prop('wand_cushion',[x,2.95,-.9],0,1);prop(w,[x,3.32,.4],0,.7)}prop('plant_pot',[9.9,2.95,-.2],0,.7);prop('globe',[.2,2.95,-.6],0,.8);
 prop('coat_stand',[-13.2,0,1.75],0,.9);prop('umbrella_stand',[-11.7,0,1.8],0,.8);prop('newspaper_stack',[-4.6,0,2],20,.9);prop('counter_bell',[-5.2,9,1.6],0,1);
 lamp([1,12,13.2],64);lamp([-3.4,12.4,7],44,{s:.9});lamp([-9.6,12.4,14.5],40,{s:.9});lamp([5.4,12.4,3.4],30,{s:.8});withCtx({to:2},()=>lamp([1,12.6,20.4],34,{s:.8}));
 // markers. These six never move again in any step
 mark('Door',-8,0,1.5,-6,14);mark('Till',1,0,17.6,1,0);mark('Customer',1,0,10.2,1,20);mark('Queue1',-2.6,0,9.2,1,13);mark('Queue2',-5.9,0,7.9,-2,10);mark('Queue3',-8.6,0,5.6,-4,9);
 mark('HollowSpot',-2.2,0,10.4,1,17);mark('AmbroseSpot',8.2,0,8,2,12);mark('CertSpot',1,3.5,14.3,1,20);mark('Catalogue',5.6,3.5,14.6,5.6,20);mark('PaperSpot',-8,.15,2.6,-8,12);mark('Bell',-5.2,8,1.6,-5.2,12);
 mark('Stock1',-1.7,3.55,13.4,-1.7,0);mark('Stock2',-.7,3.55,13.4,-.7,0);mark('Stock3',.3,3.55,13.4,.3,0);mark('Stock4',2,3.4,.2,2,10);mark('Stock5',5,3.4,.2,5,10);mark('Stock6',8,3.4,.2,8,10);
 mark('SpawnShop1',-8,0,17,0,8);mark('SpawnShop2',-8,0,13.6,0,8);mark('SpawnShop3',-4,0,18.4,0,8);mark('SpawnShop4',3.6,0,19.4,0,8);
});
st(1,{to:1},()=>{mark('Bench',-11.2,0,20,-11.2,30);mark('Bench2',-7.3,0,20,-7.3,30);mark('Bench3',-3.4,0,19.6,-3.4,30);mark('Bench4',-10.6,0,16.6,-14,16.6)});
// the stair is there on day one and goes nowhere
st(1,{},()=>{spiral(STAIR,0,SH.up,SR,-100,-300,{color:'#4a3020',iron:'#4a4038'})});
st(1,{to:3},()=>{for(let i=-9;i<=9;i++){const x=i*.45,h=Math.sqrt(max(0,SR*SR-x*x));box([STAIR[0]+x,-.12,STAIR[1]],[.1,.16,2*h],'metal',C.iron,{seg:4})}for(const z of[-2.4,0,2.4])box([STAIR[0],-.14,STAIR[1]+z],[2*Math.sqrt(SR*SR-z*z),.14,.14],'metal',C.iron);turn([STAIR[0],-6,STAIR[1]],[[SR+.2,0],[SR+.2,.1]],'stone','#2a2623',{n:24});light([STAIR[0]-1.5,-3.4,STAIR[1]-1.5],'violet',9,{glow:0})}); // a light where nobody has been

/* ================================================================ 2. THE BACK WORKSHOP */
K.reseed(202);
const WZ=46;
st(2,{},()=>{
 flags(-14.4,14.4,24.0,WZ-.4,0,['#6f675b','#7a7265','#645d52','#807868']);floor2(-14.4,14.4,24,WZ,0);
 side('W',()=>wall('z',-14.7,24.8,WZ,0,10.5,.6,[],'brick','#7a5a4a'));side('E',()=>wall('z',14.7,24.8,WZ,0,10.5,.6,[{a:36,b:41,y0:0,y1:6,arch:2.6}],'brick','#7a5a4a'));
 withCtx({side:SIDE.E,to:4},()=>{block(14.4,15,36,41,0,8,'yard door');surround('z',14.7,{a:36,b:41,y0:0,y1:6,arch:2.6},.5,.9,'wood',C.dk);for(let z=36.3;z<41;z+=.8)bb(14.6,14.85,0,min(8.4,K.archTop({a:36,b:41,y1:6,arch:2.6},z)),z-.37,z+.37,'plank','#5d4a34');for(const y of[1.8,5.6])bb(14.4,14.6,y,y+.4,36.4,40.4,'metal',C.iron)});
 side('N',()=>{const W=[{a:2.4,b:7.4,y0:3.6,y1:7.2,arch:2.2},{a:-2.6,b:1.4,y0:0,y1:7.4,shut:1}];wall('x',WZ,-15,15,0,10.5,.8,W,'brick','#7a5a4a');gothic('x',WZ,W[0],-1,{n:3,pow:20,ring:0});surround('x',WZ,W[1],.5,1.1,'wood',C.dk);for(let x=-2.3;x<1.4;x+=.76)bb(x-.35,x+.35,0,7.4,WZ-.2,WZ+.1,'plank','#5d4a34');for(const y of[1.4,5.4])bb(-2.6,1.2,y,y+.35,WZ-.35,WZ-.2,'metal',C.iron)});
 // open roof: rafters, collars and a band of north light
 const ry=z=>10.5+(WZ/2+12.4-abs(z-(24.8+WZ)/2)-(24.8)/1+0)*0+ (10.6-abs(z-35.4))*tan(29*D);
 withCtx({side:SIDE.ROOF},()=>{for(let i=0;i<=5;i++){const x=-13.8+i*5.52;beam([x,10.5,24.9],[x,ry(35.4),35.4],.5,.8,'wood',C.wal);beam([x,ry(35.4),35.4],[x,10.5,46],.5,.8,'wood',C.wal);beam([x,10.4,24.9],[x,10.4,46],.6,.9,'wood',C.wal);beam([x,10.8,35.4],[x,ry(35.4)-.3,35.4],.5,.5,'wood',C.wal);for(const s of[-1,1])beam([x,11,35.4+s*.6],[x,ry(35.4+s*4.6)-.4,35.4+s*4.6],.35,.4,'wood',C.wal)}
  const slope=(z0,z1,skip)=>{for(let x=-15;x<15;x+=1.5)for(let k=0;k<6;k++){const a=z0+(z1-z0)*k/6,b=z0+(z1-z0)*(k+1)/6;if(skip&&skip(x+.75,(a+b)/2))continue;const p=[x,ry(a)+.45,a],q=[x+1.46,ry(a)+.45,a],s=[x+1.46,ry(b)+.45,b],t=[x,ry(b)+.45,b];const c=pick(['#6b4a30','#5d3d28','#755238']);z0<z1?quad(p,q,s,t,'plank',c,{seg:3}):quad(q,p,t,s,'plank',c,{seg:3});const u=v=>[v[0],v[1]+.25,v[2]];z0<z1?quad(u(t),u(s),u(q),u(p),'tile','#6b4a3a',{seg:3}):quad(u(s),u(t),u(p),u(q),'tile','#6b4a3a',{seg:3})}};
  const sky=(x,z)=>x>-4&&x<8&&z>37&&z<43;slope(24.8,35.4);slope(46,35.4,sky);for(let x=-3.4;x<8;x+=1.5)for(const[a,b]of[[37.2,40],[40.2,43]]){quad([x+1.4,ry(a)+.5,a],[x,ry(a)+.5,a],[x,ry(b)+.5,b],[x+1.4,ry(b)+.5,b],'neon',pick(['#4a6690','#54719c','#5f7ba6']),{seg:9});}light([2,ry(40)-.4,40],'dusk',90,{n:[0,-1,0],rad:3})});
 for(const[q,x]of[['W',-14.7],['E',14.7]])side(q,()=>wall('z',x,24.8,WZ,10.5,17,.6,[],'brick','#7a5a4a',{top:z=>ry(z)+.4,solid:false}));
 prop('sack',[6.2,0,43.8],20,1);prop('sack',[5,0,44.6],-30,.9);prop('barrel',[6.6,0,41.6],0,.95,{solid:0});prop('crate',[-13,0,41.2],12,.95);prop('basket',[-2.4,0,35.6],0,1);prop('potion_rack',[-14.2,5.2,38.8],-90,1.3);prop('shop_rug',[1.9,.03,33.5],90,[.8,1,1.05]);for(let i=0;i<40;i++)box([-9.6+r(-2.4,2.4),.06,32+r(-3.4,3.4)],[r(.3,.7),.05,.14],'wood',pick([C.hon,'#dcc08c']),{ry:r(0,180)});for(let i=0;i<22;i++){const x=-13.8+(i%11)*.5;turn([x+2,8.6+r(-.1,.1),45.3],[[.05,0],[.03,1.6]],'wood',C.hon,{n:5})}
 // THE FIRE: at the end of the line from the street door
 surround('x',24.4,{a:-10.8,b:-5.2,y0:0,y1:6.4,arch:3.6},.5,1.3,'wood',C.dk,.2);prop('forge_hearth',[-8,.35,43.1],0,[.8,1,.8]);prop('forge_wall',[-8,.1,45.1],0,[.62,1.05,1]);const F=[-8,.3,43.9],fs=1.62;for(const n of['forge_body','forge_tray','forge_coals'])prop(n,F,0,fs);prop('forge_bellows',[-12,1.7,43.4],200,1.25);prop('forge_rack',[-3.9,.3,44.6],0,1.05);prop('forge_bucket',[-4.9,.3,42.2],0,1.1);block(-12.6,-4.4,42.4,46,0,10,'furnace');
 bb(-9.6,-6.4,10.2,20,43.7,45.7,'brick','#6d4537',{seg:2});light([-8,2.9,41.9],'fire',95,{rad:.9,glow:2});
 // carving: the pole lathe along the west wall, planks drying overhead
 side('W',()=>{prop('lathe',[-12,0,32],90,1.12);block(-13.6,-10.6,28,36.4,0,5,'lathe');prop('tool_rack',[-14.35,5.2,31],90,1.5);prop('saw',[-14.2,5.4,35.2],90,1.1);for(let i=0;i<14;i++)box([-13.9+r(0,.7),.09,28.5+r(0,8)],[.5,.05,.14],'wood',C.hon,{ry:r(0,180)});prop('log',[-13.2,0,38.6],8,.8,{solid:0});prop('barrel_wands',[-13.2,0,26.4],0,1,{solid:0})});
 // cores: the round table in the middle, glass and jars
 prop('table_round',[2.4,0,33.5],0,[1.5,1.05,1.5],{solid:-.4});prop('jar_samples',[1.2,3.2,34.2],0,1.2);prop('wandbox_open',[3.4,3.2,32.4],30,1);prop('potion_rack',[2.8,3.2,34.9],10,1);prop('mirror_tool',[4.4,3.2,33.8],0,.8);prop('bottle_a',[.4,3.2,32.9],0,.8);cand([2.2,3.2,33.2],22,1.1);prop('stool',[-.6,0,31.2],0,1);prop('stool',[5.2,0,31],0,1);
 // the flick range: a lane down the east side, scorched at the far end
 for(let z=29.5;z<44;z+=.01)break;side('E',()=>{for(let i=0;i<3;i++)turn([11.2,4.6,45.25-i*.06],[[2.3-i*.75,0],[2.3-i*.75,.12]],'wood',i%2?'#e6d6ae':'#8a2f2c',{rx:90,n:24});box([11.2,4.4,45.45],[6,8,.3],'plank','#4a3a2c');for(let i=0;i<9;i++)box([11.2+r(-2.6,2.6),4.4+r(-3,3),45.24],[r(.3,.9),r(.3,.9),.04],'plain','#17110e',{rz:r(0,90),vary:0})});bb(8.6,13.8,.02,.08,28.6,28.9,'plain',C.vel);block(8.4,14,44.6,46,0,8,'target');
 rail([8,0,31],[8,0,43.6],{color:C.wal});
 // timber wall beside the arch
 for(let i=0;i<26;i++){const y=.7+floor3(i/6)*1.5;turn([.2+(i%6)*1.05+r(-.1,.1),y,25.2],[[r(.16,.3),0],[r(.16,.3),3.4]],'wood',pick(['#7a5c40','#5c4632','#8a6a48','#a98a62','#3f2f24']),{rx:90,n:7})}for(const x of[-.5,2.9,6.4])bb(x-.18,x+.18,0,8.2,24.9,28.2,'wood',C.wal);for(let k=0;k<5;k++)bb(-.5,6.4,.2+k*1.5,.42+k*1.5,24.9,28.2,'wood',C.wal);block(-.8,6.6,24.8,28.4,0,8,'timber rack');
 for(let i=0;i<9;i++)box([r(-9,4),11.1+r(0,.4),30+i*.9],[r(8,13),.2,.7],'wood',pick([C.hon,C.oak,'#9a7a52']),{ry:r(-3,3)});
 lamp([-10.2,10.2,31.4],52,{s:.9});lamp([2.4,10.4,33.5],60);lamp([11,10.2,30.4],38,{s:.9});lamp([-3.4,10.2,40],34,{s:.8});
 mark('Bench',-9.3,0,32,-14,32);mark('Bench2',-.8,0,33.8,3,33.8);mark('Bench3',-8,0,40.4,-8,50);mark('Bench4',11.2,0,29.8,11.2,46);mark('NightDoor',-.6,0,43.6,-.6,50);
});
function floor3(v){return Math.floor(v)}

/* ================================================================ 3. UPSTAIRS: the ceiling over the counter comes out */
K.reseed(303);
const VO={x0:-10.6,x1:5.6,z0:12.8,z1:20.6},UP=SH.up,RT=tan(29.5*D);
const frontRoof=z=>z<5.15?21.2+(z+1.7)*tan(52*D):21.2+(12-z)*tan(52*D),rearRoof=x=>21.2+(15-abs(x))*RT;
const roofY=(x,z)=>z<5.15?frontRoof(z):max(z<12?frontRoof(z):0,rearRoof(x));
st(3,{},()=>{
 const holes=[VO,{x:STAIR[0],z:STAIR[1],r:SR+.1}].map(h=>h);
 planks(-14.4,14.4,-1.2,24.2,UP,C.oak,{cols:['#7a5636','#8a6442','#6f4c30'],holes,th:.45,under:1});floor2(-14.4,14.4,-1.2,24.4,UP,holes);
 // walls
 side('W',()=>{wall('z',-14.7,-1.5,24.8,13.3,21.2,.6,[],'plaster','#c2a87c')});
 side('E',()=>{wall('z',14.7,-1.5,24.8,13.3,21.2,.6,[{a:9.3,b:14.9,y0:13.8,y1:19,arch:1.9}],'plaster','#c2a87c');withCtx({to:4},()=>{block(14.4,15,9.3,14.9,13.8,21,'gallery door');surround('z',14.7,{a:9.3,b:14.9,y0:13.8,y1:19,arch:1.9},.5,.9,'wood',C.wal);for(let z=9.7;z<14.9;z+=.8)bb(14.55,14.8,13.8,min(20.8,K.archTop({a:9.3,b:14.9,y1:19,arch:1.9},z)),z-.37,z+.37,'plank','#5d4a34')})});
 side('S',()=>{const H=[-10.8,-3.6,3.6,10.8].map(x=>({a:x-1.6,b:x+1.6,y0:13.2+4.16-2.3,y1:13.2+4.16+2.3}));wall('x',-1.45,-15,15,13.2,21.2,.6,H,'plaster','#c2a87c');for(const h of H)gothic('x',-1.45,h,1,{n:2,pow:26,ring:0,bars:1,color:C.wal});for(const x of[-14.4,-7.2,0,7.2,14.4])bb(x-.4,x+.4,13.2,21.2,-1.9,-1,'wood','#54402f')});
 // roof: the front chat's slope (52 degrees, ridge along x) meeting a new gable that runs back over the counter
 withCtx({side:SIDE.ROOF},()=>{const g=1.0;for(let x=-15;x<15;x+=g)for(let z=-1.7;z<24.8;z+=g){const e=min(15,x+g),f=min(24.8,z+g),c=pick(['#6b4a30','#5d3d28','#755238','#664330']);const y=(a,b)=>roofY(a,b)+.1;quad([x,y(x,z),z],[e,y(e,z),z],[e,y(e,f),f],[x,y(x,f),f],'plank',c,{seg:4,vary:.08});const u=.35;quad([x,y(x,f)+u,f],[e,y(e,f)+u,f],[e,y(e,z)+u,z],[x,y(x,z)+u,z],'tile','#6b4a3a',{seg:4,vary:.1})}
  for(const z of[13,17.2,21.4]){for(const s of[-1,1]){beam([s*14.6,21.2,z],[0,rearRoof(0)-.3,z],.5,.8,'wood',C.wal);beam([s*14.4,17,z],[s*9.5,21.3,z],.45,.6,'wood',C.wal)}beam([-14.4,21.5,z],[14.4,21.5,z],.6,.9,'wood',C.wal);beam([0,21.6,z],[0,rearRoof(0)-.4,z],.5,.5,'wood',C.wal);for(const s of[-1,1])beam([0,22,z],[s*5.6,rearRoof(5.6)-.5,z],.35,.45,'wood',C.wal)}
  for(let x=-12;x<=12;x+=6){beam([x,21.2,-1.4],[x,29.7,5.15],.45,.7,'wood',C.wal);beam([x,21.4,-1.2],[x,21.4,12],.5,.7,'wood',C.wal)}});
 // the great north window over the workshop roof: it lights the till all day
 side('N',()=>{const W={a:-6.4,b:4.4,y0:17.6,y1:22.4,arch:4.6};wall('x',24.4,-15,15,13.2,30,.8,[W],'plaster','#c2a87c',{top:x=>rearRoof(x),solid:false});block(-15,15,24,24.8,13.2,30,'wall');gothic('x',24.4,W,-1,{n:4,pow:34,color:C.goth,accent:['#b5622e','#7c2b35','#3d6f5a','#c98a3a'],accentP:.13})});
 for(const[q,x]of[['W',-14.7],['E',14.7]])side(q,()=>wall('z',x,-1.5,12,21.2,30,.6,[],'plaster','#c2a87c',{top:z=>max(21.2,frontRoof(z)),solid:false}));
 // rails round the void
 const y=UP;rail([VO.x0,y,VO.z0],[-2.5,y,VO.z0]);rail([-2.5,y,VO.z0],[VO.x1,y,VO.z0]);rail([VO.x0,y,VO.z0],[VO.x0,y,VO.z1]);rail([VO.x0,y,VO.z1],[-2.5,y,VO.z1]);rail([-2.5,y,VO.z1],[VO.x1,y,VO.z1]);rail([VO.x1,y,VO.z0],[VO.x1,y,VO.z1]);
 for(let i=0;i<8;i++){const a=(110+i*20)*D,b=(130+i*20)*D,q=a=>[STAIR[0]+cos(a)*(SR+.25),y,STAIR[1]+sin(a)*(SR+.25)];rail(q(a),q(b),{solid:0})}beam([VO.x0-.3,13,VO.z1+.3],[14.4,13,VO.z1+.3],.8,1,'wood',C.wal);
 side('E',()=>surround('z',14.7,{a:9.3,b:14.9,y0:13.8,y1:19,arch:1.9},.5,.95,'wood',C.wal));prop('chandelier',[-2.5,21.4,16.7],0,1.25);light([-2.5,15.2,16.7],'honey',150,{rad:1.4,glow:0});for(let i=0;i<8;i++){const a=i*45*D;K.flames.push({p:[-2.5+cos(a)*3.6,15.4,16.7+sin(a)*3.6],c:K.LC.candle,s:.42,from:3,to:6,side:0})}
 // fitting room: a tented booth, a step to stand on, the tall mirror
 const fx=8.6,fz=3.2;turn([fx,y,fz],[[3.1,0],[3.1,.3],[2.9,.36]],'wood',C.wal,{n:20});turn([fx,y+.36,fz],[[2.6,0],[2.6,.05]],'fabric',C.vel,{n:20});for(let i=0;i<22;i++){const a=(-35+i*11.8)*D+PI*1.0;if(i>18)continue;turn([fx+cos(a)*4.1,y,fz+sin(a)*3.9],[[.42,0],[.34,3],[.3,6.6],[.36,7]],'fabric',i%2?'#7c1526':'#681220',{n:6})}turn([fx,y+7,fz],[[4.3,0],[4.3,.25]],'metal',C.brass,{n:24});for(let i=0;i<16;i++){const a=i*22.5*D,b=a+22.5*D;quad([fx+cos(b)*4.2,y+7.2,fz+sin(b)*4.2],[fx+cos(a)*4.2,y+7.2,fz+sin(a)*4.2],[fx+cos(a)*.2,y+9.6,fz+sin(a)*.2],[fx+cos(b)*.2,y+9.6,fz+sin(b)*.2],'fabric',i%2?'#7c1526':'#c9a868',{seg:2})}
 // tall mirror
 box([12.9,y+3.9,8.0],[2.6,6.2,.12],'metal','#a9bccd',{ry:41});box([13,y+3.9,8.12],[3.1,6.8,.16],'wood','#8a6442',{ry:41});for(const s of[-1,1])box([12.95+s*1.1,y+.5,8.05-s*.97],[.3,1,1.4],'wood',C.wal,{ry:41});block(11.6,14.4,6.8,9.2,y,y+7,'mirror');
 lamp([8.6,21,3.2],52,{s:.85});
 // records and letters, west side, under the windows
 prop('cash_desk',[-6.8,y,3.4],180,1,{solid:0});prop('chair',[-6.8,y,1.2],0,1);prop('records_book',[-6.8,y+3.5,3.6],0,.9);side('W',()=>{for(let i=0;i<4;i++)bay([-14.35,y,1.2+i*5.1],-90,5,6.6,{fill:.85,color:C.wal,trim:C.dk,back:'#2a1d15'})});prop('telescope',[-1.2,y,1.6],160,1);prop('globe',[-9.6,y+3.4,3.6],0,.7);prop('shop_rug',[-6.6,y+.02,7.6],0,[.95,1,.8]);prop('armchair',[-2.2,y,8.2],150,.9,{solid:-.3});
 cand([-5.6,y+3.45,3.6],18);lamp([-7,20.8,6.4],50,{s:.85});lamp([10.3,20.6,13.4],40,{s:.8});
 bay([-9,y,23.95],0,4.8,3.7,{fill:.9,color:C.wal,d:1.2});bay([1.5,y,23.95],0,5.4,3.7,{fill:.9,color:C.wal,d:1.2});prop('silver_bell',[-3.6,y,23.2],0,1.2);
 mark('FittingRoom',8.6,y+.4,3.2,12.9,8);mark('Mirror',12.9,y+4,8,8,3);mark('Records',-6.8,y,5.6,-6.8,0);mark('Raid4b',0,y,8,0,20);
});

/* ================================================================ 4. THE VAULT: the stair goes down as well */
K.reseed(404);
const VY=SH.cellar;
st(4,{side:0},()=>{
 spiral(STAIR,VY,0,SR,220,-300,{color:'#4a3020',iron:'#4a4038',cap:0});
 // rail round the well at shop level, open where you step on
 for(let i=0;i<13;i++){const a=(-62+i*20.6)*D,b=(-62+(i+1)*20.6)*D,q=a=>[STAIR[0]+cos(a)*(SR+.25),0,STAIR[1]+sin(a)*(SR+.25)];const ax=q(a),bx=q(b);if(max(ax[0],bx[0])>14.3)continue;rail(ax,bx,{iron:C.iron,solid:0})}for(let k=0;k<3;k++){const a=(-96+k*8)*D;for(const[ra,rb]of[[.4,1.7],[1.7,3],[3,4.2]]){const m=(ra+rb)/2;box([STAIR[0]+cos(a)*m,-.13,STAIR[1]+sin(a)*m],[rb-ra,.24,rb*.3],'wood','#5d3d28',{M:rot(0,-(-96+k*8),0),seg:2})}}
 flags(-14,14.4,7,24.2,VY,['#5a554d','#646058','#514c45','#6a655c'],{});floor2(-14,14.4,7,24.4,VY);
 const lid=(x,z)=>hypot(x-STAIR[0],z-STAIR[1])>SR+.2;
 for(let x=-14.6;x<14.6;x+=1.9)for(let y=VY;y<-1.2;y+=1.25){const w=1.86;for(const[z,s]of[[24.6,'N'],[6.7,'S']])if(!(s=='S'&&x>.6))side(s,()=>box([x+w/2,y+.62,z+r(-.05,.05)],[w,1.2,.6],'stone',pick(['#6a645b','#5d584f','#746d62']),{seg:2,only:[s=='N'?'-z':'+z']}))}
 for(let z=6.7;z<24.6;z+=1.9)for(let y=VY;y<-1.2;y+=1.25){side('W',()=>box([-14.3,y+.62,z+.95],[.6,1.2,1.86],'stone',pick(['#6a645b','#5d584f']),{seg:2,only:['+x']}));if(z>11.5)side('E',()=>box([14.7,y+.62,z+.95],[.6,1.2,1.86],'stone',pick(['#6a645b','#5d584f']),{seg:2,only:['-x']}))}
 for(let x=.6;x<14.6;x+=1.9)for(let y=VY;y<-1.2;y+=1.25)box([x+.95,y+.62,11.8],[1.86,1.2,.6],'stone',pick(['#6a645b','#5d584f','#746d62']),{seg:2});
 for(const[a,b,c,d]of[[-15,15,6.4,6.9],[-15,15,24.4,25],[-15,-14,6.4,25],[14.4,15,6.4,25],[.6,14.4,11.5,12.1]])block(a,b,c,d,VY,-1,'cellar wall');
 // vault wall and the round door, standing open
 const H=[{a:15.2,b:20.8,y0:VY,y1:VY+4,arch:3.4}];wall('z',.2,6.7,24.6,VY,-1,1.3,H,'stone','#6a645b',{seg:1.6});surround('z',.2,H[0],.7,1.7,'metal','#5a4a3a');prop('vault_door',[1.2,VY,21.6],-168,[.86,.86,.86]);block(1,2.6,20.8,24.4,VY,VY+8,'vault door');
 for(let k=0;k<6;k++)light([.2,VY+2+k*.01,18],'honey',.1,{glow:0});
 withCtx({side:SIDE.CEIL},()=>{ // barrel vault over the strongroom, ribs, and the underside of the shop floor by the stair
  for(let k=0;k<12;k++){const a=k/12*PI,b=(k+1)/12*PI,cz=15.6,R0=8.9,h=5.2,P=t=>[cz+cos(t)*R0,VY+5.6+sin(t)*h];const p=P(a),q=P(b);for(let x=-14;x<-.5;x+=1.7)quad([x,p[1],p[0]],[x+1.66,p[1],p[0]],[x+1.66,q[1],q[0]],[x,q[1],q[0]],'brick',pick(['#6b5246','#745a4c','#604a3f']),{seg:3});for(const x of[-13.6,-9.2,-4.8,-.8])beam([x,p[1]-.2,p[0]],[x,q[1]-.2,q[0]],.8,.6,'stone','#7d766a',{seg:3})}
  for(let x=.8;x<14.4;x+=1.7)for(let z=12;z<24.4;z+=1.55)if(lid(x+.8,z+.8))box([x+.85,-1,z+.77],[1.7,.3,1.55],'plank','#4a3323',{only:['-y'],seg:2});for(const x of[2.4,5.4])beam([x,-1.4,12],[x,-1.4,24.4],.6,.7,'wood',C.dk)});
 // seven niches for seven masterwork cores (the ones Hollow wants), and the strong shelves
 const gem=['#c2412d','#c98a3a','#d9c06a','#3d8f6a','#3f6fae','#7a5ba8','#c9b8a0'];for(let i=0;i<7;i++){const a=(200-i*36.6)*D*1,cx=-7.6,cz=15.6;const t=(-108+i*36)*D,px=cx-cos(t)*4.9,pz=cz+sin(t)*5.6;turn([px,VY,pz],[[.95,0],[.95,.4],[.6,.7],[.5,2.7],[.85,3],[.85,3.2]],'stone','#8b8478',{n:12});turn([px,VY+3.2,pz],[[.7,0],[.7,.12]],'metal',C.brass,{n:14});if(i<4)box([px,VY+3.85,pz],[.42,.7,.42],'neon',gem[i],{rx:35,ry:45});light([px,VY+4.3,pz],i<4?'candle':'dusk',i<4?6:1.5,{glow:i<4?.45:.12});block(px-.7,px+.7,pz-.7,pz+.7,VY,VY+4,'plinth')}
 side('W',()=>bay([-13.95,VY,15.6],-90,6,7.4,{fill:.95,color:'#3d3a38',back:'#1f1c1a',trim:'#4d4843'}));prop('shop_rug',[-7.6,VY+.02,15.6],90,[.62,1,.8]);prop('treasure_pile',[-3,VY,9.6],0,.75);prop('coin_pile',[-2.6,VY,22],0,1.6);prop('crate',[3.1,VY,13.6],10,1);prop('crate',[3.3,VY+1.9,13.7],30,.8);prop('barrel',[5.6,VY,13.3],0,1);prop('barrel',[7.4,VY,13.2],0,1);block(1.8,8.4,12,14.6,VY,VY+4,'stores');
 lamp([-7.6,-3.4,15.6],64);lamp([4,-3.6,18.4],46,{s:.9});cand([3.3,VY+3.5,13.7],16);light([10.3,-5,16.6],'candle',22,{glow:.4});
 mark('Vault',-7.6,VY,15.6,2,18);
});

/* ================================================================ 5. THE GALLERY: through the bricked-up arch */
K.reseed(505);
const G={x0:15.6,x1:43.4,z0:3.4,z1:45.6,h5:30.6,h6:43.5,b1:UP,b2:27.6},GT=C.goth;
const gHall=(y0,y1,from)=>st(from,{},()=>{const lo=y0==0;
 const WE=lo?[8.2,16.4,24.6,32.8,41].map(z=>({a:z-2.6,b:z+2.6,y0:17.2,y1:23.6,arch:4.4})):[8.2,16.4,24.6,32.8,41].map(z=>({a:z-2.4,b:z+2.4,y0:32.2,y1:36.8,arch:3.6}));
 side('GE',()=>{wall('z',43.8,2.8,46.2,y0,y1,.8,lo?[{a:9,b:13.6,y0:3.4,y1:9.4,arch:3},...WE]:WE,'plank','#33251d');for(const h of WE)gothic('z',43.8,h,-1,{n:3,pow:lo?30:26,color:GT,step:1.3,accent:['#b5622e','#7c2b35','#3d6f5a','#c98a3a'],accentP:.07});if(lo)gothic('z',43.8,{a:9,b:13.6,y0:3.4,y1:9.4,arch:3},-1,{n:3,pow:26,color:GT,step:1.3})});
 side('GS',()=>{const H=lo?[{a:21,b:38,y0:3.2,y1:20.5,arch:8.4}]:[{a:24.2,b:34.8,y0:32,y1:36.6,arch:4.6}];wall('x',3,15.2,44.2,y0,y1,.8,H,'plank','#33251d');gothic('x',3,H[0],1,{n:lo?5:4,pow:lo?34:26,bars:lo?4:2,color:GT,step:1.45,accent:['#b5622e','#7c2b35','#3d6f5a','#c98a3a'],accentP:.08})});
 side('GN',()=>{const H=lo?[{a:25,b:34,y0:17.4,y1:22.6,arch:5.2}]:[{a:25,b:34,y0:32,y1:36.6,arch:4.4}];wall('x',46,15.2,44.2,y0,y1,.8,H,'plank','#33251d');gothic('x',46,H[0],-1,{n:4,pow:28,color:GT,step:1.45,accent:['#b5622e','#7c2b35','#3d6f5a','#c98a3a'],accentP:.1})});
 side('GW',()=>{const H=lo?[{a:9.3,b:14.9,y0:0,y1:6.6,arch:3.6},{a:36,b:41,y0:0,y1:6,arch:2.6},{a:9.3,b:14.9,y0:13.8,y1:19,arch:1.9}]:[];wall('z',15.2,2.8,46.2,y0,y1,.8,H,'plank','#33251d');if(lo)for(const h of H)surround('z',14.95,h,.6,1.7,'wood',C.dk)})});
gHall(0,G.h5,5);
st(5,{},()=>{
 // floor: dark boards with a compass laid in, kept clear: this is where the siege is fought
 planks(G.x0,G.x1,G.z0,G.z1,0,'#3f2a1d',{cols:['#4a3020','#3f2a1d','#553826','#462d1f'],w:1.4,seg:2});planks(14.4,15.6,9.3,14.9,.02,'#4a3020',{along:'x'});planks(14.4,15.6,36,41,.02,'#4a3020',{along:'x'});planks(14.4,15.6,9.3,14.9,UP+.02,C.oak,{along:'x',under:1});
 floor2(14,G.x1,G.z0,G.z1,0);floor2(14.2,16,9.3,14.9,UP);
 const cx=29.5,cz=25;turn([cx,0,cz],[[7.4,0],[7.4,.05]],'wood','#2a1c14',{n:40,vary:0});turn([cx,.05,cz],[[7,0],[7,.03]],'wood','#6b4a30',{n:40,vary:0});for(let i=0;i<8;i++){const a=i*45*D,l=i%2?4.2:6.8,w=i%2?.6:.95,p=q=>[cx+cos(q[0])*q[1],.1,cz+sin(q[0])*q[1]];quad(p([a+.35,w]),p([a,l]),p([a,l]),p([a,.05]),'metal',C.brass,{seg:9});quad(p([a,l]),p([a-.35,w]),p([a,.05]),p([a,.05]),'wood','#8a6442',{seg:9})}
 // columns carry the balcony; carved, in pairs of lights
 const cols=[];for(const x of[20.4,38.6])for(const z of[19,27.6,36.2]){cols.push([x,z]);prop('column_carved',[x,0,z],0,[.8,1.1,.8]);block(x-.9,x+.9,z-.9,z+.9,0,13,'column')}for(const x of[26.4,32.6]){prop('column_carved',[x,0,41],0,[.8,1.1,.8]);block(x-.9,x+.9,40.1,41.9,0,13,'column')}
 // balcony one: joins the upstairs at the same height, runs west, north and east, stops short of the great window
 const y=UP,BX=20.8,BE=38.2,BN=40.6;const ring=(y,zW,zE)=>{planks(G.x0,BX,zW,G.z1,y,'#4a3020',{th:.45,under:1,cols:['#4a3020','#553826']});planks(BE,G.x1,zE,G.z1,y,'#4a3020',{th:.45,under:1,cols:['#4a3020','#553826']});planks(BX,BE,BN,G.z1,y,'#4a3020',{th:.45,under:1,along:'x',cols:['#4a3020','#553826']});
  floor2(G.x0,BX,zW,G.z1,y);floor2(BE,G.x1,zE,G.z1,y);floor2(BX,BE,BN,G.z1,y);beam([BX,y-.7,zW],[BX,y-.7,BN],.7,1.1,'wood',GT);beam([BE,y-.7,zE],[BE,y-.7,BN],.7,1.1,'wood',GT);beam([BX,y-.7,BN],[BE,y-.7,BN],.7,1.1,'wood',GT);
  const run=(a,b,n)=>{for(let i=0;i<n;i++){const p=[0,1,2].map(k=>a[k]+(b[k]-a[k])*i/n),q=[0,1,2].map(k=>a[k]+(b[k]-a[k])*(i+1)/n);rail(p,q,{color:'#3a271c',iron:'#3f3832'})}};run([BX,y,zW],[BX,y,BN],round((BN-zW)/6.2));run([BX,y,BN],[BE,y,BN],3);run([BE,y,18],[BE,y,BN],4);run([G.x0,y,zW],[BX,y,zW],1);run([BE+5.1<G.x1?BE:BE,y,zE],[G.x1,y,zE],0+1*(zE>20?1:0)||0.0001<0?1:0)};
 ring(y,7.6,17.2);
 // arches between the columns
 for(const x of[20.6,38.4])for(const[a,b]of[[19,27.6],[27.6,36.2]]){const h={a:a+.6,b:b-.6,y1:8.4,arch:4};let pr=null;for(let i=0;i<=14;i++){const u=h.a+(h.b-h.a)*i/14,q=[x,K.archTop(h,u),u];if(pr)beam(pr,q,.6,.5,'wood',GT,{seg:3});pr=q}}
 {const h={a:27,b:32,y1:8.4,arch:4};let pr=null;for(let i=0;i<=14;i++){const u=h.a+(h.b-h.a)*i/14,q=[u,K.archTop(h,u),41];if(pr)beam(pr,q,.5,.6,'wood',GT,{seg:3});pr=q}}
 // the walls of boxes
 side('GW',()=>{for(const z of[18.6,24.2,29.8])bay([15.65,0,z+.2],-90,5.4,12,{fill:.9,color:GT,trim:'#3d2b20',back:'#17110d',grow:1});prop('ladder_rail',[17.4,0,26],-90,1.02);for(let z=18;z<44;z+=5.5)if(z+2.6<45.4)bay([15.65,y,z+2.6],-90,5.3,10.4,{fill:.85,color:GT,trim:'#3d2b20',back:'#17110d',grow:1})});
 side('GN',()=>{for(let i=0;i<4;i++)bay([19.8+i*6.4,0,45.55],0,6.2,12,{fill:.9,color:GT,trim:'#3d2b20',back:'#17110d',grow:1});prop('ladder_rail',[33.4,0,43.8],0,1.02);for(const x of[21.6,37.4])bay([x,y,45.55],0,6,10.4,{fill:.85,color:GT,trim:'#3d2b20',back:'#17110d',grow:1})});
 side('GE',()=>{for(let i=0;i<4;i++)bay([43.35,0,21.4+i*6.2],90,6,12,{fill:.9,color:GT,trim:'#3d2b20',back:'#17110d',grow:1});prop('ladder_rail',[41.6,0,30],90,1.02);for(const z of[12.3,20.5,28.7,36.9])prop('column_carved',[43.1,y,z],0,[.4,1.1,.4])});
 // the second spiral, against the tall windows
 spiral([38,11.2],0,y,4.9,150,300,{color:'#35241a',iron:'#4d443c'});
 floor2(35.8,G.x1,15.4,18,y);planks(35.8,G.x1,15.9,18,y,'#4a3020',{th:.45,under:1});rail([35.8,y,16.2],[35.8,y,18],{color:'#3a271c'});rail([35.8,y,18],[38.2,y,18],{color:'#3a271c'});
 // things to look at round the edge, floor left open
 prop('display_case',[23.6,0,9.4],0,1,{solid:0});prop('wand_i',[23.6,3.4,10.6],0,.8);prop('grandfather_clock',[42.6,0,18.6],-90,1.05);prop('table_round',[18,0,40.8],0,1);prop('book_stack',[18.3,3,41],0,1);prop('globe',[17.4,3,40.4],0,1);prop('armchair',[40.6,0,38.6],-60,1,{solid:-.3});prop('statue_founder',[29.5,0,6.6],180,.72,{solid:0});prop('display_case',[29.5,0,42.6],0,1,{solid:0});prop('shop_rug',[24.6,.04,12.1],90,[.8,1,1.1]);
 for(const[x,z]of[[20.4,19],[38.6,19],[20.4,36.2],[38.6,36.2],[20.4,27.6],[38.6,27.6]]){const s=x<30?1:-1;light([x+s*1.5,8.4,z],'candle',34,{glow:.8});prop('candle_cluster',[x+s*1.4,7.4,z],0,.9);bb(x+s*.6-(s<0?.9:0),x+s*.6+(s>0?.9:0),7.1,7.35,z-.45,z+.45,'metal',C.iron)}
 lamp([29.5,13.2,43.2],44);lamp([18.2,13.2,12],40);lamp([18.2,24,26],50);lamp([41,24,26],44);lamp([29.5,24.2,43.2],44);lamp([41.2,13.2,24.5],36);lamp([18,13.2,31],36);
 prop('chandelier',[29.5,26.4,25],0,1.9);light([29.5,18.4,25],'honey',300,{rad:2,glow:0});for(let i=0;i<8;i++){const a=i*45*D;K.flames.push({p:[29.5+cos(a)*5.5,17.6,25+sin(a)*5.5],c:K.LC.candle,s:.6,from:5,to:6,side:0})}beam([29.5,26,25],[29.5,42,25],.12,.12,'metal',C.iron);
 mark('Raid2',25.5,0,5.6,29.5,26);mark('Gallery',29.5,0,25,29.5,0);
});
st(5,{to:5},()=>{const y5=x=>G.h5+max(0,14.6-abs(x-29.5))*tan(24*D);for(const[q,z]of[['GS',3],['GN',46]])side(q,()=>wall('x',z,15.2,44.2,G.h5,40,.8,[],'plank','#33251d',{top:y5,solid:false}));withCtx({side:SIDE.GROOF},()=>{const yy=x=>G.h5+(14.6-abs(x-29.5))*tan(24*D);for(let x=15;x<44;x+=1.45)for(let z=2.6;z<46.4;z+=2.2){const e=x+1.45,f=min(46.4,z+2.2);quad([x,yy(x),z],[e,yy(e),z],[e,yy(e),f],[x,yy(x),f],'plank',pick(['#33251d','#3a2a20','#2c2019']),{seg:4});quad([x,yy(x)+.3,f],[e,yy(e)+.3,f],[e,yy(e)+.3,z],[x,yy(x)+.3,z],'tile','#4b4a52',{seg:4})}for(let z=5;z<46;z+=6.6){beam([15.6,G.h5,z],[29.5,yy(29.5)-.3,z],.6,.9,'wood',GT);beam([43.4,G.h5,z],[29.5,yy(29.5)-.3,z],.6,.9,'wood',GT);beam([15.6,G.h5+.1,z],[43.4,G.h5+.1,z],.6,1,'wood',GT)}})});

/* ================================================================ 6. THE CROWN: the roof goes up on jacks */
K.reseed(606);
gHall(G.h5,G.h6,6);
st(6,{},()=>{
 const y=G.b2,BX=20,BE=39,BN=41.4;
 planks(G.x0,BX,3.4,G.z1,y,'#4a3020',{th:.45,under:1,cols:['#4a3020','#553826']});planks(BE,G.x1,16.6,G.z1,y,'#4a3020',{th:.45,under:1,cols:['#4a3020','#553826']});planks(BX,BE,BN,G.z1,y,'#4a3020',{th:.45,under:1,along:'x',cols:['#4a3020','#553826']});floor2(G.x0,BX,3.4,G.z1,y);floor2(BE,G.x1,15.9,G.z1,y);floor2(BX,BE,BN,G.z1,y);
 for(const[a,b,n]of[[[BX,y,3.6],[BX,y,BN],6],[[BX,y,BN],[BE,y,BN],3],[[BE,y,16.6],[BE,y,BN],4]])for(let i=0;i<n;i++)rail([0,1,2].map(k=>a[k]+(b[k]-a[k])*i/n),[0,1,2].map(k=>a[k]+(b[k]-a[k])*(i+1)/n),{color:'#3a271c',iron:'#3f3832'});
 beam([BX,y-.7,3.4],[BX,y-.7,BN],.7,1,'wood',GT);beam([BE,y-.7,16.6],[BE,y-.7,BN],.7,1,'wood',GT);beam([BX,y-.7,BN],[BE,y-.7,BN],.7,1,'wood',GT);for(const x of[20,39])for(const z of[19,27.6,36.2]){turn([x,UP,z],[[.5,0],[.5,.9],[.34,1.1],[.3,12],[.55,12.9],[.6,13.4]],'wood',GT,{n:10});for(const s of[-1,1])beam([x,UP+10,z],[x,y-.9,z+s*2.8],.35,.45,'wood',GT)}
 side('GW',()=>{for(let i=0;i<7;i++)bay([15.65,y,6.6+i*5.6],-90,5.4,10.6,{fill:.92,color:GT,trim:'#3d2b20',back:'#17110d'});prop('ladder_rail',[17.4,y,24],-90,.94)});side('GN',()=>{for(const x of[21.6,37.4])bay([x,y,45.55],0,6,10.6,{fill:.92,color:GT,trim:'#3d2b20',back:'#17110d'})});
 spiral([38,11.2],UP,y,4.9,90,335,{color:'#35241a',iron:'#4d443c'});planks(39,G.x1,15.9,16.8,y,'#4a3020',{th:.45,under:1});planks(42.1,G.x1,13.2,16,y,'#4a3020',{th:.45,under:1});floor2(41.4,G.x1,13,16.8,y);
 for(const[q,z]of[['GS',3],['GN',46]])side(q,()=>wall('x',z,15.2,44.2,G.h6,60,.8,[],'plank','#33251d',{top:x=>G.h6+max(0,14.6-abs(x-29.5))*tan(38*D),solid:false}));
 // glass lantern and the dragon
 withCtx({side:SIDE.GROOF},()=>{const L=[23,36,14,36],T=G.h6+6.5,yy=(x)=>G.h6+max(0,(14.6-abs(x-29.5)))*tan(38*D);for(let x=15;x<44;x+=1.45)for(let z=2.6;z<46.4;z+=2.2){const e=x+1.45,f=min(46.4,z+2.2),mx=x+.7,mz=z+1.1,gl=mx>L[0]&&mx<L[1]&&mz>L[2]&&mz<L[3];const up=[[x,yy(x),z],[e,yy(e),z],[e,yy(e),f],[x,yy(x),f]];if(gl)quad(...up,'neon',pick(['#54719c','#6b86ad','#4a6690','#5f7ba6']),{seg:9,vary:.15});else quad(...up,'plank',pick(['#33251d','#3a2a20','#2c2019']),{seg:4});quad(...up.slice().reverse().map(v=>[v[0],v[1]+.3,v[2]]),gl?'neon':'tile',gl?'#c98a3a':'#4b4a52',{seg:4});if(gl)beam([x,yy(x)-.1,z],[x,yy(x)-.1,f],.16,.24,'metal',C.iron)}
  for(let z=5;z<46;z+=6.6)for(const s of[-1,1]){beam([29.5+s*13.9,G.h6-3,z],[29.5+s*8,G.h6+3.6,z],.6,.8,'wood',GT);beam([29.5+s*13.9,G.h6,z],[29.5,yy(29.5)-.4,z],.6,.9,'wood',GT);beam([29.5+s*8,yy(37.5)-.7,z],[29.5,yy(37.5)-.7,z],.5,.7,'wood',GT)}for(let i=0;i<4;i++)light([26+(i%2)*7,yy(29.5)-3,19+(i>>1)*12],'moon',260,{n:[0,-1,0],rad:4})});
 prop('dragon_skeleton',[29.5,35.6,25],14,.52);
 lamp([18,37.4,26],50);lamp([41.4,37.4,28],44);lamp([29.5,37.6,43.6],40);
 prop('telescope',[41,y,18.6],140,1.3);prop('armchair',[41.6,y,40.6],-120,1);prop('table_round',[41,y,36],0,.8);
 mark('Skeleton',29.5,35.6,25,29.5,0);mark('Balcony1',18.4,UP,30,30,25);mark('Balcony2',40.8,UP,28,30,25);mark('Balcony3',18,y,20,30,25);mark('Balcony4',41,y,24,30,25);mark('FinaleHollow',29.5,0,12.4,29.5,30);mark('Raid3b',29.5,0,20,29.5,0);
});
st(4,{},()=>{mark('Raid1',-8,0,3,0,14);mark('Raid3',-.6,0,42.8,-6,24);mark('Raid4',-6,UP,10.4,0,20)});st(4,{to:4},()=>mark('Raid2',4.8,0,3.4,1,14));

/* people for scale: one queue, Ambrose by the fire, one of you behind the till */
K.reseed(707);
st(1,{late:1},()=>{
 person([1,0,10.4],180,{...slim('round','dress'),hat:'bonnet',extra:'basket',face:'round_button'},{outfit:'#6a4a6e',trim:'#d8c49a',hat:'#8a5a3a',hair:'#8a5a34'});
 person([-2.7,0,9.3],160,{...slim('long','coat'),hat:'top',stache:'curl',extra:'cane'},{outfit:'#2f4a5a',vest:'#8a6a3a',legs:'#3a3230',hat:'#241f1f',hair:'#2a2220',beard:'#2a2220'});
 person([-6,0,7.8],150,{...slim('young','traveller'),hat:'pointy',extra:'scarf'},{outfit:'#7a4a32',trim:'#c9a24a',hat:'#4a5a3a',legs:'#4a3a2c',hair:'#b0683a'});
 person([10.35,.35,8.6],20,{head:'round',face:'round_bulb',brow:'bushy',lips:'bare',beard:'long',stache:'full',hair:'wild',hairtop:'wild',hat:'wide',fit:'robe_stout',outfit:'robe',cape:'long_stout',cloak:'long'},{outfit:'#6a5638',cloak:'#2f5b45',hat:'#4a5a3a',trim:'#a98a4a',beard:'#cfc8b8',hair:'#cfc8b8'},{s:.93});
 person([1,0,17.4],0,{...slim('young','apron'),brow:'thin',hairtop:'curly',hair:'curly'},{outfit:'#d9c49a',vest:'#6a4a30',legs:'#3f3832',hair:'#5a3422'},{s:.96})});
st(5,{late:1},()=>{person([25.6,0,14],-20,{...slim('square','robe'),hat:'wide',beard:'braided',extra:'satchel'},{outfit:'#7c2b35',hat:'#3a2a2a',beard:'#8a5a34',hair:'#8a5a34'});person([40.6,UP,25],80,{...slim('long','dress'),hair:'bun',hairtop:'bun',extra:'glasses'},{outfit:'#33594d',trim:'#d9c49a',hair:'#6a6460'})});
st(2,{late:1},()=>person([-8.6,0,40.2],180,{...slim('square','apron'),hat:'cap'},{outfit:'#c9b183',vest:'#5a3a25',legs:'#3a3230',hat:'#5a4a3a',hair:'#2a2220'}));
/* ground, so that nothing floats */
K.reseed(808);
st(1,{},()=>{bb(-15,15,-1.2,-.4,-9,0,'stone','#5d574e',{only:['+y'],seg:3})});
st(1,{to:1},()=>bb(-15,15,-1.2,-.4,24.8,46,'ground','#3f382c',{only:['+y'],seg:4}));st(1,{to:4},()=>bb(15,44,-1.2,-.4,3,46,'ground','#3f3a2c',{only:['+y'],seg:4}));
