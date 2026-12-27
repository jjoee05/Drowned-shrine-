// Everything after the scene is drawn, once per player and only inside that player's own buffers, so nothing can bleed across the join:
// contact shade, light shafts, bloom, tone mapping, colour grade, sharpening and edge smoothing.
import * as THREE from 'three';
import { PALETTE } from '../core/art.js';
import { atm, ATM_GLSL } from './atmosphere.js';
import { pass, target } from './gpu.js';
import { createTaa } from './taa.js';

const DEPTH = /* glsl */`varying vec2 uv0; uniform sampler2D depthTex; uniform vec4 proj; uniform vec2 nf; // proj: 1/P00, 1/P11, P20, P21
float viewZ(vec2 uv){ float d=tex0(depthTex,uv).r; return nf.x*nf.y/(nf.y-d*(nf.y-nf.x)); }
vec3 viewPos(vec2 uv,float z){ return vec3(((uv*2.-1.)+proj.zw)*proj.xy*z,-z); }
float ign(vec2 p){ return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715)))); }
`;
const AO = DEPTH + /* glsl */`uniform vec2 px; uniform float radius;
vec2 snap(vec2 p){ return (floor(p/px+.25)+.5)*px; } // half size puts samples on the border between two pixels, where rounding drew faint lines
void main(){ vec2 at=snap(uv0); float z=viewZ(at); if(z>90.){ gl_FragColor=vec4(1.,z,0.,1.); return; } vec3 p=viewPos(at,z); vec2 ex=vec2(px.x,0.), ey=vec2(0.,px.y);
  vec3 a=viewPos(at+ex,viewZ(at+ex))-p,b=p-viewPos(at-ex,viewZ(at-ex)),c=viewPos(at+ey,viewZ(at+ey))-p,d=p-viewPos(at-ey,viewZ(at-ey)); vec3 n=normalize(cross(abs(a.z)<abs(b.z)?a:b,abs(c.z)<abs(d.z)?c:d));
  float o=0., an=ign(gl_FragCoord.xy)*6.283; vec2 rs=radius/(z*proj.xy)*.5; rs=min(rs,vec2(.16)); for(int i=0;i<10;i++){ float t=(float(i)+.5)/10., r=sqrt(t); float q=an+float(i)*2.4; vec2 u=at+vec2(cos(q),sin(q))*r*rs; u=snap(u); if(u.x<.002||u.x>.998||u.y<.002||u.y>.998) continue; vec3 v=viewPos(u,viewZ(u))-p; float l=dot(v,v); o+=max(0.,dot(v,n)-.02-.004*z)/(l+.02)*max(0.,1.-l/(radius*radius*1.6))*sqrt(l+.0001); }
  gl_FragColor=vec4(mix(clamp(1.-o*.21,0.,1.),1.,smoothstep(45.,90.,z)),z,0.,1.); }`;
const BLUR = /* glsl */`varying vec2 uv0; uniform sampler2D tex; uniform vec2 px; uniform float mode;
void main(){ vec4 c=tex0(tex,uv0); float zc=mode<.5?c.g:c.a; vec4 s=c; float w=1.; for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ if(x==0&&y==0) continue; vec4 t=tex0(tex,uv0+vec2(x,y)*px*1.5); float z=mode<.5?t.g:t.a; float k=exp(-abs(z-zc)/(.06*zc+.05)); s+=t*k; w+=k; } s/=w; if(mode<.5) s.g=zc; else s.a=zc; gl_FragColor=s; }`;
// Marches from the eye through the shadow map, so shafts appear wherever light passes between things, from any angle.
const SHAFTS = DEPTH + ATM_GLSL + /* glsl */`
#include <packing>
uniform sampler2D shadowTex; uniform mat4 shadowMat, camMat; uniform vec3 eye; uniform float mist, frame;
void main(){ float z=viewZ(uv0); vec3 w=(camMat*vec4(viewPos(uv0,z),1.)).xyz, r=w-eye; float L=length(r); r/=L; float len=min(L,48.); float j=ign(gl_FragCoord.xy+frame*5.588); float s=0.; const int S=16; float mu=max(dot(r,atm[0].xyz),0.);
  for(int i=0;i<S;i++){ float t=(float(i)+j)/float(S); vec3 p=eye+r*len*t; vec4 c=shadowMat*vec4(p,1.); float v=1.+min(atm[6].w,0.); if(all(lessThan(abs(c.xyz-.5),vec3(.495)))) v=step(c.z-.001,unpackRGBAToDepth(textureLod(shadowTex,c.xy,0.)));
    float h=exp(-max(p.y-atm[3].y,0.)*.17); float n=.45+1.1*atmNoise(p.xz*.16+vec2(atm[0].w*.12,p.y*.35)); s+=v*atmCloudShadow(p)*h*n*exp(-t*len*.018); }
  s*=len/float(S); float ph=.10+.55*pow(mu,3.)+1.5*pow(mu,16.); gl_FragColor=vec4(atm[9].rgb*atm[7].w*s*ph*mist*.0075,z); }`;
