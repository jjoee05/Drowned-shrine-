// WHAT STANDS IN THE ROOMS: scans of real things (CC0, Poly Haven; tools/scans/rooms.mjs), and what cannot be had as a scan modelled with true relief in photographs. Owner: third chat (talk/rooms.md). Fronts look to -Z, all stand on y = 0, studs.
//   room_armchair room_table room_chest room_clock (no hands: the map puts them on, at y 7.27) room_mantel room_goblet room_cabinet room_drawers room_throne
//   room_candlestick room_candelabra room_chandelier (hangs from its origin) room_candles (a dish of burnt-down candles) room_candle (one)
//   room_picture  a gilt frame with an old landscape in it, bottom centre at the origin, back on z = 0, like inner_portrait
//   room_tea      a pot, two cups and the sugar on a tray     room_vice room_plane room_saw room_hammer    the bench's tools, lying down where they lie down
//   room_logs     the hearth's own wood: three split logs across two iron dogs, burnt from below
//   room_bar room_post room_drum room_disc    plain round shapes, stretched to size by S.finish     room_flags_a|b|c, room_compass    floors
import fs from 'fs';import path from 'path';
import {T,V,sin,cos,PI,abs,min,max,exp,floor,hypot,sqrt,lerp,cl,ss} from '../lib/kit.mjs';import {noise} from './_nature.mjs';import {photo} from './_real.mjs';
const D=path.resolve(import.meta.dirname,'../scans')+'/',IX=JSON.parse(fs.readFileSync(D+'rooms.json'));
export class Bag{constructor(skin){this.skin=skin;this.P=[];this.N=[];this.U=[];this.C=[]}
 tri(a,b,c){for(const[p,n,u,w,k]of[a,b,c]){this.P.push(p.x,p.y,p.z);this.N.push(n.x,n.y,n.z);this.U.push(u,w);const g=cl(k,0,1.3);this.C.push(g,g,g)}}
 grid(f,nu,nv,o={}){const k0=this.P.length,e=1e-3,pt=(u,v)=>V(...f(u,v)),rows=[];let last=V(0,1,0);
  for(let i=0;i<=nu;i++){const row=[];for(let j=0;j<=nv;j++){const u=i/nu,v=j/nv,p=pt(u,v),du=pt(min(1,u+e),v).sub(pt(max(0,u-e),v)),dv=pt(u,v+e).sub(pt(u,v-e));let n=du.cross(dv);if(n.lengthSq()<1e-16)n=last.clone();else n.normalize();if(o.flip)n.negate();last=n;const[s,t]=o.uv?o.uv(u,v,p):[u,v];row.push([p,n,s,t,typeof o.c=='function'?o.c(u,v,p,n):o.c??1])}rows.push(row)}
  for(let i=0;i<nu;i++)for(let j=0;j<nv;j++){const a=rows[i][j],b=rows[i+1][j],c=rows[i+1][j+1],d=rows[i][j+1];for(const[x,y,z]of[[a,b,c],[a,c,d]]){const fn=y[0].clone().sub(x[0]).cross(z[0].clone().sub(x[0]));if(fn.lengthSq()<1e-14)continue;if(fn.dot(x[1].clone().add(y[1]).add(z[1]))<0)this.tri(x,z,y);else this.tri(x,y,z)}}if(o.flip===undefined)this.out(k0);return this}
 // a closed shape made inside out is turned right side out (Roblox draws one side only). o.flip, given either way, says: leave it
 out(k0){const P=this.P,N=this.N,n=P.length-k0;let c=[0,0,0],v=0,a=0;for(let i=0;i<n;i++)c[i%3]+=P[k0+i]/(n/3);for(let i=k0;i<P.length;i+=9){const q=[0,3,6].map(j=>V(P[i+j]-c[0],P[i+j+1]-c[1],P[i+j+2]-c[2])),t=q[0].dot(q[1].clone().cross(q[2]));v+=t;a+=abs(t)}if(!(a>1e-9&&v/a<-.5))return;
  for(let i=k0;i<P.length;i++)N[i]=-N[i];for(let t=k0/9;t<P.length/9;t++)for(const[A,s]of[[P,3],[N,3],[this.C,3],[this.U,2]])for(let j=0;j<s;j++){const x=(t*3+1)*s+j,y=(t*3+2)*s+j,h=A[x];A[x]=A[y];A[y]=h}}
 // a scanned thing: s studs a metre, m = where it goes, c(p,n) = shade (default: darker low down and underneath), uv(u,v) → its place on the sheet
 scan(name,s,{from=name,turn=true,m=null,c,uv,y0=null}={}){const q=IX[name],o=IX[from],f=fs.readFileSync(D+'r_'+name+'.bin'),b=f.buffer.slice(f.byteOffset,f.byteOffset+f.length),v=new Float32Array(b,0,q.v*8),ix=new Uint16Array(b,q.v*32,q.i),cx=(o.lo[0]+o.hi[0])/2,cz=(o.lo[2]+o.hi[2])/2,Y=y0??o.lo[1],pt=[],nm=m&&new T.Matrix3().getNormalMatrix(m);
  for(let i=0;i<v.length;i+=8){const p=V((v[i]-cx)*s,(v[i+1]-Y)*s,(v[i+2]-cz)*s),n=V(v[i+3],v[i+4],v[i+5]);if(turn){p.x=-p.x;p.z=-p.z;n.x=-n.x;n.z=-n.z}const k=c?c(p,n):lerp(.62,1,ss(0,.35,p.y))*lerp(.78,1,ss(-1,.1,n.y));if(m){p.applyMatrix4(m);n.applyMatrix3(nm).normalize()}const[a,w]=uv?uv(v[i+6],v[i+7]):[v[i+6],v[i+7]];pt.push([p,n,a,w,k])}
  for(let i=0;i<ix.length;i+=3)this.tri(pt[ix[i]],pt[ix[i+1]],pt[ix[i+2]]);return this}
 geo(){const g=new T.BufferGeometry();for(const[k,a,n]of[['position',this.P,3],['normal',this.N,3],['color',this.C,3],['uv',this.U,2]])g.setAttribute(k,new T.Float32BufferAttribute(a,n));if(this.skin)g.userData.skin=this.skin;return g}}
