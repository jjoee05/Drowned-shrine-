// The wand shop's own front (stages 1-3): x -15..15, ground wall 13.2 high, door at -8, bay at 5. Built in world space: put it at the identity.
import {J,hewn,plaster,laths,nogging,stone,tiles,leaded,board,pieces,Soup,bake,rng,put,cb,shade,sh,lat,rod,limb,text,boss,scroll,n2,fbm,lerp,ss,cl,sin,cos,PI,T} from './front_lib.mjs';
const TM='#6b5140',Z=-.5,PZ=-.22;
const post=(x,y0,y1,w=.85,o={})=>hewn([x,y0,Z],[x+(o.lean||0),y1,Z],w,.7,{pegs:[[y1-y0-.55,-.18],[y1-y0-.75,.2]],...o});
const rail=(x0,x1,y,w=.55,o={})=>hewn([x0,y,Z+.06],[x1,y+(o.d||0),Z+.06],w,.5,{pegs:[[.3],[x1-x0-.3]],...o});
const brace=(a,b,o={})=>hewn([...a,Z+.1],[...b,Z+.1],.5,.4,{bow:o.bow??.35,checks:1,...o});
const U=[0,13.2,-1.7],H2=8,sag=x=>-.34*cos(x/15*PI/2);
export default k=>{const out=[],R=rng(41);
 {const m=k.model('front_shop',{height:28,pack:'front'}).bone('Root',null,[0,0,0]),tm=[],pl=[],br=[],st=[],la=[];
 // ground floor frame
 for(const x of[-14.55,-11.3,-4.7,-1.05,11.05,14.55])tm.push(post(x,.9,13.1));
 tm.push(rail(-14.2,-11.7,7.1),rail(-4.3,-1.45,6.9,.6),rail(11.45,14.15,6.4),rail(-11,-5,9.05,.6),rail(-14.4,14.4,12.55,.6));
 tm.push(brace([-14.1,7.5],[-11.9,12.1]),brace([-14.1,1.6],[-11.9,6.7],{bow:-.4}),brace([-1.5,7.4],[-4.2,12.1],{bow:-.4}),brace([14.1,6.8],[11.6,12.1],{bow:-.4}));
 // plinth, block by block
 for(const[a,b]of[[-15.2,-10.9],[-5.1,-.5],[10.6,15.2]])for(const[y,h]of[[0,.72],[.72,.6]]){let x=a;while(x<b-.05){let w=R.r(.9,1.7);if(b-x-w<.6)w=b-x;st.push(stone(x,x+w,y,y+h,-.62+(y?.06:0),.7,R));x+=w}}
 pl.push(plaster(-14.2,-11.6,1.3,12.4,PZ,{seed:3,base:1.3,cracks:4}),plaster(-11.1,-4.9,9.2,12.4,PZ,{seed:4,cracks:3}),plaster(-.8,10.8,10.4,12.4,PZ,{seed:5,res:.5,cracks:0}));
 const h1={x:-2.7,y:10.1,r:.75},h2={x:12.9,y:4.3,r:1.05};
 pl.push(plaster(-4.4,-1.3,7.1,12.4,PZ,{seed:6,cracks:4,holes:[h1]}),plaster(11.3,14.3,1.3,12.4,PZ,{seed:9,base:1.3,cracks:5,holes:[h2]}));
 la.push(laths(h1,-.08,R),laths(h2,-.08,R));
 br.push(nogging(-4.4,-1.4,1.3,6.7,-.36,R));
 // jetty: sagging bressumer, joist ends, frame of the first floor
 {const n=22;for(let i=0;i<n;i++){const a=-15.3+30.6*i/n,b=-15.3+30.6*(i+1)/n;}
  const S=new Soup(),N=110,f=(i,j)=>{const x=lerp(-15.35,15.35,i/N),p=[[.1,-1.15],[0,-2.12],[.09,-2.2],[.5,-2.23],[.92,-2.2],[1.05,-2.1],[1.1,-1.7]][j],vine=j==3?.0:0;return[x,12.95+sag(x)+p[0]*1.0+.03*n2(x*1.7,j),p[1]+.045*n2(x*2.1,j*1.3+4)+vine]};for(let i=0;i<N;i++)for(let j=0;j<6;j++){const q=[f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1)];S.quad(...q,q.map((v,z)=>(.72+.4*n2(v[0]*.6,v[1]*9))*(j==0?.6:1)),j==0?[0,-1,-.2]:j==5?[0,1,-.3]:[0,0,-1])}tm.push(S.geo());
  // carving: a running vine along the bressumer
  const vine=[];for(let i=0;i<=60;i++){const x=lerp(-14.6,14.6,i/60);vine.push([x,13.45+sag(x)+.17*sin(x*2.1),-2.22])}tm.push(shade(limb(vine,()=>.045,180,5),()=>1));for(let i=0;i<27;i++){const x=-14.2+i*1.09,up=i%2?1:-1;tm.push(put(J(boss(.17,5,.045)),x,13.45+sag(x)-up*.17,-2.24,0,0,i))}
  for(let i=0;i<23;i++){const x=-14.3+i*1.3;tm.push(shade(put(cb(.5,.5,1.5,.05),x,12.78+sag(x)*.9,-1.25,0,0,R.r(-.06,.06)),(a,b,c)=>.55+.4*n2(a*9,b*9)))}}
 const c0=-14.4,cell=28.8/4,WX=[0,1,2,3].map(i=>c0+cell*(i+.5)),y0=14,y1=21.1,UZ=-2.0,up=(x,w)=>hewn([x,y0+sag(x),UZ],[x+R.r(-.06,.06),y1,UZ],w,.55,{pegs:[[.35],[6.5]]});
 tm.push(up(-14.6,.9),up(14.6,.9),hewn([-15.2,21.1,UZ-.05],[15.2,21.1,UZ-.05],.7,.6,{checks:4}),hewn([-14.3,16.0-.2,UZ+.06],[14.3,16-.2,UZ+.06],.45,.45,{checks:3,bow:-.25}));
 WX.forEach((x,i)=>{tm.push(up(x-2.05,.5),up(x+2.05,.5),hewn([x-1.8,20.35,UZ+.05],[x+1.8,20.35,UZ+.05],.42,.45));for(const s of[-1,1])tm.push(hewn([x-1.75*s,14.1+sag(x),UZ+.12+s*.03],[x+1.75*s,15.5,UZ+.12+s*.03],.34,.35,{bow:.18,checks:0}));
  for(const s of[-1,1]){const a=x+s*2.3,b=x+s*3.45;if((i==0&&s<0)||(i==3&&s>0))tm.push(hewn([a,20.6,UZ+.1],[b-s*.1,16.1,UZ+.1],.45,.4,{bow:s*.3}));else if((i%2==0)==(s>0))tm.push(hewn([a,16.1,UZ+.1],[b+s*1.2,20.7,UZ+.1],.45,.4,{bow:s*.3}))}});
 for(let i=0;i<=4;i++){const a=i==0?-14.5:WX[i-1]+1.95,b=i==4?14.5:WX[i]-1.95;pl.push(plaster(a,b,13.8,21,-1.75,{seed:20+i,res:.3,cracks:3,base:13.8,holes:i==2?[{x:.1,y:18.6,r:.62}]:[]}))}la.push(laths({x:.1,y:18.6,r:.62},-1.6,R));for(const x of WX)pl.push(plaster(x-2,x+2,13.8,15.8,-1.75,{seed:31+x|0,res:.35,cracks:1}));
 // corbels
 for(const x of[-14.55,-11.3,-4.7,-1.05,11.05,14.55]){const g=new T.ExtrudeGeometry(new T.Shape([[0,0],[0,2.1],[1.5,2.1],[1.5,1.75],[1.15,1.6],[.95,1.2],[.62,.95],[.5,.55],[.2,.35],[.14,0]].map(p=>new T.Vector2(...p))),{depth:.62,bevelEnabled:true,bevelSize:.04,bevelThickness:.04,bevelSegments:1});g.translate(0,0,-.31);tm.push(shade(put(g,x,10.75,-.45,0,PI/2,0),(a,b,c)=>.65+.4*n2(c*3,b*3)));tm.push(put(scroll(.3,.05,1.5,1),x+.42,12.45,-1.1,0,PI/2,0),put(J(boss(.24,7,.08)),x,12.1,-1.72,.25,0,0))}
 // roof
 const p=52*PI/180,u=[0,sin(p),cos(p)],n=[0,cos(p),-sin(p)],dorm=x=>Math.abs(Math.abs(x)-6.5)<2.1;const t=tiles([0,19.7,-3.25],u,n,31.4,13.3,R,{sag:(x,y)=>.45*cos(x/15.7*PI/2)*ss(0,8,y)+.12*n2(x*.4,y*.4),skip:(x,y)=>dorm(x)&&y>3.2&&y<9-Math.abs(Math.abs(x)-6.5)*1.2,miss:.02,slip:.03});
 pieces(m,'tileA',[t.tiles[0]],{color:'#a35f45',mat:'Slate'});pieces(m,'tileB',[t.tiles[1]],{color:'#8a4a3a',mat:'Slate'});pieces(m,'tileC',[t.tiles[2]],{color:'#b57a55',mat:'Slate'});pieces(m,'batten',[t.batten],{color:'#6a5642',mat:'Wood'});
 const moss=t.moss;for(let i=0;i<30;i++){const x=-15.3+i*1.055,q=t.w(-x,13.3,.1);tm;const g=put(new T.CylinderGeometry(.42,.42,1.08,9,1,true,0,PI),x,q[1]+.1,q[2],0,0,PI/2+R.r(-.03,.03));const cc=shade(put(g,0,0,0),()=>R.r(.75,1));(m._r??=[]).push(cc)}
 // hood over the door
 for(const s of[-1,1]){const a=36*PI/180,hd=tiles([-8+s*3.75,10.1,-2.1],[-s*cos(a),sin(a),0],[s*sin(a),cos(a),0],3.6,4.5,R,{tw:.6,ex:.56,moss:.3,miss:.01});(m._h??=[]).push(...hd.tiles);moss.push(...hd.moss);tm.push(hewn([-8+s*3.85,9.85,-3.95],[-8,12.75,-3.95],.5,.22,{bow:s*.12,row:.2}));tm.push(hewn([-8+s*2.95,8.6,-.6],[-8+s*2.95,10.3,-.6],.55,.5),rod([-8+s*2.95,8.9,-.7],[-8+s*2.95,10.4,-3.5],.2,7))}tm.push(put(J(boss(.42,9,.1)),-8,12.1,-4.12));
 pieces(m,'hood',m._h,{color:'#9a5a44',mat:'Slate'});pieces(m,'ridge',m._r,{color:'#94523e',mat:'Slate'});pieces(m,'moss',moss,{color:'#6f7d3a',mat:'Grass',shadow:false});
 pieces(m,'frame',tm,{color:TM,mat:'Wood'});pieces(m,'plaster',pl,{color:'#c9b48c',mat:'Plaster'});pieces(m,'lath',la,{color:'#a98a62',mat:'Wood',shadow:false});pieces(m,'brick',br,{color:'#a8604a',mat:'Limestone'});pieces(m,'stone',st,{color:'#a59a88',mat:'Limestone'});
 // gutter + brackets + downpipe
 const ir=[];{const S=new Soup();for(let i=0;i<60;i++)for(let j=0;j<6;j++){const f=(a,b)=>{const x=lerp(-15.6,15.6,a/60),q=PI+b/6*PI;return[x,19.75-.012*(x+15)+.05*n2(x*.6,3)+.2*sin(q),-3.42+.22*cos(q)]};S.quad(f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1),.7+.3*n2(i*.4,j),[0,-1,-.6])}ir.push(S.geo());for(let i=0;i<9;i++)ir.push(put(cb(.09,.5,.12),-14.6+i*3.65,19.75,-3.62));ir.push(limb([[-14.95,19.5,-3.4],[-14.95,18.9,-3.2],[-15,18.4,-2.55],[-15,17,-2.5],[-15,14.2,-2.5],[-15,13,-1.9],[-14.95,12.2,-.85],[-14.95,8,-.85],[-14.95,3.4,-.85],[-14.8,3,-1.15]],()=>.17,60,8));for(const y of[17,12,9.4,6.4])ir.push(put(lat([[.17,-.12],[.24,-.1],[.24,.1],[.17,.12]],9),-14.95,y,y>13?-2.5:-.85))}
 pieces(m,'iron',ir,{color:'#4c4b4c',mat:'Metal'});
 bake(m,{floor:false,k:.7,res:150,reach:7});out.push(m)}
 // bay window as found: rotten sill, lost panes, boards
 {const m=k.model('front_bay_old',{height:12,pack:'front'}).bone('Root',null,[0,0,0]),w=[],pt=[],bd=[],nl=[],ru=[],x0=-.5,x1=10.5,zf=-2.5,cw=11/4;
 w.push(hewn([x0-.2,.35,zf],[x1+.2,.35,zf],.7,2.3),hewn([x0-.3,10.75,zf-.2],[x1+.3,10.75,zf-.2],.6,2.6));for(let i=0;i<4;i++){const a=x0+cw*i+.3,b=a+cw-.6;pt.push(shade(put(cb(cw-.02,2,.2,.03),(a+b)/2,1.6,zf+.1),(x,y)=>.6+.3*n2(x*3,y*3)));const S=new Soup(),fr=[[a,.85,0],[b,.85,0],[b,2.35,0],[a,2.35,0]],inn=[[a+.28,1.12],[b-.28,1.12],[b-.28,2.1],[a+.28,2.1]];for(let q=0;q<4;q++){const r=(q+1)%4;S.quad([fr[q][0],fr[q][1],zf-.02],[fr[r][0],fr[r][1],zf-.02],[inn[r][0],inn[r][1],zf-.17],[inn[q][0],inn[q][1],zf-.17],[.6,.9,.75,.45][q],[0,0,-1])}S.quad(...inn.map(v=>[...v,zf-.17]),.85,[0,0,-1]);pt.push(S.geo())}
 {const S=new Soup(),N=44,f=(i,j)=>{const x=lerp(x0-.55,x1+.55,i/N),q=[[2.55,.1],[2.52,-.62],[2.66,-.7],[2.8,-.66],[2.95,1]][j];return[x,q[0]-.13*sin((x-x0)/11*PI)+.05*n2(x*1.3,1)+(n2(x*2.6,7)>.72&&j<4&&j>0?-.03:0),zf+q[1]+(j&&j<4?.12*Math.max(0,n2(x*1.9,5)-.6)*2:0)]};for(let i=0;i<N;i++)for(let j=0;j<4;j++){const q=[f(i,j),f(i+1,j),f(i+1,j+1),f(i,j+1)];S.quad(...q,q.map(v=>.55+.5*n2(v[0]*4,v[2]*5+j)),[[0,-1,0],[0,0,-1],[0,.4,-1],[0,1,0]][j])}pt.push(S.geo())}
 for(let i=0;i<=4;i++)pt.push(hewn([x0+cw*i,2.8,zf-.05],[x0+cw*i,10.5,zf-.05],i%4?.3:.55,.45,{row:.4,amp:.025,checks:1}));pt.push(hewn([x0,8.0,zf-.02],[x1,8.0,zf-.02],.28,.4,{row:.5,amp:.02}));
 for(const s of[x0,x1])for(const y of[3,8,10.3])pt.push(put(cb(.4,.25,2.4,.03),s,y,-1.25));
 const lead=[],gl=[];for(let i=0;i<4;i++){const a=x0+cw*i+.16,b=a+cw-.32,l=leaded(a,b,2.95,7.86,zf+.08,.62,R,{gone:(x,y)=>n2(x*.9+3,y*.9)>.68});lead.push(l.lead);gl.push(l.glass);
  // bullseye lights over the transom
  for(let q=0;q<2;q++){const cx=a+(b-a)*(q+.5)/2,cy=9.25,r=.6;const g=put(lat([[0,.13],[.05,.12],[.1,.05],[.2,.075],[.3,.045],[.4,.07],[.5,.045],[r,.03]],18),cx,cy,zf+.08,-PI/2,0,0);gl.push(g);lead.push(put(new T.TorusGeometry(r,.04,4,18),cx,cy,zf+.06));for(const[dx,dy]of[[1,0],[-1,0],[0,1],[0,-1]])lead.push(rod([cx+dx*r,cy+dy*r,zf+.06],[cx+dx*(dx?(b-a)/4:0),cy+dy*1.05,zf+.06],.03,4))}}
 pieces(m,'lead',lead,{color:'#6d7076',mat:'Metal',shadow:false});pieces(m,'glass',gl,{color:'#8fa6b4',mat:'Glass',trans:.45,refl:.1,shadow:false});
 const B=(c,l,h,a,o)=>{const q=board(c,l,h,a,R,o);bd.push(q.wood);nl.push(...q.nails);ru.push(q.rust)},N=(l,h,skip)=>[[-l/2+.5,h*.2],[-l/2+.7,-h*.22],[l/2-.55,h*.15],[l/2-.45,-h*.2]].filter((_,i)=>i!=skip);
 B([5,3.75,-2.85],12.3,1,-3,{nails:N(12.3,1,1),splits:[[-6,2.4]]});B([4.8,5.45,-2.95],11.9,.95,2.5,{nails:N(11.9,.95),splits:[[3.7,2.2]]});B([5.3,7.0,-2.85],12.6,.9,-6.5,{nails:N(12.6,.9,2),splits:[[-6.2,3]]});B([4.9,8.7,-2.97],11.7,1.05,4,{nails:N(11.7,1.05)});B([5.2,10,-2.86],12,.85,-1.5,{nails:N(12,.85,0),splits:[[4,2]]});
 B([-8,2.9,-.78],7.3,.95,6,{nails:N(7.3,.95),splits:[[1.8,1.7]]});B([-8.1,5.0,-.8],7.5,1,-8,{nails:N(7.5,1,3)});B([-7.9,7.3,-.78],7.1,.9,4,{nails:N(7.1,.9),splits:[[-3.4,1.6]]});
 pieces(m,'beams',w,{color:TM,mat:'Wood'});pieces(m,'paint',pt,{color:'#6f8877',slot:'paint',mat:'Wood'});pieces(m,'boards',bd,{color:'#a59a86',mat:'Wood'});pieces(m,'nails',nl,{color:'#4a3a33',mat:'CorrodedMetal',shadow:false});pieces(m,'rust',ru,{color:'#7a4a30',mat:'Wood',shadow:false});
 // fascia: moulded board slipped at one end, two letters gone
 const F=g=>put(g,5,11.75,-2.95,0,0,-.035),fs=[shade(cb(12.6,1.75,.3,.05),(x,y)=>.55+.45*n2(x*2.2,y*3)),...[-1,1].map(s=>put(cb(13,.22,.5,.06),0,s*.92,-.05))];pieces(m,'fascia',fs.map(F),{color:'#4a6055',mat:'Wood'});
 pieces(m,'letters',[F(put(text('A. W CK, W NDS',1,{w:.2}),0,.02,-.17))],{color:'#cfae6a',mat:'Metal',shadow:false});pieces(m,'ghost',[F(put(text('      I     A     ',1,{w:.2}),0,.02,-.165))],{color:'#75897a',mat:'Wood',shadow:false});
 bake(m,{floor:false,k:.6,res:110,reach:6});out.push(m)}
 // casement
 {const m=k.model('front_casement',{height:5,pack:'front'}).bone('Root',null,[0,0,0]),w=[],l=leaded(-1.5,1.5,-2.1,2.1,.05,.6,R,{});for(const x of[-1.62,0,1.62])w.push(hewn([x,-2.2,-.12],[x,2.2,-.12],x?.32:.22,.35,{row:.4,amp:.02,checks:0,grain:2}));for(const y of[-2.2,2.2])w.push(hewn([-1.8,y,-.14],[1.8,y,-.14],.3,.4,{row:.4,amp:.02,checks:0,grain:2}));w.push(put(cb(4.1,.16,.75,.04),0,-2.42,-.3,-.08,0,.01));
 pieces(m,'wood',w,{color:'#5f4a3a',slot:'wood',mat:'Wood'});pieces(m,'lead',[l.lead],{color:'#6d7076',mat:'Metal',shadow:false});pieces(m,'glass',[l.glass],{color:'#7f95aa',mat:'Glass',trans:.45,refl:.12,shadow:false});out.push(m)}
 return out};