const PRE = /* glsl */`varying vec2 uv0; uniform sampler2D tex; uniform vec2 px;
vec3 g(vec2 o){ vec4 c=tex0(tex,uv0+o*px); c.rgb=min(max(c.rgb,0.),vec3(40.)); float l=max(max(c.r,c.g),c.b); float glow=clamp(c.a,0.,1.)*smoothstep(.75,1.35,l); float hot=smoothstep(5.,11.,l)*.35; vec3 k=c.rgb*max(glow,hot); return k/(1.+max(max(k.r,k.g),k.b)*.16); }
void main(){ gl_FragColor=vec4((g(vec2(-1,-1))+g(vec2(1,-1))+g(vec2(-1,1))+g(vec2(1,1)))*.25,1.); }`;
const DOWN = /* glsl */`varying vec2 uv0; uniform sampler2D tex; uniform vec2 px; vec3 g(float x,float y){ return tex0(tex,uv0+vec2(x,y)*px).rgb; }
void main(){ vec3 c=g(0.,0.)*.25+(g(-1.,-1.)+g(1.,-1.)+g(-1.,1.)+g(1.,1.))*.125+(g(-2.,0.)+g(2.,0.)+g(0.,-2.)+g(0.,2.))*.0625; gl_FragColor=vec4(c,1.); }`;
const UP = /* glsl */`varying vec2 uv0; uniform sampler2D tex, big; uniform vec2 px; uniform float mixUp; vec3 g(float x,float y){ return tex0(tex,uv0+vec2(x,y)*px).rgb; }
void main(){ vec3 c=(g(-1.,-1.)+g(1.,-1.)+g(-1.,1.)+g(1.,1.)+(g(0.,-1.)+g(0.,1.)+g(-1.,0.)+g(1.,0.))*2.+g(0.,0.)*4.)/16.; gl_FragColor=vec4(tex0(big,uv0).rgb*(1.-mixUp)+c*mixUp,1.); }`;
const FINAL = DEPTH + /* glsl */`
uniform sampler2D tex, aoTex, shaftTex, bloomTex; uniform vec2 px, aoPx, shPx; uniform float exposure, bloom, vignette, sat, contrast, aoOn, shOn, time, sharp; uniform vec3 shadowTint, highTint;
vec3 aces(vec3 v){ v=mat3(.59719,.076,.0284,.35458,.90834,.13383,.04823,.01566,.83777)*v; vec3 a=v*(v+.0245786)-.000090537, b=v*(.983729*v+.432951)+.238081; return clamp(mat3(1.60475,-.10208,-.00327,-.53108,1.10813,-.07276,-.07367,-.00605,1.07602)*(a/b),0.,1.); }
vec4 lowRes(sampler2D t,vec2 p,float z,float ch){ vec2 g=uv0/p-.5, b=(floor(g)+.5)*p; vec4 s=vec4(0.); float w=0.; vec2 f=fract(g); for(int i=0;i<4;i++){ vec2 o=vec2(i&1,i>>1); vec4 c=tex0(t,b+o*p); float zz=ch<.5?c.g:c.a; float k=(mix(1.-f.x,f.x,o.x)*mix(1.-f.y,f.y,o.y)+.001)*exp(-abs(zz-z)/(.05*z+.05))+1e-5; s+=c*k; w+=k; } return s/w; }
void main(){ float z=viewZ(uv0); vec4 s=tex0(tex,uv0); vec3 c=max(s.rgb,0.);
  if(sharp>0.){ vec3 a=tex0(tex,uv0+vec2(px.x,0.)).rgb,b=tex0(tex,uv0-vec2(px.x,0.)).rgb,d=tex0(tex,uv0+vec2(0.,px.y)).rgb,e=tex0(tex,uv0-vec2(0.,px.y)).rgb; vec3 lo=min(c,min(min(a,b),min(d,e))),hi=max(c,max(max(a,b),max(d,e))); vec3 av=(a+b+d+e)*.25; vec3 nl=min(min(a,b),min(d,e)), nh=max(max(a,b),max(d,e)); float lone=clamp(length(max(c-nh,0.)+max(nl-c,0.))/(length(nh-nl)+.02),0.,1.); c=clamp(c+(c-av)*sharp*.7*(1.-lone),min(nl,c),max(nh,c)); }
  if(aoOn>.5){ float o=lowRes(aoTex,aoPx,z,0.).r; float l=dot(c,vec3(.3,.6,.1)); o=mix(o,1.,clamp(s.a,0.,1.)); o=mix(o,1.,smoothstep(.5,2.5,l)*.5); c*=mix(mix(vec3(.10,.14,.20),vec3(1.),o),vec3(o),.55); }
  if(shOn>.5) c+=lowRes(shaftTex,shPx,z,1.).rgb;
  c*=mix(1.,.42,clamp(s.a,0.,1.)); vec3 b=tex0(bloomTex,uv0).rgb; c+=b*bloom; c*=exposure;
  float l=dot(c,vec3(.2126,.7152,.0722)); c=mix(vec3(l),c,sat); vec3 st=shadowTint/dot(shadowTint,vec3(.2126,.7152,.0722)), ht=highTint/dot(highTint,vec3(.2126,.7152,.0722)); c*=mix(mix(vec3(1.),st,.48),mix(vec3(1.),ht,.35),smoothstep(.02,.65,l));
  vec2 q=uv0-.5; q.x*=.82; float vg=1.-vignette*smoothstep(.12,.52,dot(q,q)*1.35); c*=vg; c=aces(c*1.0); c=pow(c,vec3(contrast))*mix(1.,1.03,contrast-1.);
  c=mix(c*12.92,1.055*pow(max(c,1e-5),vec3(1./2.4))-.055,step(.0031308,c)); float n=ign(gl_FragCoord.xy+fract(time)*61.); c+=(n-.5)/170.; gl_FragColor=vec4(c,dot(c,vec3(.299,.587,.114))); }`;