const mat=(x,y,z,ry=0,rx=0,rz=0,s=1)=>new T.Matrix4().compose(V(x,y,z),new T.Quaternion().setFromEuler(new T.Euler(rx,ry,rz,'YXZ')),V(s,s,s));
const dim=(n,i)=>IX[n].hi[i]-IX[n].lo[i];
// candle wax and flames. WAX = the wax cell of the paper sheet
const WAX=(u,v)=>[(934+88*cl(u,.02,.98))/1024,(818+204*cl(v,.02,.98))/1024];
export const candle=(wax,wick,fl,x,y,z,r,h,sd,o={})=>{const lean=o.lean||0,N=noise,drip=[0,1,2,3,4].map(i=>[sd*2.1+i*1.35+.4*sin(sd*7+i),.35+.6*abs(sin(sd*3.3+i*2.2)),.25+.25*abs(cos(sd+i))]);
 wax.grid((u,v)=>{const a=v*2*PI,t=u,yy=t*h;let R=r*(1.06-.06*t)*(1+.05*N(cos(a)*2+sd,yy*2,sin(a)*2));for(const[d,l,w]of drip){const da=Math.atan2(sin(a-d),cos(a-d)),run=ss(1-l-.1,1-l+.05,t);R+=r*.16*exp(-((da/w)**2)*3)*run*(1+.7*exp(-(((t-(1-l))/.05)**2)))}const rim=t>.93?(t-.93)/.07:0;R*=1-.1*rim*rim;return[x+cos(a)*R+lean*yy,y+yy-(rim>0?.06*r*sin(a*2+sd):0),z+sin(a)*R]},18,16,{uv:(u,v)=>WAX(.1+.8*abs(v*2-1),1-u*.8),c:(u,v)=>lerp(.72,1.12,ss(.1,1,u))});
 wax.grid((u,v)=>{const a=v*2*PI,q=(1-u)*r*.92,d=.16*r*(1-ss(.35,1,q/r));return[x+cos(a)*q+lean*h,y+h-.01-d,z+sin(a)*q]},4,16,{flip:false,uv:(u,v)=>WAX(.5+.3*cos(v*6.28)*(1-u),.1+.1*sin(v*6.28)*(1-u)),c:u=>lerp(1.05,1.25,u)});
 wick.grid((u,v)=>{const a=v*2*PI,q=.09*r*(1-.4*u);return[x+cos(a)*q+lean*h+.05*r*u,y+h-.18*r+u*.5*r+.05,z+sin(a)*q]},3,5,{c:.18});
 if(fl){const H=o.flame||.3,W=H*.2;fl.grid((u,v)=>{const a=v*2*PI,q=W*sin(PI*u**.55)*(1-.45*u);return[x+cos(a)*q+lean*h+.05*r+.02*u*sin(sd*9),y+h+.12*r+.04+u*H,z+sin(a)*q]},9,9)}};
