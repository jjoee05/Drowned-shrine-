// Still water that mirrors the world, shows its bed through colour and caustics, and rings when anything wades through it.
// createWater({ size, level, x, z, bed }) -> mesh. size: metres, or [x, z]. bed(x, z): ground height, defaults to game.world.heightAt.
import * as THREE from 'three';
import { PALETTE } from '../core/art.js';
import { atm, ATM_GLSL } from './atmosphere.js';
import { target, TEX0 } from './gpu.js';

const RINGS = 28;
const VERT = /* glsl */`varying vec3 vW; 
#ifdef PAIR
varying vec4 vR; uniform mat4 reflMat[2];
#define REFL reflMat[VIEW_ID]
#else
varying vec4 vR; uniform mat4 reflMat;
#define REFL reflMat
#endif
void main(){ vec4 w=modelMatrix*vec4(position,1.); vW=w.xyz; vR=REFL*w; gl_Position=projectionMatrix*viewMatrix*w; }`;
const FRAG = ATM_GLSL + /* glsl */`
#include <packing>
varying vec3 vW; varying vec4 vR; 
#ifdef PAIR
uniform highp sampler2DArray reflTex;
#define mirrorAt(u, l) textureLod(reflTex, vec3(u, float(VIEW_ID)), l)
#else
uniform sampler2D reflTex;
#define mirrorAt(u, l) textureLod(reflTex, u, l)
#endif
uniform sampler2D noiseTex, bedTex, shadowTex; uniform mat4 shadowMat; uniform vec4 bedRect; uniform vec4 rings[${RINGS}]; uniform vec3 foamCol, skyCol; uniform float reflOn, ambient, calm, shadowOn;
float wn(vec2 p){ return textureLod(noiseTex,(floor(p)+smoothstep(0.,1.,fract(p))+.5)/256.,0.).b; }
vec3 waves(vec2 p,float fade){ float t=atm[0].w; vec2 w=atm[8].xy; vec2 g=vec2(0.); float a=.021*calm; vec2 q=p*.55+w*t*.10; mat2 m=mat2(.8,.6,-.6,.8);
  for(int i=0;i<4;i++){ float e=.35, c=wn(q); g+=vec2(wn(q+vec2(e,0.))-c,wn(q+vec2(0.,e))-c)/e*a*(i>1?fade:1.); q=m*q*2.13+w*t*(.16+.1*float(i))+11.; a*=.72; } return vec3(g,0.); }
void main(){
  vec3 toEye=cameraPosition-vW; float dist=length(toEye); vec3 V=toEye/dist; float gust=smoothstep(.45,.8,atmNoise(vW.xz*.05+atm[8].xy*atm[0].w*.25)); vec2 g=waves(vW.xz,exp(-dist*.05)).xy*(.45+.9*gust*(1.+atm[8].z));
  float crest=0.; for(int i=0;i<${RINGS};i++){ vec4 r=rings[i]; if(r.w<=0.) continue; vec2 d=vW.xz-r.xy; float l=length(d), R=r.z*1.9; float q=l-R; if(abs(q)>1.4) continue; float amp=r.w*exp(-r.z*1.25)*exp(-q*q*7.)/(1.+R*.35); float s=sin(q*17.); g+=d/max(l,.04)*s*amp*.55; crest+=max(cos(q*17.),0.)*amp; }
  vec3 N=normalize(vec3(-g.x,1.,-g.y)); vec2 bu=(vW.xz-bedRect.xy)/bedRect.zw; float inb=step(max(abs(bu.x-.5),abs(bu.y-.5)),.5); float bed=mix(-6.,tex0(bedTex,clamp(bu,0.,1.)).r,inb); float depth=max(vW.y-bed,0.);
  float cosv=clamp(dot(N,V),0.,1.), F=.02+.98*pow(1.-cosv,5.); F=min(F*1.12+.05,1.); vec3 R=reflect(-V,N); R.y=abs(R.y);
  vec2 uv=vR.xy/vR.w; float s=clamp(10./dist,.12,1.); uv+=N.xz*vec2(.55,1.1)*s*.42; float blur=clamp(dist*.012,0.,.9)+length(g)*4.; vec3 refl=vec3(0.);
  refl+=mirrorAt(uv,blur).rgb*.5; refl+=mirrorAt(uv+vec2(0.,.006+.02*length(g)),blur+.7).rgb*.25; refl+=mirrorAt(uv-vec2(0.,.006+.02*length(g)),blur+.7).rgb*.25;
  refl=mix(mix(atmHaze(R),skyCol,smoothstep(0.,.5,R.y)),min(refl,vec3(12.)),reflOn);
  float sh=1.; if(shadowOn>.5){ vec4 sc=shadowMat*vec4(vW+vec3(0.,.05,0.),1.); if(all(lessThan(abs(sc.xyz-.5),vec3(.49)))) { sh=0.; float an=atmHash(gl_FragCoord.xy)*6.28; for(int i=0;i<4;i++){ float a=an+float(i)*1.571; sh+=.25*step(sc.z-.002,unpackRGBAToDepth(textureLod(shadowTex,sc.xy+vec2(cos(a),sin(a))*.0011,0.))); } } } sh*=atmCloudShadow(vW);
  vec3 L=atm[0].xyz, sunC=atm[9].rgb*atm[7].w; float nl=max(L.y,0.); vec3 body=atm[7].rgb*1.; float murk=1.-exp(-depth*.62); body*=.75+.5*sh;
  float subs=pow(max(dot(-V,L),0.),3.); body+=atm[7].rgb*sunC*subs*.35*sh;
  vec3 Hh=normalize(L+V); vec2 gl=(N.xz*1.-Hh.xz); float spark=exp(-dot(gl,gl)*900.)*4.+exp(-dot(gl,gl)*90.)*.22; vec3 spec=sunC*spark*sh*F*2.4;
  float edge=smoothstep(0.,.05,depth); float n=wn(vW.xz*3.1+atm[8].xy*atm[0].w*.35)*.6+wn(vW.xz*7.3-atm[0].w*.2)*.4; float lap=.5+.5*sin(depth*34.+atm[0].w*1.1+n*4.); float foam=smoothstep(.20,.02,depth)*smoothstep(.50,.78,n+lap*.22)*.55; foam=clamp(foam+crest*1.4*smoothstep(.45,.8,n),0.,.8);
  float fa=clamp(foam*inb,0.,1.)*edge; float al=1.-(1.-F)*(1.-murk*.9); al*=edge; vec3 col=(refl*F+body*(1.-F)*murk)*edge+spec*edge; vec3 fc=foamCol*(sunC*nl*sh*.55+skyCol*ambient)*.8; col=mix(col,fc,fa*.7); al=max(al,fa*.7);
  float c=atmClear(cameraPosition,vW); col=mix(atmHaze(-V)*al,col,c); gl_FragColor=vec4(col,al);
}`;