const FXAA = /* glsl */`varying vec2 uv0; uniform sampler2D tex; uniform vec2 px;
void main(){ vec4 m=tex0(tex,uv0); float a=tex0(tex,uv0+vec2(-1,-1)*px).a,b=tex0(tex,uv0+vec2(1,-1)*px).a,c=tex0(tex,uv0+vec2(-1,1)*px).a,d=tex0(tex,uv0+vec2(1,1)*px).a; float lo=min(m.a,min(min(a,b),min(c,d))),hi=max(m.a,max(max(a,b),max(c,d))); if(hi-lo<max(.03,hi*.10)){ gl_FragColor=vec4(m.rgb,1.); return; }
  vec2 g=vec2(-((a+b)-(c+d)),(a+c)-(b+d)); float r=max((a+b+c+d)*.03125,.0078); float i=1./(min(abs(g.x),abs(g.y))+r); g=clamp(g*i,-8.,8.)*px; vec3 A=.5*(tex0(tex,uv0-g/6.).rgb+tex0(tex,uv0+g/6.).rgb); vec3 B=A*.5+.25*(tex0(tex,uv0-g*.5).rgb+tex0(tex,uv0+g*.5).rgb); float l=dot(B,vec3(.299,.587,.114)); gl_FragColor=vec4(l<lo||l>hi?A:B,1.); }`;