export default k=>{const out=[];
 const mk=(name,h,pieces)=>{const m=k.model(name,{height:+h.toFixed(2),pack:'rooms'});m.bone('Root',null,[0,0,0]);for(const[id,g,o]of pieces)m.piece(id,'Root',g.geo?g.geo():g,{shape:'Block',mat:'Wood',color:'#ffffff',...o});out.push(m)};
 const FL={color:'#ffb14a',mat:'Neon',slot:'flame',shape:'Ball',shadow:false,ao:false},WICK={mat:'Fabric',color:'#1a1512',shadow:false},B=s=>new Bag(s);
 // ── furniture and things, as scanned
 for(const[n,s,mt,sh]of[['armchair',4.75,'Fabric','chair'],['chest',3.7,'Wood','chest'],['clock',4.2,'Wood','clock'],['mantel',4.6,'Wood','mantel'],['goblet',3.1,'Metal','goblet'],['cabinet',3.5,'Wood','cabinet'],['drawers',2.9,'Wood','drawers'],['throne',3.15,'Wood','throne']])mk('room_'+n,dim(sh,1)*s,[['body',B(IX[sh].sheet).scan(sh,s),{mat:mt}]]);
{ const g=B(null).scan('table',2.98,{c:(p,n)=>lerp(.5,1,ss(-1,.2,n.y))*lerp(.7,1,ss(0,.6,p.y))}).geo(),t=photo(g,'room_oak',3.1);mk('room_table',dim('table',1)*2.98,[['body',t,{color:'#a9826c'}]])}
 mk('room_vice',1.1,[['body',B('room_kit_e').scan('vice',3.8),{mat:'Metal'}]]);
 mk('room_plane',.7,[['body',B('room_kit_e').scan('plane',3.4),{mat:'Metal'}]]);
 mk('room_saw',.14,[['body',B('room_kit_e').scan('saw',3.6,{m:mat(0,.09,0,0,0,PI/2).multiply(mat(0,-dim('saw',1)*1.8,0)),c:()=>.95}),{mat:'Metal',shadow:false}]]);
 mk('room_hammer',.2,[['body',B('room_kit_e').scan('hammer',3.6,{m:mat(0,.06,0,.4,PI/2,0).multiply(mat(0,-dim('hammer',1)*1.8,0)),c:()=>.95}),{mat:'Metal',shadow:false}]]);
 { const t=B('room_kit_a'),s=4.2,tr=mat(0,.09,0);t.scan('teapot',s,{m:mat(.12,.1,0,2.2)}).scan('cup',s*.82,{m:mat(-.72,.09,-.28,.4)}).scan('sugar',s,{m:mat(.75,.1,-.32,1)});
  const W=B('room_oak');W.grid((u,v)=>{const a=v*2*PI,ex=.6,c=cos(a),q=sin(a),X=Math.sign(c)*abs(c)**ex*1.15,Z=Math.sign(q)*abs(q)**ex*.72,p=[[1,0],[1.02,.03],[1.02,.15],[.98,.17],[.95,.15],[.94,.09],[0,.085]],i=min(5,floor(u*6)),f=u*6-i,r=lerp(p[i][0],p[i+1][0],f),y=lerp(p[i][1],p[i+1][1],f);return[X*r,y,Z*r]},24,40,{uv:(u,v,p)=>[p.z/2.4+.3,p.x/2.4+p.y],c:(u,v,p,n)=>lerp(.7,1,ss(0,.12,p.y))*lerp(.8,1,ss(.6,1.1,hypot(p.x,p.z*1.5))*1)});
  mk('room_tea',1.2,[['china',t,{mat:'SmoothPlastic'}],['tray',W,{color:'#a08876'}]])}
 { // the hanging one: origin at the top of its chain, 7 down like `chandelier`
  const s=5.6,h=dim('chandelier',1)*s;mk('room_chandelier',h,[['brass',B('room_kit_c').scan('chandelier',s,{m:mat(0,-h,0),c:(p,n)=>lerp(.8,1.05,ss(-1,.6,n.y))}),{mat:'Metal'}]])}
 // ── candles
 { const s=3.9,h=dim('candlestick',1)*s,b=B('room_kit_c').scan('candlestick',s),w=B(null),f=B(null),y=h;mk('room_candlestick',h,[['brass',b,{mat:'Metal'}],['flame',(f.grid((u,v)=>{const a=v*2*PI,q=.055*sin(PI*u**.55)*(1-.45*u);return[cos(a)*q,y-.01+u*.3,sin(a)*q]},9,9),f),FL]])}
 { const s=3.4,h=dim('candelabra',1)*s;mk('room_candelabra',h,[['brass',B('room_kit_c').scan('candelabra',s),{mat:'Metal'}]])}
 { const w=B('room_paper'),wi=B(null),f=B(null),d=B('room_brass');
  d.grid((u,v)=>{const a=v*2*PI,p=[[0,0],[.5,0],[.62,.03],[.72,.1],[.73,.12],[.69,.115],[.6,.055],[0,.05]],i=min(6,floor(u*7)),t=u*7-i,r=lerp(p[i][0],p[i+1][0],t)*(1+.015*sin(a*3+1));return[cos(a)*r,lerp(p[i][1],p[i+1][1],t),sin(a)*r]},21,28,{uv:(u,v,p)=>[p.x/1.6+.5,p.z/1.6+.5],c:(u,v,p)=>lerp(.6,1,ss(0,.1,p.y))});
  candle(w,wi,f,-.22,.05,.12,.16,1.05,1.3);candle(w,wi,f,.24,.05,.18,.14,.72,2.9,{lean:.03});candle(w,wi,f,.05,.05,-.27,.15,.42,5.1,{lean:-.02});
  w.grid((u,v)=>{const a=v*2*PI,r=u*(.5+.07*sin(a*3+.6)+.05*sin(a*5+2));return[cos(a)*r,.05+.045*(1-u**3),sin(a)*r]},6,26,{uv:(u,v)=>WAX(.5+.4*u*cos(v*6.28),.6+.3*u*sin(v*6.28)),c:u=>lerp(1,.85,u)});
  mk('room_candles',1.5,[['wax',w,{mat:'SmoothPlastic'}],['wick',wi,WICK],['dish',d,{mat:'Metal'}],['flame',f,FL]])}
 { const w=B('room_paper'),wi=B(null),f=B(null);candle(w,wi,f,0,0,0,.13,.72,4.2);mk('room_candle',1.1,[['wax',w,{mat:'SmoothPlastic'}],['wick',wi,WICK],['flame',f,FL]])}
 // ── the picture over the till
 { const s=4.25,W=dim('frame',0)*s,H=dim('frame',1)*s,f=B('room_kit_b').scan('frame',s,{c:(p,n)=>lerp(.72,1.06,ss(-.6,.7,n.y))*lerp(.9,1,ss(0,H,p.y))}),p=B('room_kit_b'),w=W*.76,h=H*.78,L=n=>.5+.5*n;
  p.grid((u,v)=>[lerp(-w/2,w/2,v),H/2-h/2+u*h,-.12-.02*sin(u*PI)*sin(v*PI)],8,8,{uv:(u,v)=>[L(lerp(.565,.045,v)),L(lerp(.79,.15,u))],c:(u,v)=>.5+.62*exp(-(((v-.4)/.5)**2)-(((u-.62)/.5)**2))});
  const bk=photo(new T.BoxGeometry(W*.9,H*.9,.06).translate(0,H/2,-.03),'board',4);mk('room_picture',H,[['frame',f,{mat:'Wood'}],['canvas',p,{mat:'Fabric',shadow:false}],['back',bk,{color:'#8a7866'}]])}
 // ── the hearth
 { const bark=B('oak'),wood=B('beam'),iron=B('iron');
  const log=(m,L,R,sd,split)=>{const A1=split?PI*1.05:2*PI,rr=(x,a)=>R*(1+.07*noise(x*1.2,a*2.2,sd)+.03*abs(sin(a*15+x*1.3)))*(1-.1*ss(.82,1,abs(x)/(L/2))*abs(noise(a*5,x,sd+3))),put=(p)=>{const q=V(...p).applyMatrix4(m);return[q.x,q.y,q.z]},ch=(p)=>lerp(.16,1,ss(.55,1.05,p.y+.25*noise(p.x*3,p.y*3,p.z*3+sd))); // charred black from below
   bark.grid((u,v)=>{const x=(u-.5)*L,a=v*A1,r=rr(x,a);return put([x,r*sin(a),r*cos(a)])},20,18,{uv:(u,v)=>[v*A1*R/2.2+sd*.3,u*L/2.2],c:(u,v,p)=>ch(p)*(.85+.25*noise(u*9,v*7,sd))});
   if(split)wood.grid((u,v)=>{const x=(u-.5)*L,t=v*2-1,r=t*rr(x,t<0?A1:0)*.99;return put([x,.02*noise(x*2,t*8,sd)+(t<0?r*sin(A1)*-1*-1:0),r])},20,10,{uv:(u,v)=>[v*R/1.4,u*L/2.4],c:(u,v,p)=>ch(p)*1.05});
   for(const e of[-1,1])wood.grid((u,v)=>{const a=v*A1,r=u*rr(e*L/2,a);return put([e*(L/2-.02*u+.02*sin(a*3)*u),r*sin(a),r*cos(a)])},5,16,{uv:(u,v)=>[.5+u*.2*cos(v*A1)+sd*.17,.5+u*.2*sin(v*A1)],c:(u,v,p)=>ch(p)*(1.05-.25*u*u)*(.85+.15*sin(u*26))})};
  log(mat(0,.62,.18,.05),2.7,.27,1,false);log(mat(.08,.66,-.42,-.09,.5),2.5,.3,2,true);log(mat(-.05,1.08,-.08,.16,-.35),2.35,.25,3,true);
  for(const x of[-.85,.85]){const bar=(a,b,r)=>{const A=V(...a),Q=V(...b),d=Q.clone().sub(A),L=d.length(),q=new T.Quaternion().setFromUnitVectors(V(0,1,0),d.normalize());iron.grid((u,v)=>{const w=v*2*PI,p=V(cos(w)*r*(1+.06*noise(u*9,w,x)),u*L,sin(w)*r).applyQuaternion(q).add(A);return[p.x,p.y,p.z]},6,8,{uv:(u,v)=>[v*.3,u*L/2],c:.8})};bar([x,.3,.6],[x,.32,-.95],.06);bar([x,0,-.8],[x,.95,-.86],.06);bar([x,0,.5],[x,.3,.52],.055);bar([x-.2,0,-.86],[x,.18,-.82],.05);bar([x+.2,0,-.86],[x,.18,-.82],.05);iron.grid((u,v)=>{const a=v*2*PI,b=u*PI;return[x+.1*sin(b)*cos(a),1.02+.1*cos(b),-.86+.1*sin(b)*sin(a)]},6,10,{uv:(u,v)=>[u*.2,v*.2]})}
  mk('room_logs',1.4,[['bark',bark,{color:'#cdbfae'}],['wood',wood,{color:'#e8d2ae'}],['dogs',iron,{mat:'CorrodedMetal'}]])}
 // ── the hoard: coin upon coin over a hidden heap, slid down at the sides; cups, a candlestick and a chest half drowned in it. About 6.4 across, 2.6 high. Coins are struck flat and worn, no two lying alike
 { let sd=11;const R=()=>{sd=(sd*16807)%2147483647;return sd/2147483647},H=(x,z)=>2.1*exp(-(x*x/3.4+z*z/2.6))+.5*exp(-((x-1.7)**2+(z+.9)**2)/1.1)+.16*noise(x*1.3,2,z*1.3)-.12,gold=[B('room_brass'),B('room_brass')],heap=B('room_brass'),cups=B('room_kit_c'),ch=B('room_kit_a');
  heap.grid((u,v)=>{const a=v*2*PI,r=u*3.1*(1+.1*sin(a*3)),x=cos(a)*r*1.05,z=sin(a)*r*.92;return[x,max(-.06,H(x,z)-.05),z]},16,30,{uv:(u,v,p)=>[p.x/2,p.z/2],c:.38});
  const coin=(b,x,y,z,n,r,k)=>{const q=new T.Quaternion().setFromUnitVectors(V(0,1,0),n),a0=R()*6,t=r*.13,c=V(x,y,z),P=(a,rr,h)=>V(cos(a)*rr,h,sin(a)*rr).applyQuaternion(q).add(c),N=(a,m)=>V(cos(a)*m,1,sin(a)*m).normalize().applyQuaternion(q),o1=R(),o2=R(),S=9,top=[c.clone().addScaledVector(n,t*.7),n,o1,o2,k*.86];
   for(let i=0;i<S;i++){const a=a0+i/S*2*PI,b2=a0+(i+1)/S*2*PI,e=(aa,rr,h,m,kk)=>[P(aa,rr,h),N(aa,m),o1+cos(aa)*rr/2,o2+sin(aa)*rr/2,kk];const A=e(a,r*.86,t,.15,k*1.1),C=e(b2,r*.86,t,.15,k*1.1),D2=e(a,r,t*.5,2.4,k),E=e(b2,r,t*.5,2.4,k);b.tri(top,C,A);b.tri(A,C,E);b.tri(A,E,D2)}};
  for(let i=0;i<1080;i++){const a=R()*2*PI,r=sqrt(R())*(i%9==0?3.7:3.05),x=cos(a)*r*1.05,z=sin(a)*r*.92,h=max(0,H(x,z)),e=.05,n=V(-(H(x+e,z)-H(x-e,z))/(2*e)*(h>0?1:0)+(R()-.5)*.7,1.1,-(H(x,z+e)-H(x,z-e))/(2*e)*(h>0?1:0)+(R()-.5)*.7).normalize();coin(gold[i%2],x,h+.015+R()*.05,z,n,.085+R()*.05,.72+R()*.45)}
  ch.scan('chest',3.1,{m:mat(1.35,.32,-.55,.5,.12,-.16)});cups.scan('goblet',2.6,{m:mat(-1.25,1.0,-.9,.3,.3,.9)}).scan('goblet',2.5,{m:mat(.2,1.86,-.5,1,-.2,.24)}).scan('goblet',2.4,{m:mat(-2.35,.05,.6,1,1.4,.4)}).scan('candlestick',3.2,{m:mat(-.9,1.45,.35,0,.5,-.45)});
  mk('room_hoard',2.6,[['heap',heap,{mat:'Metal'}],['coins_a',gold[0],{mat:'Metal',color:'#ffe9bd',shadow:false}],['coins_b',gold[1],{mat:'Metal',color:'#e6c08a',shadow:false}],['cups',cups,{mat:'Metal'}],['chest',ch,{mat:'Wood'}]])}
 // ── the fitting room's curtain: heavy velvet on a brass rail, three quarters of a ring (open to +Z), 4 by 3.8, rail at y 6.9. Folds deepen as they fall, the hem drags
 { const c=B('room_velvet'),br=B('room_brass'),A0=-PI/6,A1=PI*7/6,at=(u,v)=>{const a=lerp(A0,A1,v),y=lerp(6.72,.04,u),f=sin(a*31+1.2*sin(a*4))*.8+.35*sin(a*17+2),d=lerp(.07,.21,ss(0,.35,u))*f+.05*sin(a*6+u*3)*u,q=1+(ss(.9,1,u)*.03);return[cos(a)*(4+d)*q,y+.03*sin(a*31)*(u<.02),-sin(a)*(3.8+d)*q]};
  const L=(A1-A0)*3.9;for(const s of[0,1])c.grid((u,v)=>{const p=at(u,v),a=lerp(A0,A1,v);return s?[p[0]-cos(a)*.03,p[1],p[2]+sin(a)*.03]:p},14,300,{flip:!!s,uv:(u,v)=>[v*L*1.35/3,u*2.25],c:(u,v)=>{const a=lerp(A0,A1,v),f=sin(a*31+1.2*sin(a*4))*.8+.35*sin(a*17+2);return lerp(.42,1.08,ss(-1,.9,s?-f:f))*lerp(1,.72,ss(.85,1,u))}});
  br.grid((u,v)=>{const a=lerp(A0-.05,A1+.05,u),b=v*2*PI;return[cos(a)*(4+.06*cos(b)),6.9+.06*sin(b),-sin(a)*(3.8+.06*cos(b))]},60,8,{uv:(u,v)=>[v*.2,u*7]});
  for(let i=0;i<34;i++){const a=lerp(A0+.03,A1-.03,i/33);br.grid((u,v)=>{const b=u*2*PI,g=v*2*PI,r=.105+.016*cos(g);return[cos(a)*(4+r*cos(b)),6.86+r*sin(b),-sin(a)*(3.8+r*cos(b))]},9,4,{uv:(u,v)=>[u*.3,v*.1]})}
  mk('room_curtain',7,[['cloth',c,{mat:'Fabric',color:'#b0293a'}],['rail',br,{mat:'Metal'}]])}
 // ── a sign board: two planks battened together, painted over and over, chipped to the wood at the edges, nail heads bleeding rust. 3 x .78 x .09, middle at the origin; S.sign stretches it and writes on it
 { const b=B('paint'),nl=B('iron');[[-.39,.02,3],[.03,.39,7]].forEach(([y0,y1,sd])=>{const f=(x,y)=>-.045+.012*noise(x*1.3,y*3,sd)+.02*(1-ss(0,.03,min(y-y0,y1-y)))+.02*(1-ss(0,.05,1.5-abs(x))),ed=x=>.012*noise(x*4,sd,1),X=u=>(u-.5)*3+(abs(u-.5)>.49?.02*noise(sd,u*9,2):0);
   for(const s of[1,-1])b.grid((u,v)=>{const x=X(u),y=lerp(y0,y1,v)+(v<.02||v>.98?ed(x):0);return[x,y,s*f(x,y)]},34,8,{flip:s>0,uv:(u,v)=>[v*.12+sd*.31,u*.62+sd*.17],c:(u,v,p)=>.86+.16*noise(p.x*3,p.y*6,sd)-.2*(1-ss(0,.05,min(v,1-v)))*(sd==3&&v>.5||sd==7&&v<.5?1:.3)});
   for(const v0 of[0,1])b.grid((u,v)=>[X(u),(v0?y1:y0)+ed(X(u)),lerp(-.028,.028,v)],34,1,{flip:!!v0,uv:(u,v)=>[v*.02+.3,u*.62],c:.62});for(const u0 of[0,1])b.grid((u,v)=>[X(u0),lerp(y0,y1,u),lerp(-.028,.028,v)],2,1,{flip:!u0,uv:(u,v)=>[u*.1,v*.02],c:.7});
   for(const x of[-1.32,1.3])nl.grid((u,v)=>{const a=v*2*PI,r=.026*sin(u*PI/2);return[x+cos(a)*r+.01*sd*.1,(y0+y1)/2+sin(a)*r,-.045-.014*cos(u*PI/2)]},3,8,{flip:true,uv:(u,v)=>[u*.1,v*.1]})});
  mk('room_sign',.78,[['board',b,{shadow:false}],['nails',nl,{mat:'CorrodedMetal',shadow:false}]])}
 // ── a rack of bottles, 2.7 wide, 2.4 high, .8 deep, front to -Z: blown one at a time, so no two of a shape or a height; most half empty, one lying down, corks, blank labels gone brown, dust on every shoulder
 { let sd=29;const R=(a=0,b=1)=>{sd=(sd*16807)%2147483647;return a+(b-a)*sd/2147483647},w=[],bw=B('room_oak'),gl=[0,1,2].map(()=>B(null)),lq=[0,1,2].map(()=>B(null)),ck=B('beam'),lb=B('room_paper'),box=(sx,sy,sz,x,y,z,rz=0,g='x')=>{const q=photo(new T.BoxGeometry(sx,sy,sz,2,2,2).applyMatrix4(mat(x,y,z,0,0,rz)),'room_oak',3,{grain:g,shift:R()});for(let i=0;i<q.attributes.position.count;i+=3)bw.tri(...[0,1,2].map(j=>[new T.Vector3().fromBufferAttribute(q.attributes.position,i+j),new T.Vector3().fromBufferAttribute(q.attributes.normal,i+j),q.attributes.uv.getX(i+j),q.attributes.uv.getY(i+j),1]))};
  for(const x of[-1.3,1.3])box(.09,2.3,.72,x,1.15,0,R(-.006,.006),'y');for(const y of[.06,.82,1.56])box(2.56,.07,.7,0,y,0,R(-.005,.005));box(2.8,.08,.82,0,2.32,0);box(2.56,2.24,.03,0,1.15,.35);for(const y of[.3,1.06,1.8])box(2.56,.045,.03,0,y,-.34,R(-.006,.006));
  const SH=[t=>t<.62?.5*sin(PI*min(1,t/.62)**.75*.93+.12):.13,t=>t<.68?.4*(t<.05?.8+4*t:1)*(1-.12*t):t<.8?lerp(.36,.12,ss(.68,.8,t)):.12,t=>t<.5?lerp(.5,.42,t*2):t<.74?lerp(.42,.11,ss(.5,.74,t)):.11,t=>t<.75?.3:t<.86?lerp(.3,.13,ss(.75,.86,t)):.13,t=>t<.55?.46*sqrt(max(.05,1-((t-.27)/.3)**2)):.1]; // round flask, squat jar, cone, phial, ball with a long neck
  for(const[r,y0]of[[0,.1],[1,.86],[2,1.6]]){let x=-1.12;while(x<1.0){if(R()<.1){x+=R(.15,.3);continue}const h=R(.4,.6),k=floor(R(0,4.99)),s=SH[k],wd=h*R(.7,.95),rad=t=>s(t)*wd*(1+.02*sin(t*40)),c=floor(R(0,2.99)),lie=r==1&&x>.6,cx=x+wd*.5,cz=R(-.12,.08),tilt=R(-.03,.03),m=lie?mat(cx+.1,y0+wd*.42,-.02,.5,0,PI/2+.05):mat(cx,y0,cz,R(0,6),R(-.02,.02),tilt),P=(q)=>{const v=V(...q).applyMatrix4(m);return[v.x,v.y,v.z]};
   const lip=t=>t>.93?1.35:1;gl[c].grid((u,v)=>{const t=u,a=v*2*PI,q=(t<.01?0:rad(t)*lip(t));return P([cos(a)*q,t*h,sin(a)*q])},22,16,{c:.95});
   if(!lie){const f=R(.18,.55);lq[c].grid((u,v)=>{const a=v*2*PI,t=min(f,u*f*1.18),q=u<.01||u>.99?0:rad(max(.03,t))*.88*(u>.85?1-(u-.85)/.14*.98:1);return P([cos(a)*max(0,q),.02+t*h,sin(a)*max(0,q)])},14,12)}
   const cr=rad(.97)*1.02;ck.grid((u,v)=>{const a=v*2*PI,p=[[0,-.08],[.8,-.08],[1,.05],[1.08,.075],[.9,.09],[0,.09]],i=min(4,floor(u*5)),g=u*5-i,q=lerp(p[i][0],p[i+1][0],g)*cr;return P([cos(a)*q,h+lerp(p[i][1],p[i+1][1],g),sin(a)*q])},10,10,{uv:(u,v)=>[v*.12+k*.2,u*.1],c:(u,v)=>1.1+.2*noise(v*12,u*6,k)});
   if(R()<.8){const t0=.14,t1=.36,a0=-PI/2+R(-.5,.5),e=floor(R(0,3.99));lb.grid((u,v)=>{const a=a0+(v-.5)*1.25,t=lerp(t0,t1,u),q=rad(t)+.006;return[P([cos(a)*q,t*h,sin(a)*q])].flat()},4,8,{uv:(u,v)=>[(170*2+58+v*54)/1024+0,(104*0+36+(1-u)*30)/1024],c:.8+.2*(e/4)})}
   x+=wd+R(.03,.09)}}
  const G=[['#5c6a4c','#3c4a2a'],['#7a5240','#4d1f16'],['#55656a','#1f2e3a']],o={mat:'Glass',shadow:false,ao:false};
  mk('room_potions',2.4,[['rack',bw,{color:'#d4bca6'}],...gl.map((g,i)=>['glass_'+'abc'[i],g,{...o,color:G[i][0],trans:.55,refl:.08}]),...lq.map((g,i)=>['fill_'+'abc'[i],g,{...o,color:G[i][1],trans:.12}]),['corks',ck,{color:'#f2d3a8',shadow:false}],['labels',lb,{mat:'Fabric',color:'#e6d6b4',shadow:false}]])}
 // ── an iron sconce: a dish on a curled bracket. Back on z = 0, the dish's top at the origin, front to -Z
 { const i=B('iron'),bar=(pts,r)=>{const cv=new T.CatmullRomCurve3(pts.map(p=>V(...p))),n=24,fr=cv.computeFrenetFrames(n,false),L=cv.getLength();i.grid((u,v)=>{const q=min(n,Math.round(u*n)),p=cv.getPoint(q/n),a=v*2*PI,R=r*(1+.1*noise(q*.7,a,r*50));p.addScaledVector(fr.normals[q],cos(a)*R).addScaledVector(fr.binormals[q],sin(a)*R*.7);return[p.x,p.y,p.z]},n,7,{uv:(u,v)=>[v*.2,u*L/2],c:.95})};
  bar([[0,-.06,-.75],[0,-.12,-.4],[0,-.35,-.12],[0,-.75,-.05],[0,-1.05,-.12],[0,-1.12,-.3],[0,-.98,-.38],[0,-.9,-.28]],.045);bar([[0,-.1,-.05],[0,-.05,-.4],[0,-.05,-.75]],.045);
  i.grid((u,v)=>{const a=v*2*PI,p=[[.0,-.05],[.62,-.05],[.72,.03],[.7,.045],[.6,-.02],[0,-.02]],k=min(4,floor(u*5)),f=u*5-k,r=lerp(p[k][0],p[k+1][0],f)*(1+.02*sin(a*3));return[cos(a)*r,lerp(p[k][1],p[k+1][1],f),-.75+sin(a)*r]},15,22,{uv:(u,v,p)=>[p.x/2+.5,p.z/2+.5]});
  const g=photo(new T.BoxGeometry(.3,1.35,.06,2,6,1).translate(0,-.5,-.03),'iron',2.4);for(let q=0;q<g.attributes.position.count;q+=3)for(const o of[0])i.tri(...[0,1,2].map(j=>[new T.Vector3().fromBufferAttribute(g.attributes.position,q+j),new T.Vector3().fromBufferAttribute(g.attributes.normal,q+j),g.attributes.uv.getX(q+j),g.attributes.uv.getY(q+j),.9]));
  mk('room_sconce',1.2,[['iron',i,{mat:'CorrodedMetal'}]])}
 // ── plain shapes made true: the map's own bars, posts, drums and discs are given these (S.finish in world/lib/shop_lib), stretched to size, and the sheet that suits them. All lie along X, 1 long, 1 across
 { const turn=(nm,prof,nu,nv,uv,o={})=>{const b=B(o.skin||'room_oak'),sd=nm.length*1.7;b.grid((u,v)=>{const q=u*(prof.length-1),i=min(prof.length-2,floor(q)),f=q-i,x=lerp(prof[i][0],prof[i+1][0],f),r=lerp(prof[i][1],prof[i+1][1],f),a=v*2*PI,w=1+(o.w??.03)*noise(cos(a)*1.4+sd,x*(o.k||3),sin(a)*1.4);return[x-.5,cos(a)*r*w,sin(a)*r*w]},nu,nv,{uv,c:(u,v,p,n)=>o.c?o.c(u,v,p,n):(.9+.1*noise(p.x*7,p.y*4,p.z*4+sd))*lerp(.86,1,ss(-1,0,n.y))});mk('room_'+nm,1,[['body',b,{mat:'Wood'}]])};
  const cyl=[[0,0],[0,.44],[.004,.47],[.012,.495],[.3,.5],[.7,.5],[.988,.495],[.996,.47],[1,.44],[1,0]];
  turn('bar',cyl,27,8,(u,v,p)=>[v*.35,(p.x+.5)*1.6],{w:.08,k:14,skin:'iron'});
  turn('post',cyl,45,16,(u,v,p)=>[v*.75,(p.x+.5)*4],{w:.04,k:8});
  const end=(s,t)=>(u,v,p)=>abs(p.x)>.485?[.5+p.y*s,.5+p.z*s]:[v*s*2.6,(p.x+.5)*t];
  turn('drum',[[0,0],[0,.4],[.004,.465],[.015,.49],[.04,.5],[.5,.503],[.96,.5],[.985,.49],[.996,.465],[1,.4],[1,0]],40,28,end(.5,.75),{w:.035,k:3});
  turn('disc',[[0,0],[0,.45],[.1,.488],[.3,.498],[.7,.498],[.9,.488],[1,.45],[1,.25],[1,0]],24,40,(u,v,p)=>[p.y*.8+.5,p.z*.8+.5+p.x*.1],{w:.01,k:1});}
 // ── flags of the workshop floor, 4.83 x 5.4 a tile (middle at the origin, top at y 0): no two slabs level, corners gone, black grit in the joints
 for(const[nm,cuts,sd]of[['a',[[0,0,.55,.42],[.55,0,1,.3],[.55,.3,1,.42],[0,.42,.36,1],[.36,.42,1,.74],[.36,.74,1,1]],3],['b',[[0,0,.4,.6],[.4,0,1,.34],[.4,.34,.72,.6],[.72,.34,1,.6],[0,.6,.62,1],[.62,.6,1,1]],8],['c',[[0,0,.62,.36],[.62,0,1,.52],[0,.36,.3,1],[.3,.36,.62,.7],[.62,.52,1,1],[.3,.7,.62,1]],14]]){
  const W=4.83,L=5.4,f=B('flagstone'),g=B('mud');cuts.forEach(([x0,z0,x1,z1],i)=>{const X0=(x0-.5)*W+.035,X1=(x1-.5)*W-.035,Z0=(z0-.5)*L+.035,Z1=(z1-.5)*L-.035,dy=-.012-.03*abs(sin(sd+i*2.3)),tx=.007*sin(sd*2+i*3.1),tz=.007*cos(sd+i*1.7),ro=[.31,.77,.12,.58,.9,.44][i],n=9;
   const top=(x,z)=>{const e=min(x-X0,X1-x,z-Z0,Z1-z),c=min(hypot(x-X0,z-Z0),hypot(X1-x,z-Z0),hypot(x-X0,Z1-z),hypot(X1-x,Z1-z)),ch=.05*max(0,noise(x*1.9+sd,i,z*1.9)-.35)*(1-ss(0,.3,e));return dy+tx*(x-X0)+tz*(z-Z0)+.012*noise(x*1.1,sd+i,z*1.1)-.05*(1-ss(0,.055,e))-.06*(1-ss(.03,.2,c))*abs(sin(sd+i*5))-ch};
   const nx=max(5,Math.ceil((X1-X0)*5)),nz=max(5,Math.ceil((Z1-Z0)*5)),sp=(t)=>{const q=t*2-1;return .5+.5*Math.sign(q)*abs(q)**.72};
   f.grid((u,v)=>{const wob=.018,x=lerp(X0,X1,sp(v)),z=lerp(Z0,Z1,sp(u));return[x+wob*noise(z*2,i,sd)*(abs(v-.5)>.45),top(x,z),z+wob*noise(x*2,i+5,sd)*(abs(u-.5)>.45)]},nz,nx,{flip:false,uv:(u,v,p)=>i%2?[p.x/5+ro,p.z/5+ro*2]:[p.z/5+ro,-p.x/5+ro*3],c:(u,v,p,nn)=>{const e=min(p.x-X0,X1-p.x,p.z-Z0,Z1-p.z);return lerp(.5,1,ss(-.01,.16,e))*(.86+.16*sin(sd*3+i*2.2))*(.92+.12*noise(p.x*.8,sd,p.z*.8))}})});
  g.grid((u,v)=>[(v-.5)*W,-.075,(u-.5)*L],2,2,{uv:(u,v)=>[u*.6+.1*sd,v*.6],c:.42});mk('room_flags_'+nm,.1,[['flags',f,{mat:'Slate',color:'#b9b0a4',shadow:false}],['grit',g,{mat:'Ground',color:'#6b6058',shadow:false}]])}
 // ── the compass let into the hall floor: 14.4 across, brass strips worn level with the boards. Top at y .05
 { const br=B('room_brass'),R0=6.75;
  br.grid((u,v)=>{const a=v*2*PI,r=lerp(R0+.41,R0+.51,u);return[cos(a)*r,.05,sin(a)*r]},1,72,{uv:(u,v)=>[u*.05+.2,v*14],c:.95});
  for(let i=0;i<8;i++){const a=i*PI/4,l=i%2?3.9:6.5,h=i%2?.2:.3,p=(x,z,y=.052)=>V(cos(a)*x-sin(a)*z,y,sin(a)*x+cos(a)*z),n=V(0,1,0),k=i%2?1.02:1.2,tr=(a1,b1,c1,s)=>{const q=[a1,b1,c1].map(([x,z])=>[p(x,z),V(-sin(a)*s*.12,1,cos(a)*s*.12).normalize(),z/2.4+.3,x/2.4,x<.2?.8:1]);const fn=q[1][0].clone().sub(q[0][0]).cross(q[2][0].clone().sub(q[0][0]));fn.y<0?br.tri(q[0],q[2],q[1]):br.tri(...q)};
   tr([0,0],[k,h],[l,0],1);tr([0,0],[k,-h],[l,0],-1)}
  mk('room_compass',.1,[['brass',br,{mat:'Metal',shadow:false}]])}
 return out};
