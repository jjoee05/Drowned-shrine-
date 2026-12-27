// Surface textures painted by the graphics card at load. Each kind makes two tiling maps:
//   A: colour (square-rooted, so darks keep their detail) + height      B: slope x, slope y, roughness, ambient occlusion
import * as THREE from 'three';
import { PALETTE } from '../core/art.js';
import { pass, target } from './gpu.js';

export const KIND_LIST = ['stone', 'moss', 'wood', 'brass', 'bark', 'cloth', 'bone', 'ground', 'glass', 'leaf', 'ceramic', 'earth'];
// metres: size of one tile. bump: strength of relief. metal: 1 for metals (patina turns it off again). axis: 1 when the grain runs up the object.
export const KIND = {
  stone: { metres: 2.4, bump: 1.15 }, moss: { metres: 1.6, bump: 1.3 }, wood: { metres: 1.6, bump: 0.8 }, brass: { metres: 1.4, bump: 0.55, metal: 1 }, bark: { metres: 1.8, bump: 1.7 }, cloth: { metres: 0.7, bump: 0.5 },
  bone: { metres: 1.2, bump: 0.5 }, ground: { metres: 3.6, bump: 1.25 }, glass: { metres: 2, bump: 0.18 }, leaf: { metres: 0.8, bump: 0.5 }, ceramic: { metres: 1.6, bump: 0.45 }, earth: { metres: 3.2, bump: 1.2 },
};
const FRAG = /* glsl */`
varying vec2 uv0; uniform int kind, stage; uniform float bump, px; uniform vec3 cStone,cStoneD,cMoss,cGrass,cGold,cLeaf,cBark,cEarth,cBrass,cCer,cBone,cCloth,cSafe,cGlass;
uint hu(uvec2 q){ q=q*uvec2(1597334677u,3812015801u); uint n=(q.x^q.y)*1597334677u; return n^(n>>15); }
float H(vec2 p,vec2 r,float s){ p=mod(p,r); return float(hu(uvec2(p+vec2(s*17.,s*31.))))*(1./4294967295.); }
vec2 H2(vec2 p,vec2 r,float s){ return vec2(H(p,r,s),H(p,r,s+41.)); }
float N(vec2 u,vec2 r,float s){ vec2 p=u*r,i=floor(p),f=fract(p); f=f*f*f*(f*(f*6.-15.)+10.); return mix(mix(H(i,r,s),H(i+vec2(1,0),r,s),f.x),mix(H(i+vec2(0,1),r,s),H(i+vec2(1,1),r,s),f.x),f.y); }
float F(vec2 u,vec2 r,float s,int o){ float a=.5,t=0.,n=0.; for(int i=0;i<8;i++){ if(i>=o) break; t+=a*N(u,r,s+float(i)*3.); n+=a; a*=.52; r*=2.; } return t/n; }
float R(vec2 u,vec2 r,float s,int o){ float a=.5,t=0.,n=0.; for(int i=0;i<8;i++){ if(i>=o) break; float v=1.-abs(N(u,r,s+float(i)*3.)*2.-1.); t+=a*v*v; n+=a; a*=.5; r*=2.; } return t/n; }
vec4 V(vec2 u,vec2 r,float s,float j){ vec2 p=u*r,i=floor(p),f=fract(p); float a=9.,b=9.; vec2 id=vec2(0.); for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 g=vec2(x,y),o=g+.5+(H2(i+g,r,s)-.5)*j-f; float d=dot(o,o); if(d<a){ b=a; a=d; id=i+g; } else if(d<b) b=d; } return vec4(sqrt(a),sqrt(b),H(id,r,s+7.),H(id,r,s+9.)); }
float S(float a,float b,float x){ return smoothstep(a,b,x); }
// Grass strokes: one curved, tapering blade per cell. x: height of the blade, y: its shade.
vec2 G(vec2 u,vec2 r,float s,float lean){ vec2 p=u*r,i=floor(p),f=fract(p); vec2 o=vec2(0.,.5); for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ vec2 g=vec2(x,y); vec2 k=i+g; float a=(H(k,r,s)-.5)*lean+H(k,r,s+3.)*.9, c=cos(a), n=sin(a); vec2 d=f-g-.5-(H2(k,r,s+5.)-.5)*.9; d=vec2(c*d.x+n*d.y,-n*d.x+c*d.y); d.x+=d.y*d.y*(H(k,r,s+9.)-.5)*1.2; float t=clamp(d.y+.5,0.,1.); float w=.115*(1.-t*.85); float v=S(w,w*.25,abs(d.x))*step(abs(d.y),.62)*(.35+.65*t)*(.55+.45*H(k,r,s+11.)); if(v>o.x) o=vec2(v,H(k,r,s+13.)); } return o; }
void surf(vec2 u,out vec3 c,out float h,out float r){
  vec2 w=vec2(F(u,vec2(4.),50.,4),F(u,vec2(4.),60.,4))-.5; h=.5; r=.8; c=vec3(.3);
  if(kind==0){ // stone: broad weathered planes, chips, hairline cracks, pits, lichen
    vec2 q=u+w*.10; float big=F(q,vec2(3.),1.,6), fine=F(u,vec2(48.),5.,4), ridge=R(q,vec2(5.),9.,5); vec4 v=V(u+w*.16,vec2(4.),12.,.95); vec4 v2=V(u+w*.06,vec2(11.),13.,1.);
    float cr=S(.05,.0,v.y-v.x)*S(.5,.62,F(u,vec2(5.),15.,3)), pit=S(.24,.05,V(u,vec2(38.),17.,1.).x)*S(.5,.66,F(u,vec2(9.),18.,3)), chip=(v2.z-.5)*S(.02,.10,v2.y-v2.x)*S(.42,.6,big);
    h=big*.5+ridge*.24+v.z*.10+chip*.10+fine*.10-cr*.30-pit*.13; c=mix(cStoneD,cStone,S(.18,.78,h+.1)); c=mix(c,cStone*vec3(1.13,1.06,.93),S(.45,.75,F(u,vec2(3.),21.,5))*.6); c=mix(c,cStone*vec3(.84,.95,1.05),S(.5,.75,F(u,vec2(4.),22.,5))*.5);
    float li=S(.60,.70,F(q,vec2(9.),25.,5)); c=mix(c,mix(vec3(.50,.52,.42),cGold*.6+.12,step(.72,N(u,vec2(6.),26.))),li*.38); h+=li*.018; c*=.74+.38*fine; c*=1.-cr*.72; c*=1.-pit*.45; r=.92-.16*S(.4,.8,big)+.05*li; }
  else if(kind==1){ // moss: soft cushions with fine fronds and a few golden tips
    vec4 a=V(u+w*.12,vec2(7.),2.,1.), b=V(u+w*.05,vec2(24.),3.,1.); float cu=sqrt(max(0.,1.-a.x*a.x*1.1)), cb=sqrt(max(0.,1.-b.x*b.x)); float f=N(u+w*.02,vec2(120.),4.)*.6+N(u,vec2(230.),5.)*.4; float bl=F(u,vec2(5.),6.,5);
    h=cu*.42+cb*.24+f*.22+bl*.12; c=mix(cMoss*.30,cMoss*.95,S(.3,.85,h)); c=mix(c,cGrass*.80,S(.55,.95,cb*.6+f*.5)*(.35+.6*bl)); c=mix(c,cGold*.85,S(.60,.72,F(u,vec2(8.),8.,4))*S(.5,.9,f)*.35); c*=.72+.5*f; c=mix(vec3(dot(c,vec3(.3,.59,.11))),c,.78); r=.95; }
  else if(kind==2){ // wood: weathered planks, grain along v, knots and splits
    float pl=u.x*4., id=floor(pl), x=fract(pl); vec2 q=vec2(u.x,u.y+H(vec2(id,1.),vec2(4.,9.),3.)); vec2 kn=vec2((id+.5+.3*(H(vec2(id,2.),vec2(4.,9.),4.)-.5))/4.,H(vec2(id,3.),vec2(4.,9.),5.)); vec2 kd=(q-kn); kd.y-=floor(kd.y+.5); float k=length(kd*vec2(1.,.55)); float bend=.02*exp(-k*k*900.)/(k+.02);
    float g=F(vec2(q.x+w.x*.012+bend,q.y),vec2(56.,3.),6.,4), g2=F(vec2(q.x+w.x*.01+bend,q.y),vec2(18.,2.),7.,4), fi=N(q,vec2(220.,8.),8.); float ring=.5+.5*sin(k*320.), kk=S(.045,.015,k); float gap=S(.035,.0,min(x,1.-x)), sp=S(.72,.8,g)*S(.5,.7,F(q,vec2(10.,3.),9.,3));
    h=.55+g*.24+g2*.14+fi*.06-gap*.6-sp*.22+(H(vec2(id,5.),vec2(4.,9.),2.)-.5)*.08; c=mix(cBark*.75,cBark*2.5+vec3(.03,.018,.0),S(.25,.75,g*.6+g2*.4)); c=mix(c,vec3(.30,.29,.26),S(.4,.75,F(q,vec2(8.,3.),10.,4))*.42); c=mix(c,cBark*(.55+.5*ring),kk*.8); c*=(1.-gap*.8)*(1.-sp*.5)*(.82+.3*fi)*(.86+.28*H(vec2(id,7.),vec2(4.,9.),2.)); r=.82-.14*g2; }
  else if(kind==3){ // brass: hand-beaten metal, polished on the high spots, green in the hollows
    vec4 v=V(u+w*.05,vec2(13.),2.,.9); float d=1.-v.x*v.x*1.2, m=F(u+w*.1,vec2(4.),3.,6), sc=S(.80,.86,N(vec2(u.x+u.y,u.y),vec2(9.,240.),5.))*S(.45,.6,F(u,vec2(5.),6.,3)); h=.35+d*.22+m*.25-sc*.05; float pat=S(.50,.66,m+(.5-d)*.16+(F(u,vec2(30.),7.,3)-.5)*.35);
    vec3 br=mix(cBrass*.82,cBrass*1.25,S(.3,.8,d))*(.85+.3*F(u,vec2(24.),8.,3)); vec3 ve=mix(vec3(.10,.22,.19),vec3(.24,.42,.36),F(u,vec2(20.),9.,4)); c=mix(br+sc*.12,ve,pat*.9); c=mix(vec3(dot(c,vec3(.3,.59,.11))),c,.80); r=mix(.34+.16*(1.-d)+.1*m,.88,pat); h+=pat*.05*F(u,vec2(60.),10.,2); }
  else if(kind==4){ // bark: deep fissures, flaking plates
    vec2 q=vec2(u.x+w.x*.20+.03*sin(u.y*12.566+w.y*9.),u.y+w.y*.12); float f1=R(q,vec2(11.,2.),2.,5), f2=F(q,vec2(34.,5.),3.,5); vec4 p=V(q+vec2(f2*.05,w.x*.25),vec2(9.,2.),4.,1.); float fi=S(.0,.30,p.y-p.x)*.55+.45*S(.75,.35,f1); h=fi*.52+(1.-f1)*.2+f2*.26; c=mix(cBark*.42,cBark*1.55,S(.2,.85,h)); c=mix(c,vec3(.20,.19,.165),S(.6,.95,h)*.5); c=mix(c,cMoss*.7,S(.56,.7,F(u,vec2(5.),6.,5))*S(.3,.6,h)*.55); c*=.75+.45*N(u,vec2(90.,20.),8.); r=.93; }
  else if(kind==5){ // cloth: heavy woven thread, worn and faded in places
    vec2 t=u*72.; float a=sin(t.x*3.14159), b=sin(t.y*3.14159), k=mod(floor(t.x)+floor(t.y),2.); float th=mix(abs(a)*(.6+.4*abs(b)),abs(b)*(.6+.4*abs(a)),k); float wr=F(u,vec2(5.),3.,5), fz=N(u,vec2(200.),4.); h=th*.34+wr*.4+fz*.1; c=cCloth*(.50+.55*th+.18*fz); c*=.84+.38*wr; c=mix(c,vec3(dot(c,vec3(.33)))*1.5+cCloth*.25,S(.55,.75,F(u,vec2(4.),6.,5))*.4); r=.93; }
  else if(kind==6){ // bone: smooth, stained in the hollows, fine cracks
    float b=F(u+w*.06,vec2(4.,3.),2.,5), l=F(vec2(u.x+w.x*.03,u.y),vec2(40.,4.),3.,4); vec4 v=V(u+w*.18,vec2(5.,3.),4.,1.); float cr=S(.022,.0,v.y-v.x)*S(.48,.6,F(u,vec2(6.),5.,3)), po=S(.2,.04,V(u,vec2(46.),6.,1.).x)*S(.55,.68,F(u,vec2(7.),7.,3)); h=.4+b*.36+l*.12-cr*.25-po*.14; c=mix(cBone*vec3(.46,.38,.27),cBone*.92,S(.28,.68,b*.75+l*.3)); c*=(1.-cr*.65)*(1.-po*.5)*(.9+.14*l); r=.62+.2*(1.-b); }
  else if(kind==7){ // ground: short turf over earth, leaf litter and half-buried pebbles
    float b=F(u+w*.08,vec2(4.),2.,6), blade=0., shade=.5; vec2 gu=u+w*.02; for(int i=0;i<5;i++){ float fi=float(i); vec2 g=G(gu+vec2(fi*.137,fi*.071),vec2(26.+fi*5.),20.+fi*7.,2.6+fi*.7); g.x*=.72+.07*fi; if(g.x>blade){ blade=g.x; shade=g.y; } }
    vec4 p=V(u,vec2(17.),6.,1.); float peb=S(.36,.16,p.x)*step(.80,p.z), cl=V(u+w*.1,vec2(9.),8.,1.).x; float turf=S(.36,.54,b+(blade-.4)*.22+.15-cl*.05); float soil=F(u,vec2(20.),9.,5);
    vec3 es=mix(cEarth*.36,cEarth*.95,soil); vec3 gr=mix(cLeaf*.30,cGrass*mix(.72,1.12,shade),S(.05,.85,blade)); gr=mix(gr,cGold*.62,S(.54,.72,F(u,vec2(6.),12.,4))*.42*S(.3,.8,blade)); gr=mix(vec3(dot(gr,vec3(.3,.59,.11))),gr,.74)*vec3(1.42,1.30,1.35); es*=1.3; c=mix(es,gr,turf); h=mix(.22+soil*.26,.36+blade*.40+(1.-cl)*.12,turf); vec3 ps=mix(cStoneD,cStone,p.w)*(.7+.5*soil); c=mix(c,ps,peb*(1.-turf*.85)); h=mix(h,.44+.25*(1.-p.x),peb*(1.-turf));
    vec4 lf=V(u+w*.03,vec2(24.),14.,1.); float lv=S(.34,.28,lf.x)*step(.86,lf.z); c=mix(c,mix(cGold*.55,cEarth*1.1,lf.w)*(.7+.4*soil),lv*.8); h+=lv*.05; r=.93-.08*peb; }
  else if(kind==8){ // glass: near flat, faint pull lines and bubbles
    float b=F(vec2(u.x+w.x*.1,u.y),vec2(3.,2.),2.,3); vec4 v=V(u,vec2(12.),3.,1.); float bu=S(.10,.05,v.x)*step(.86,v.z); h=.4+b*.4+bu*.15; c=cGlass*(.86+.2*b); r=.06+.10*S(.55,.7,F(u,vec2(8.),5.,5)); }
  else if(kind==9){ // leaf: veins and mottling
    float vein=S(.05,.0,abs(fract(u.x*6.)-.5)*.4), side=S(.10,.0,abs(fract(u.y*18.+abs(fract(u.x*6.)-.5)*3.)-.5)*.5); float m=F(u,vec2(9.),3.,5); h=.4+m*.2+vein*.2+side*.1; c=mix(cLeaf*.62,cGrass*1.0,S(.3,.72,m)); c=mix(c,cGold*.8,S(.60,.76,F(u,vec2(4.),6.,4))*.55); c*=1.+vein*.25+side*.1; r=.72; }
  else if(kind==11){ // earth: damp packed mud, footworn, with grit and pebbles
    float b=F(u+w*.1,vec2(4.),2.,7), g=F(u,vec2(40.),5.,4); vec4 p=V(u,vec2(20.),6.,1.); float peb=S(.36,.16,p.x)*step(.80,p.z); vec4 k=V(u+w*.14,vec2(7.),8.,1.); float cr=S(.05,.0,k.y-k.x)*S(.52,.66,F(u,vec2(4.),9.,4)); h=.25+b*.45+g*.18-cr*.2; c=mix(cEarth*.42,cEarth*1.25,S(.25,.75,b*.6+g*.4))*(1.-cr*.5); c=mix(c,mix(cStoneD,cStone,p.w)*(.7+.4*g),peb); h=mix(h,.5+.3*(1.-p.x),peb*.8); r=.9-.12*S(.55,.7,b); }
  else { // ceramic: dark machine shell, fine crazing, thin parallel seams, worn rim
    vec4 v=V(u+w*.05,vec2(16.),3.,1.); float cz=S(.03,.0,v.y-v.x)*S(.5,.62,F(u,vec2(5.),4.,4)), b=F(u,vec2(5.),5.,6); float se=S(.012,.004,abs(fract(u.y*2.)-.5)*.5)+S(.012,.004,abs(fract(u.y*2.+.06)-.5)*.5); h=.6+b*.12-cz*.1-se*.4; c=mix(cCer*.9,cCer*2.1,b); c=mix(c,cEarth*.5,S(.52,.72,F(u,vec2(6.),7.,6))*.5); c*=1.-se*.6; c+=cz*.02; r=.36+.36*S(.45,.7,b); }
  h=clamp(h,0.,1.); }
void main(){ vec3 c; float h,r; surf(uv0,c,h,r); if(stage==0){ gl_FragColor=vec4(sqrt(clamp(c,.012,.86)),h); return; }
  float e=1./px; vec3 t; float hx,hy,hx2,hy2,q; surf(uv0+vec2(e,0),t,hx,q); surf(uv0+vec2(0,e),t,hy,q); surf(uv0-vec2(e,0),t,hx2,q); surf(uv0-vec2(0,e),t,hy2,q);
  vec2 s=vec2(hx2-hx,hy2-hy)*bump*px*.018; s/=max(1.,length(s)/3.); vec3 n=normalize(vec3(s,1.)); float ao=0.; for(int i=0;i<6;i++){ float a=float(i)*1.047; surf(uv0+vec2(cos(a),sin(a))*.012,t,hx,q); ao+=max(0.,hx-h); }
  gl_FragColor=vec4(n.xy*.5+.5,r,clamp(1.-ao/6.*3.4*min(bump,1.3),.25,1.)); }`;

