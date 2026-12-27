// The Drowned Hour. A thin sheet of black water creeps over the ground, mirrors whoever stands in it, and has ember light beneath.
// It is painted over the finished picture using depth and the level's ground height, so it follows any terrain, wraps feet and
// tower bases, and costs nothing when it is away. The Heart keeps a dry circle around itself. When it drains, teal follows it out.
import * as THREE from 'three';
import { PALETTE, ease } from '../core/art.js';
import { atm, ATM_GLSL } from './atmosphere.js';
import { pass } from './gpu.js';
import { MOON_SPAN } from './sky.glsl.js';
const N = 256, SPAN = 170;
const FRAG = ATM_GLSL + /* glsl */`
varying vec2 uv0; uniform sampler2D tex, depthTex, bedTex, noiseTex, moonTex; uniform vec4 proj, area, heart; uniform vec2 nf, px; uniform mat4 camMat, viewMat; uniform vec3 eye, disc, ember, silver, teal, skyCol; uniform float amount, draining, level, moonSize, air; uniform vec4 rings[28]; uniform float steps;
float vz(vec2 uv){ float d=tex0(depthTex,uv).r; return nf.x*nf.y/(nf.y-d*(nf.y-nf.x)); }
float wn(vec2 p){ return textureLod(noiseTex,(floor(p)+smoothstep(0.,1.,fract(p))+.5)/256.,0.).b; }
float ridge(vec2 p){ return 1.-abs(wn(p)*2.-1.); }
void main(){ vec4 src=tex0(tex,uv0); gl_FragColor=src; float z=vz(uv0); if(z>110.) return;
  vec3 vp=vec3(((uv0*2.-1.)+proj.zw)*proj.xy*z,-z), P=(camMat*vec4(vp,1.)).xyz; vec2 b=(P.xz-area.xy)/area.zw; if(max(abs(b.x-.5),abs(b.y-.5))>.495) return;
  float bed=tex0(bedTex,b).r, e=1.5/area.z; vec2 gr=vec2(tex0(bedTex,b+vec2(e,0.)).r-tex0(bedTex,b-vec2(e,0.)).r,tex0(bedTex,b+vec2(0.,e)).r-tex0(bedTex,b-vec2(0.,e)).r)/3.; float base=max(bed,level), over=P.y-base; if(over>.6||over<-1.2) return;
  float t=atm[0].w; float n=wn(P.xz*.16+t*.03)*.6+wn(P.xz*.47-t*.05)*.28+wn(P.xz*1.7)*.12; float steep=smoothstep(.35,.8,length(gr)); float need=n*.55+clamp((bed-level)*.035,0.,.4)+steep*.8;
  float hold=heart.w>0.?1.-smoothstep(heart.w-1.5,heart.w+1.5,distance(P.xz,heart.xz)+(n-.5)*4.):0.; float f=amount*1.75-need-hold*2.; if(f<-.10) return;
  float m=smoothstep(0.,.10,f), thick=.05+.17*smoothstep(0.,.5,f), sub=thick-over; float cover=m*smoothstep(0.,.05,sub);
  float line=smoothstep(.10,.0,abs(f-.02))*smoothstep(.10,.0,abs(over)-.10); float c=atmClear(eye,P);
  vec3 V=normalize(eye-P); float dist=length(eye-P); vec2 g=vec2(wn(P.xz*.9+t*.22)-wn(P.xz*.9+vec2(.4,0.)+t*.22),wn(P.xz*.9+t*.22)-wn(P.xz*.9+vec2(0.,.4)+t*.22))*.11; float crest=0.;
  for(int i=0;i<28;i++){ vec4 r=rings[i]; if(r.w<=0.) continue; vec2 d=P.xz-r.xy; float l=length(d), q=l-r.z*1.9; if(abs(q)>1.) continue; float a=r.w*exp(-r.z*2.4)*exp(-q*q*8.); g+=d/max(l,.05)*sin(q*16.)*a*.45; crest+=max(cos(q*16.),0.)*a; }
  vec3 Nn=normalize(vec3(-g.x,1.,-g.y)); float F=.05+.95*pow(1.-max(dot(Nn,V),0.),5.); F=min(F+.10,1.); vec3 R=reflect(-V,Nn); R.y=abs(R.y);
  vec3 sky=mix(atmHaze(R),skyCol*air,smoothstep(.05,.6,R.y)); if(moonSize>0.&&dot(R,disc)>.9){ vec3 u=normalize(cross(vec3(0,1,0),disc)), v=cross(disc,u); vec2 q=vec2(-dot(R,u),dot(R,v))/moonSize/${MOON_SPAN}; if(max(abs(q.x),abs(q.y))<1.){ vec2 mq=q*.5+.5; vec4 k=(textureLod(moonTex,mq,3.)+textureLod(moonTex,mq+vec2(0.,.035),3.5)+textureLod(moonTex,mq-vec2(0.,.035),3.5))/3.; sky=mix(sky,k.rgb*k.rgb*.85+sky*.35,k.a*.85); } }
  vec3 refl=sky; if(cover>.02&&steps>0.){ vec3 rd=mat3(viewMat)*R, q=vp+rd*.12; float s=.16; for(int i=0;i<16;i++){ if(float(i)>=steps) break; q+=rd*s; if(q.z>-.1) break; vec2 uv=((q.xy/(-q.z))/proj.xy-proj.zw)*.5+.5; if(any(greaterThan(abs(uv-.5),vec2(.5)))) break; float d=-q.z-vz(uv); if(d>0.&&d<s*2.2+.25){ vec2 ed=smoothstep(vec2(.5),vec2(.42),abs(uv-.5)); refl=mix(sky,min(tex0(tex,uv).rgb,vec3(8.)),ed.x*ed.y); break; } s*=1.32; } }
  vec2 dp=P.xz-V.xz/max(V.y,.25)*.35; float body=wn(dp*.23+vec2(t*.03,-t*.02))*.6+wn(dp*.61-t*.04)*.4, crack=smoothstep(.10,.32,abs(wn(dp*1.05+body*1.5+t*.015)*2.-1.)); float vein=smoothstep(.50,.78,body)*(.30+.70*crack); float glow=min(vein,1.1)*smoothstep(.40,.66,wn(dp*.09+t*.02))*(.5+.5*sin(t*.7+n*9.))*smoothstep(.12,.5,f)*exp(-dist*.045);
  vec3 dark=src.rgb*vec3(.10,.13,.16)*exp(-sub*3.)+vec3(.007,.012,.018); vec3 col=mix(dark,refl,F)+mix(ember,teal,draining)*max(glow,0.)*.40*(1.-F); col+=silver*(crest*.16+.10*smoothstep(.45,.8,wn(P.xz*.6+vec2(t*.4,t*.13)))*F);
  float wisp=smoothstep(.45,.85,wn(P.xz*.22+vec2(t*.32,-t*.11))*.6+wn(P.xz*.6+vec2(t*.45,t*.1))*.4)*m; col=mix(col,atmHaze(-V)*1.25,1.-c); vec3 o=mix(src.rgb,col,cover); o=mix(o,silver*.34,wisp*.13*c*smoothstep(.6,.0,over));
  o+=mix(silver*.30,teal*1.7,draining)*line*(.35+.65*wn(P.xz*4.+t*.6))*c; gl_FragColor=vec4(o,max(mix(src.a,clamp(glow*.5,0.,.35),cover),line*draining)*c); }`;