export function createPost(renderer, moods, soft) {
  const v = (x) => ({ value: x }), V2 = () => v(new THREE.Vector2()), blank = new THREE.Texture(), m = moods.now, L = 4;
  const depth = { depthTex: v(blank), proj: v(new THREE.Vector4()), nf: V2() };
  const ao = pass(AO, { ...depth, px: V2(), radius: v(0.95) }), blur = pass(BLUR, { tex: v(blank), px: V2(), mode: v(0) });
  const shafts = pass(SHAFTS, { ...depth, atm: v(atm), shadowTex: v(blank), shadowMat: v(new THREE.Matrix4()), camMat: v(new THREE.Matrix4()), eye: v(new THREE.Vector3()), mist: v(1), frame: v(0) });
  const pre = pass(PRE, { tex: v(blank), px: V2() }), down = pass(DOWN, { tex: v(blank), px: V2() }), up = pass(UP, { tex: v(blank), big: v(blank), px: V2(), mixUp: v(0.62) }), fxaa = pass(FXAA, { tex: v(blank), px: V2() });
  const fin = pass(FINAL, { ...depth, tex: v(blank), aoTex: v(blank), shaftTex: v(blank), bloomTex: v(blank), px: V2(), aoPx: V2(), shPx: V2(), exposure: v(1), bloom: v(0.5), vignette: v(0.2), sat: v(1), contrast: v(1), aoOn: v(1), shOn: v(1), time: v(0), sharp: v(0.35), shadowTint: v(m.shadow), highTint: v(m.high) });
  const taa = createTaa(renderer); fin.screen = fxaa.screen = true; // these also draw straight to the television
  let wet = null, main = null, aoA, aoB, shA, shB, ldr = null, bD = [], bU = [], key = '', frame = 0; const vp = new THREE.Vector4();
  function resize(w, h, samples) {
    const k = w + 'x' + h + '/' + samples; if (k === key) return; key = k; for (const t of [main, aoA, aoB, shA, shB, ldr, ...bD, ...bU]) { t?.depthTexture?.dispose(); t?.dispose(); }
    wet?.dispose(); wet = null; main = target(w, h, { depthBuffer: true, samples }); main.depthTexture = new THREE.DepthTexture(w, h, THREE.UnsignedIntType);
    const s = (d) => [Math.max(2, Math.ceil(w / d)), Math.max(2, Math.ceil(h / d))]; aoA = target(...s(2)); aoB = target(...s(2)); shA = target(...s(4)); shB = target(...s(4)); bD = []; bU = [];
    for (let i = 0; i < L; i++) { bD.push(target(...s([2, 5, 14, 40][i]))); if (i < L - 1) bU.push(target(...s([2, 5, 14][i]))); }
    ldr = target(w, h, { type: THREE.UnsignedByteType });
  }
  return {
    taa, begin(w, h, samples) { resize(w, h, samples); return main; },
    finish(camera, sun, rect, q, time, tide, view = 0, folk = null) {
      const P = camera.projectionMatrix.elements, w = main.width, h = main.height; depth.depthTex.value = main.depthTexture; depth.proj.value.set(1 / P[0], 1 / P[5], P[8], P[9]); depth.nf.value.set(camera.near, camera.far); const F = fin.u;
      let picture = main.texture; if (tide.active) { wet ||= target(w, h); tide.draw(renderer, wet, main.texture, main.depthTexture, camera, q); picture = wet.texture; }
      F.aoOn.value = q.ao ? 1 : 0; if (q.ao) { ao.u.px.value.set(1 / w, 1 / h); ao.draw(renderer, aoA); blur.u.tex.value = aoA.texture; blur.u.px.value.set(1 / aoA.width, 1 / aoA.height); blur.u.mode.value = 0; blur.draw(renderer, aoB); F.aoTex.value = aoB.texture; F.aoPx.value.set(1 / aoB.width, 1 / aoB.height); }
      const map = sun.shadow.map, sh = q.shafts && map; F.shOn.value = sh ? 1 : 0;
      if (sh) { const S = shafts.u; S.shadowTex.value = map.texture; S.shadowMat.value.copy(sun.shadow.matrix); S.camMat.value.copy(camera.matrixWorld); S.eye.value.setFromMatrixPosition(camera.matrixWorld); S.mist.value = m.mist; S.frame.value = soft ? 0 : frame++ % 8; shafts.draw(renderer, shA); blur.u.mode.value = 1; blur.u.tex.value = shA.texture; blur.u.px.value.set(1 / shA.width, 1 / shA.height); blur.draw(renderer, shB); F.shaftTex.value = shB.texture; F.shPx.value.set(1 / shA.width, 1 / shA.height); }
      pre.u.tex.value = picture; pre.u.px.value.set(1 / w, 1 / h); pre.draw(renderer, bD[0]);
      for (let i = 1; i < L; i++) { down.u.tex.value = bD[i - 1].texture; down.u.px.value.set(1 / bD[i - 1].width, 1 / bD[i - 1].height); down.draw(renderer, bD[i]); }
      for (let i = L - 2; i >= 0; i--) { const src = i === L - 2 ? bD[L - 1] : bU[i + 1]; up.u.tex.value = src.texture; up.u.big.value = bD[i].texture; up.u.px.value.set(1 / src.width, 1 / src.height); up.draw(renderer, bU[i]); }
      F.tex.value = picture; F.bloomTex.value = bU[0].texture; F.px.value.set(1 / w, 1 / h); F.exposure.value = m.exposure * 2.0; F.bloom.value = m.bloom; F.vignette.value = m.vignette; F.sat.value = m.sat; F.contrast.value = m.contrast; F.time.value = soft ? 0 : time; F.sharp.value = q.scale < 0.99 ? 0.4 : 0.22;
      renderer.getViewport(vp); let out = fin; if (q.fxaa && !taa.on) { fin.draw(renderer, ldr); out = fxaa; fxaa.u.tex.value = ldr.texture; fxaa.u.px.value.set(1 / w, 1 / h); } else if (q.fxaa) { F.sharp.value = 0; fin.draw(renderer, ldr); const r = taa.draw(view, camera, ldr.texture, depth, folk); out = r.fresh ? fxaa : taa.show; out.u.tex.value = r.texture; out.u.px.value.set(1 / w, 1 / h); taa.show.u.time.value = soft ? 0 : time; }
      renderer.setRenderTarget(null); renderer.setViewport(rect.x, rect.y, rect.w, rect.h); renderer.setScissor(rect.x, rect.y, rect.w, rect.h); renderer.setScissorTest(true); out.draw(renderer, null); renderer.setScissorTest(false);
    },
  };
}
