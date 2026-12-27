// Bakes every surface on the graphics card at start-up: colour + height, and slope + roughness + shade (or metal).
import * as THREE from 'three';
import { TILE, QUAD_VS } from './glsl.js';
import { SURFACES } from './surfaces.js';

const tri = new THREE.BufferGeometry().setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
export function createPass(renderer) {
  const scene = new THREE.Scene(), cam = new THREE.Camera(), mesh = new THREE.Mesh(tri); mesh.frustumCulled = false; scene.add(mesh);
  const make = (frag, uniforms = {}, extra = {}) => new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, vertexShader: QUAD_VS, fragmentShader: frag, uniforms, depthTest: false, depthWrite: false, fog: false, ...extra });
  // Draws one full-screen triangle into target (null is the screen) without disturbing the renderer's state.
  const run = (mat, target) => { const old = renderer.getRenderTarget(), sh = renderer.shadowMap.autoUpdate, ac = renderer.autoClear; renderer.shadowMap.autoUpdate = false; renderer.autoClear = false; mesh.material = mat; renderer.setRenderTarget(target); renderer.render(scene, cam); renderer.setRenderTarget(old); renderer.shadowMap.autoUpdate = sh; renderer.autoClear = ac; };
  return { make, run };
}
export function createTextures(renderer, pass, size = 1024) {
  const cache = new Map(), aniso = Math.min(8, renderer.capabilities.getMaxAnisotropy()), rep = { wrapS: THREE.RepeatWrapping, wrapT: THREE.RepeatWrapping, depthBuffer: false };
  const mip = { ...rep, generateMipmaps: true, minFilter: THREE.LinearMipmapLinearFilter, magFilter: THREE.LinearFilter };
  function get(kind) {
    if (cache.has(kind)) return cache.get(kind);
    const S = SURFACES[kind], raw = new THREE.WebGLRenderTarget(size, size, { ...mip, type: THREE.HalfFloatType, count: 2 });
    const m1 = pass.make(`precision highp float; precision highp int; in vec2 vUv; layout(location=0) out vec4 A; layout(location=1) out vec4 B; ${TILE}
      void surf(vec2 uv, out vec3 c, out float h, out float r, out float m){ ${S.glsl} }
      void main(){ vec3 c; float h, r, m; surf(vUv, c, h, r, m); A = vec4(max(c, 0.), h); B = vec4(r, m, 0., 1.); }`);
    pass.run(m1, raw); m1.dispose();
    const out = new THREE.WebGLRenderTarget(size, size, { ...mip, anisotropy: aniso, count: 2 });
    const m2 = pass.make(`precision highp float; in vec2 vUv; layout(location=0) out vec4 A; layout(location=1) out vec4 B; uniform sampler2D tA, tB; uniform vec3 k;
      float H(vec2 o){ return texture(tA, vUv + o*k.x).a; }
      void main(){ vec4 a = texture(tA, vUv); vec2 rm = texture(tB, vUv).xy; vec3 mean = textureLod(tA, vec2(.5), 12.).rgb;
        vec2 d = vec2(H(vec2(1, 0)) - H(vec2(-1, 0)), H(vec2(0, 1)) - H(vec2(0, -1)))*k.y; vec3 n = normalize(vec3(-d, 1.));
        float ao = 1.; for(int i = 2; i < 7; i++) ao -= clamp(textureLod(tA, vUv, float(i)).a - a.a, 0., .5)*.75; 
        A = vec4(sqrt(clamp(a.rgb/mean/2.5, 0., 1.)), a.a); B = vec4(n.xy*.5 + .5, rm.x, k.z > .5 ? rm.y : clamp(ao, .15, 1.)); }`,
    { tA: { value: raw.textures[0] }, tB: { value: raw.textures[1] }, k: { value: new THREE.Vector3(1 / size, S.amp * size / S.tile / 2, kind === 'brass' ? 1 : 0) } });
    pass.run(m2, out); m2.dispose(); raw.dispose();
    const t = { a: out.textures[0], b: out.textures[1], tile: S.tile }; cache.set(kind, t); return t;
  }
  // Four independent tiling noises used by clouds, mist, wind, wetness and anti-repeat lookups.
  const nt = new THREE.WebGLRenderTarget(512, 512, mip), nm = pass.make(`precision highp float; precision highp int; in vec2 vUv; out vec4 o; ${TILE} void main(){ vec2 w = vec2(fb(vUv, ivec2(3), 4, 7), fb(vUv, ivec2(3), 4, 17)) - .5; o = vec4(fb(vUv, ivec2(4), 7, 1), fb(vUv + w*.25, ivec2(5), 7, 50), 1. - wo(vUv + w*.05, ivec2(14), 90).x*.9, fb(vUv, ivec2(24), 4, 130)); }`);
  pass.run(nm, nt); nm.dispose();
  // Machine glyphs: broken concentric arcs, ticks and thin parallel seams, stored as closeness to a line.
  const gt = new THREE.WebGLRenderTarget(1024, 1024, mip), gm = pass.make(`precision highp float; precision highp int; in vec2 vUv; out vec4 o; ${TILE}
    float ln(float d, float w){ return clamp(1. - abs(d)/w, 0., 1.); }
    void main(){ float v = 0.; const float N = 3.; vec2 p = vUv*N; ivec2 b = ivec2(floor(p)); for(int y = -1; y <= 1; y++) for(int x = -1; x <= 1; x++){ ivec2 c = b + ivec2(x, y), w = wrp(c, ivec2(3)); if(h1(w, 5) < .35) continue; vec2 q = p - vec2(c) - .5 - (h2(w, 6) - .5)*.3; float r = length(q), a = atan(q.y, q.x)/6.2831853 + .5; float R0 = .16 + .2*h1(w, 9);
      for(int i = 0; i < 5; i++){ float R = R0 + float(i)*.055 + .02*float(i/2); int seg = 3 + int(h1(w, 20 + i)*4.); float sp = h1(w, 30 + i), s = fract(a + sp)*float(seg), on = step(h1(ivec2(floor(s)), 40 + i + w.x*7 + w.y*31), .62); float e = min(fract(s), 1. - fract(s))*6.283*R/float(seg); v = max(v, ln(r - R, .011)*on*smoothstep(0., .012, e)); v = max(v, on*(1. - smoothstep(.009, .017, length(vec2(r - R, e)) ))); }
      float an = floor(h1(w, 12)*6.)/6.*6.2831853; vec2 d = vec2(cos(an), sin(an)); float t = dot(q, d), u = dot(q, vec2(-d.y, d.x)); for(int j = -1; j <= 1; j++) v = max(v, ln(u - float(j)*.034, .010)*step(R0*.2 + abs(float(j))*.05, t)*step(t, .66 - abs(float(j))*.09)); v = max(v, 1. - smoothstep(.018, .028, abs(r - .06)*1.2)); }
      o = vec4(v, v, v, 1.); }`);
  pass.run(gm, gt); gm.dispose();
  return { get, noise: nt.texture, glyphs: gt.texture, dispose() { cache.forEach((t) => { t.a.dispose(); t.b.dispose(); }); nt.dispose(); gt.dispose(); } };
}