export function createWaterSystem(game, renderer, noiseTex, sky, moods, lod, batch, pair) {
  const live = [], ringData = Array.from({ length: RINGS }, () => new THREE.Vector4(0, 0, 9, 0)); let ringAt = 0, primary = null, clock = 0;
  const views = [0, 1].map(() => ({ rt: null, mat: new THREE.Matrix4(), cam: new THREE.PerspectiveCamera(), frame: 0 }));
  let tick = 0;
  const plane = new THREE.Plane(), q = new THREE.Vector4(), cp = new THREE.Vector4(), v1 = new THREE.Vector3(), v2 = new THREE.Vector3(), v3 = new THREE.Vector3(), up = new THREE.Vector3(), walkers = new WeakMap(), blank = new THREE.Texture(), blankStack = new THREE.DataArrayTexture(new Uint8Array(8), 1, 1, 2); blankStack.needsUpdate = true; let stack = null;
  const bias = new THREE.Matrix4().set(0.5, 0, 0, 0.5, 0, 0.5, 0, 0.5, 0, 0, 0.5, 0.5, 0, 0, 0, 1);

  function createWater({ size = 200, level = 0, x = 0, z = 0, bed, bedSize, absorb = [0.72, 0.34, 0.36], calm = 1 } = {}) {
    const [sx, sz] = Array.isArray(size) ? size : [size, size], bx = Math.min(sx, bedSize || 200), bz = Math.min(sz, bedSize || 200), n = 256, d = new Uint16Array(n * n), height = bed || ((a, b) => game.world.heightAt(a, b));
    for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) d[j * n + i] = THREE.DataUtils.toHalfFloat(height(x + ((i + 0.5) / n - 0.5) * bx, z + ((j + 0.5) / n - 0.5) * bz));
    const bedTex = new THREE.DataTexture(d, n, n, THREE.RedFormat, THREE.HalfFloatType); bedTex.minFilter = bedTex.magFilter = THREE.LinearFilter; bedTex.needsUpdate = true;
    const u = { atm: { value: atm }, reflTex: { value: pair.ok ? blankStack : blank }, reflMat: { value: pair.ok ? views.map((v) => v.mat) : new THREE.Matrix4() }, noiseTex: { value: noiseTex }, bedTex: { value: bedTex }, bedRect: { value: new THREE.Vector4(x - bx / 2, z - bz / 2, bx, bz) }, rings: { value: ringData }, shadowTex: { value: blank }, shadowMat: { value: new THREE.Matrix4() }, shadowOn: { value: 0 }, foamCol: { value: PALETTE.foam }, skyCol: { value: moods.now.sky }, reflOn: { value: 0 }, ambient: { value: 1 }, calm: { value: calm } };
    const mat = new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: TEX0 + FRAG, defines: pair.ok ? { PAIR: '' } : {}, uniforms: u, forceSinglePass: true, transparent: true, depthWrite: true, side: THREE.DoubleSide, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, blendSrcAlpha: THREE.ZeroFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor });
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(sx, sz).rotateX(-Math.PI / 2), mat); mesh.position.set(x, level, z); mesh.renderOrder = -10; mesh.name = 'water';
    const W = { mesh, u, level, x, z, hx: sx / 2, hz: sz / 2, absorb }; live.push(W); mesh.userData.water = W; mesh.ripple = ripple;
    const drop = mat.dispose.bind(mat); mat.dispose = () => { const i = live.indexOf(W); if (i >= 0) live.splice(i, 1); if (primary === W) primary = null; bedTex.dispose(); drop(); };
    return mesh;
  }
  function ripple(x, z, strength = 0.5) { ringData[ringAt].set(x, z, 0, strength); ringAt = (ringAt + 1) % RINGS; }
  const inside = (W, p) => Math.abs(p.x - W.x) < W.hx && Math.abs(p.z - W.z) < W.hz;

  // The camera as seen from below the water, cut off exactly at the surface.
  function aimMirror(V, camera) {
    const L = primary.level, c = V.cam; v1.setFromMatrixPosition(camera.matrixWorld); v2.set(0, 0, -1).transformDirection(camera.matrixWorld); up.set(0, 1, 0).transformDirection(camera.matrixWorld);
    c.position.set(v1.x, 2 * L - v1.y, v1.z); v3.set(c.position.x + v2.x, c.position.y - v2.y, c.position.z + v2.z); c.up.set(up.x, -up.y, up.z); c.lookAt(v3); c.projectionMatrix.copy(camera.projectionMatrix); c.projectionMatrix.elements[8] *= -1; /* its sideways axis is reversed: matters only for off-centre lenses (films) */ c.far = camera.far; c.updateMatrixWorld(); c.matrixWorldInverse.copy(c.matrixWorld).invert();
    V.mat.multiplyMatrices(bias, c.projectionMatrix).multiply(c.matrixWorldInverse);
    plane.setFromNormalAndCoplanarPoint(v2.set(0, 1, 0), v3.set(0, L - 0.04, 0)).applyMatrix4(c.matrixWorldInverse); cp.set(plane.normal.x, plane.normal.y, plane.normal.z, plane.constant); const P = c.projectionMatrix.elements;
    q.set((Math.sign(cp.x) + P[8]) / P[0], (Math.sign(cp.y) + P[9]) / P[5], -1, (1 + P[10]) / P[14]); cp.multiplyScalar(2 / cp.dot(q)); P[2] = cp.x; P[6] = cp.y; P[10] = cp.z + 1; P[14] = cp.w; c.projectionMatrixInverse.copy(c.projectionMatrix).invert();
  }
  return {
    createWater, ripple, live, views, rings: ringData, flood: 0,
    update(dt) {
      clock += dt; for (const r of ringData) if (r.w > 0) { r.z += dt; if (r.z > 3.5) r.w = 0; }
      primary = null; let best = 1e9; for (const W of live) { if (!W.mesh.parent) continue; const e = Math.hypot(W.x - game.players[0].pos.x, W.z - game.players[0].pos.z) - W.hx; if (e < best) { best = e; primary = W; } }
      if (primary) { const m = moods.now, W = primary, k = m.ambient * 0.8 + m.sunPower * moods.dip * 0.16; W.level = W.mesh.position.y; atm[16] = W.level; atm[17] = 1; atm[18] = Math.min(1.5, m.sunPower * 0.34) * moods.dip; atm[19] = 0.32; atm[20] = W.x; atm[21] = W.z; atm[22] = W.hx; atm[23] = W.hz; atm[24] = W.absorb[0]; atm[25] = W.absorb[1]; atm[26] = W.absorb[2];
        const a = PALETTE.water, b = PALETTE.waterDeep, g = (a.r + a.g + a.b) * 0.05; atm[28] = ((a.r * 0.3 + b.r * 0.4) * 0.62 + g) * k; atm[29] = ((a.g * 0.3 + b.g * 0.4) * 0.62 + g) * k; atm[30] = ((a.b * 0.3 + b.b * 0.4) * 0.5 + g) * k; } else atm[17] = 0;
      if ((!primary && this.flood < 0.3) || dt <= 0) return;
      for (const e of game.entities.list) { // anything wading leaves rings, further apart when it moves slowly
        if (this.flood < 0.3 && (e.pos.y > primary.level - 0.03 || !inside(primary, e.pos))) continue; if (e.team === 'build') continue; let w = walkers.get(e); if (!w) walkers.set(e, (w = { x: e.pos.x, z: e.pos.z, wait: 0 }));
        const sp = Math.hypot(e.pos.x - w.x, e.pos.z - w.z) / dt; w.x = e.pos.x; w.z = e.pos.z; w.wait -= dt * (0.25 + Math.min(sp, 14)); if (w.wait <= 0 && sp < 40) { w.wait = 1.15; ripple(e.pos.x, e.pos.z, (sp > 0.4 ? 0.34 + sp * 0.05 : 0.16) * Math.min(1.6, e.radius * 2)); }
      }
    },
    // Draws the mirrored world for one view. Called on alternate frames per view; the stored matrix keeps an older image in place.
    reflect(i, camera, w, h, every) {
      const V = views[i]; if (i === 0) tick++; if (!primary) return; const turned = V.rt && (V.rt.width !== w || V.rt.height !== h); if (V.rt && !turned && (tick + (i * every >> 1)) % every !== 0) return; // each player's mirror takes its own turn
      if (camera.matrixWorld.elements[13] < primary.level) return;
      if (!V.rt) V.rt = target(w, h, { depthBuffer: true, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter }); else if (turned) V.rt.setSize(w, h);
      aimMirror(V, camera);
      const c = V.cam;
      batch.use(3, c, v1.setFromMatrixPosition(camera.matrixWorld), 1.1 / h, 2.2, 0.02, 130); lod.use(v1, 1.1 / h, 2, 0, 0.018, primary.level + 0.04); for (const W of live) W.mesh.visible = false; sky.mirror(true); atm[17] = 0;
      renderer.setRenderTarget(V.rt); renderer.clear(); renderer.render(game.scene, c);
      lod.back(); batch.back(); for (const W of live) W.mesh.visible = true; sky.mirror(false); atm[17] = 1;
    },
    reflectPair(cams, w, h, every) { // both mirrors at once
      tick++; if (!primary || (stack && stack.width === w && stack.height === h && tick % every !== 0)) return; if (Math.min(cams[0].matrixWorld.elements[13], (cams[1] || cams[0]).matrixWorld.elements[13]) < primary.level) return;
      if (!stack || stack.width !== w || stack.height !== h) { stack?.dispose(); stack = pair.stack(w, h, true); } views.forEach((V, i) => aimMirror(V, cams[i] || cams[0])); const M = [views[0].cam, views[1].cam], a = v1.setFromMatrixPosition(cams[0].matrixWorld), b = v3.setFromMatrixPosition((cams[1] || cams[0]).matrixWorld);
      pair.aim(M); batch.use(3, M[0], a, 1.1 / h, 2.2, 0.02, 130, b, pair.sees); lod.use([a, b], 1.1 / h, 2, 0, 0.018, primary.level + 0.04); for (const W of live) W.mesh.visible = false; sky.mirror(true); atm[17] = 0; pair.render(game.scene, M, stack); stack.mipmap(); lod.back(); batch.back(); for (const W of live) W.mesh.visible = true; sky.mirror(false); atm[17] = 1;
    },
    bindPair(sun) { for (const W of live) { const u = W.u, on = W === primary && stack; u.reflOn.value = on ? 1 : 0; u.reflTex.value = on ? stack.texture : blankStack; u.ambient.value = moods.now.ambient; const map = sun.shadow.map; u.shadowOn.value = map ? 1 : 0; if (map) { u.shadowTex.value = map.texture; u.shadowMat.value.copy(sun.shadow.matrix); } } },
    bind(i, sun) { for (const W of live) { const u = W.u, V = views[i], on = W === primary && V.rt; u.reflOn.value = on ? 1 : 0; if (on) { u.reflTex.value = V.rt.texture; u.reflMat.value.copy(V.mat); } u.ambient.value = moods.now.ambient; const map = sun.shadow.map; u.shadowOn.value = map ? 1 : 0; if (map) { u.shadowTex.value = map.texture; u.shadowMat.value.copy(sun.shadow.matrix); } } },
  };
}