export function createTide(game, moods, noiseTex, sky, rings) {
  const data = new Uint16Array(N * N), bed = new THREE.DataTexture(data, N, N, THREE.RedFormat, THREE.HalfFloatType); bed.minFilter = bed.magFilter = THREE.LinearFilter;
  const v = (x) => ({ value: x }), S = PALETTE, silver = S.foam.clone().lerp(S.moon, 0.4), p = pass(FRAG, { atm: v(atm), tex: v(null), depthTex: v(null), bedTex: v(bed), noiseTex: v(noiseTex), moonTex: v(null), proj: v(new THREE.Vector4()), area: v(new THREE.Vector4()), heart: v(new THREE.Vector4()), nf: v(new THREE.Vector2()), px: v(new THREE.Vector2()), camMat: v(new THREE.Matrix4()), viewMat: v(new THREE.Matrix4()), eye: v(new THREE.Vector3()), disc: v(moods.disc), ember: v(S.danger.clone().multiply(new THREE.Color(1, 0.75, 0.6))), silver: v(silver), teal: v(S.safe), skyCol: v(moods.now.sky), amount: v(0), draining: v(0), level: v(0), moonSize: v(0), air: v(1), rings: v(rings), steps: v(16) });
  let row = 0, now = 0, from = 0, to = 0, k = 1, time = 1, cx = 0, cz = 0; const u = p.u;
  const fill = (rows) => { for (let n = 0; n < rows && row < N; n++, row++) { const z = cz + ((row + 0.5) / N - 0.5) * SPAN; for (let i = 0; i < N; i++) data[row * N + i] = THREE.DataUtils.toHalfFloat(game.world.heightAt(cx + ((i + 0.5) / N - 0.5) * SPAN, z)); if (row === N - 1) bed.needsUpdate = true; } };
  const api = {
    get amount() { return now; }, get active() { return now > 0.004; },
    set(amount, seconds = 8) { if (Math.abs(amount - to) < 0.001) return; from = now; to = amount; k = 0; time = Math.max(0.05, seconds); },
    reset() { row = 0; now = from = to = 0; k = 1; const L = game.world.level, s = L.shrine || L.spawns?.[0] || { x: 0, z: 0 }, e = L.exit || s; cx = L.shrine ? s.x : (s.x + e.x) / 2; cz = L.shrine ? s.z : (s.z + e.z) / 2; },
    update(dt) { fill(6); if (k < 1) { k = Math.min(1, k + dt / time); now = from + (to - from) * ease.inOut(k); } if (now > 0.004 && row < N) fill(N); },
    draw(renderer, target, src, depth, camera, quality) {
      const P = camera.projectionMatrix.elements, L = game.world.level, h = game.base?.shrine; u.tex.value = src; u.depthTex.value = depth; u.moonTex.value = sky.uniforms.moonWhole.value; u.proj.value.set(1 / P[0], 1 / P[5], P[8], P[9]); u.nf.value.set(camera.near, camera.far); u.camMat.value.copy(camera.matrixWorld); u.viewMat.value.copy(camera.matrixWorldInverse); u.eye.value.setFromMatrixPosition(camera.matrixWorld);
      u.area.value.set(cx - SPAN / 2, cz - SPAN / 2, SPAN, SPAN); u.amount.value = now; u.draining.value = to < from ? 1 : 0; u.level.value = atm[17] > 0 ? atm[16] : -999; u.moonSize.value = moods.now.moon; u.air.value = moods.now.air; u.steps.value = quality.ao ? 16 : quality.shafts ? 10 : 0; if (h) u.heart.value.set(h.pos.x, 0, h.pos.z, 7.5); else u.heart.value.set(0, 0, 0, L.shrine ? 7.5 : 0);
      p.draw(renderer, target);
    },
  };
  return api;
}