export function createTextures(renderer, soft) {
  const size = soft ? 512 : 1024, P = PALETTE, V = (c) => ({ value: c }), made = {};
  const p = pass(FRAG, { kind: { value: 0 }, stage: { value: 0 }, bump: { value: 1 }, px: { value: size }, cStone: V(P.stone), cStoneD: V(P.stoneDark), cMoss: V(P.moss), cGrass: V(P.grass), cGold: V(P.gold), cLeaf: V(P.leaf), cBark: V(P.bark), cEarth: V(P.earth), cBrass: V(P.brass), cCer: V(P.ceramic), cBone: V(P.bone), cCloth: V(P.cloth), cSafe: V(P.safe), cGlass: V(P.moon) });
  return (name) => {
    if (made[name]) return made[name];
    const prev = renderer.getRenderTarget(), o = { type: THREE.UnsignedByteType, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter, wrapS: THREE.RepeatWrapping, wrapT: THREE.RepeatWrapping, anisotropy: soft ? 2 : 8 };
    const a = target(size, size, o), b = target(size, size, o); p.u.kind.value = KIND_LIST.indexOf(name); p.u.bump.value = KIND[name].bump;
    p.u.stage.value = 0; p.draw(renderer, a); p.u.stage.value = 1; p.draw(renderer, b); renderer.setRenderTarget(prev);
    const metres = KIND[name].metres * (soft ? 0.8 : 1); return (made[name] = { a: { value: a.texture }, b: { value: b.texture }, metres });
  };
}
