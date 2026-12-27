// The one surface every creature shares: vertex colour, roughness, metal and glow, with bark-like detail, cracks, moss and mud added in the shader.
import * as THREE from 'three';
import { PALETTE, GLOW, fbm, noise } from '../../core/art.js';
let tex = null;
function detail() {
  if (tex) return tex; const n = 512, d = new Uint8Array(n * n * 4);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
    const u = x / n * 8, v = y / n * 8, w = fbm(u, v, { seed: 5, wrap: 8, octaves: 3 }) - 0.5, i = (y * n + x) * 4;
    const crack = 1 - Math.min(1, Math.abs(noise(u + w * 2.2 + 8, v + w * 2.2 + 8, 11, 8) - 0.5) * 3.4), fib = noise(x / n * 64, y / n * 16, 21, 0) * 0.5 + fbm(u * 2, v * 2, { seed: 9, wrap: 16, octaves: 3 }) * 0.5;
    d[i] = 255 * fbm(u, v, { seed: 2, wrap: 8, octaves: 6 }); d[i + 1] = 255 * crack; d[i + 2] = 255 * fib; d[i + 3] = 255;
  }
  tex = new THREE.DataTexture(d, n, n); tex.wrapS = tex.wrapT = THREE.RepeatWrapping; tex.magFilter = THREE.LinearFilter; tex.minFilter = THREE.LinearMipmapLinearFilter; tex.generateMipmaps = true; tex.anisotropy = 8; tex.needsUpdate = true; return tex;
}
// Where the players stand in their own pictures: sideways and up as a share of depth, then the depth. Anything of an enemy between the lens
// and its hero thins to a fifth, so nobody loses sight of themselves behind a shield. Zero depth turns it off, for cutscenes.
const HERO = { value: new THREE.Vector3() }, H = new THREE.Vector3();
export function hero(game) {
  let x = 0, y = 0, z = 1e9; for (let i = 0; i < 2; i++) { const r = game.cameras.rigs[i]; if (r.override) { HERO.value.z = 0; return; } H.copy(game.players[i].pos); H.y += 1.05; H.applyMatrix4(r.camera.matrixWorldInverse); const d = -H.z; if (d < 0.6 || d > 12) { HERO.value.z = 0; return; } x += H.x / d / 2; y += H.y / d / 2; z = Math.min(z, d); } HERO.value.set(x, y, z);
}
// Anything closer to a camera than `near` metres dissolves in that player's view only, so no creature can hide its target.
// o: scale (detail per metre), glow colour, moss 0..1, mud (height in metres), bump
export function skin(o = {}) {
  const m = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1, metalness: 1 });
  const u = m.userData.u = { uDetail: { value: detail() }, uScale: { value: o.scale ?? 0.9 }, uGlow: { value: (o.glow || PALETTE.danger).clone() }, uGlowCore: { value: (o.core || PALETTE.sun).clone() }, uGain: { value: o.gain ?? GLOW.seam }, uPulse: { value: 1 }, uHit: { value: 0 }, uGone: { value: 0 }, uNear: { value: o.near ?? 1.5 }, uHero: HERO, uEdge: { value: 4 }, uMoss: { value: o.moss ?? 0.5 }, uMossCol: { value: PALETTE.moss.clone() }, uMud: { value: new THREE.Vector4(PALETTE.earth.r * 0.6, PALETTE.earth.g * 0.6, PALETTE.earth.b * 0.6, o.mud ?? 0.5) }, uBump: { value: o.bump ?? 0.03 }, uRim: { value: (o.rim || PALETTE.moon).clone().multiplyScalar(o.rimGain ?? 0.1) } };
  if (o.fur) { m.defines.FUR = ''; m.side = THREE.DoubleSide; }
  m.customProgramCacheKey = () => 'drowned-creature' + (o.fur ? '-fur' : '');
  m.onBeforeCompile = (s) => {
    Object.assign(s.uniforms, u);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec3 aMat; attribute vec3 aRest; varying vec3 vMat; varying vec3 vRest; varying vec3 vRestN;\n#ifdef FUR\nattribute float aShell; varying float vShell;\n#endif').replace('#include <begin_vertex>', '#include <begin_vertex>\n#ifdef FUR\nvShell = aShell;\n#endif\nvMat = aMat; vRest = aRest; vRestN = normal;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
      varying vec3 vMat; varying vec3 vRest; varying vec3 vRestN; uniform sampler2D uDetail; uniform vec3 uHero; uniform float uNear, uEdge, uScale, uGain, uPulse, uHit, uGone, uMoss, uBump; uniform vec3 uGlow, uGlowCore, uMossCol, uRim; uniform vec4 uMud;
      #ifdef FUR
      varying float vShell;
      #endif
      vec3 cDetail(float k){ vec3 w = pow(abs(normalize(vRestN)), vec3(4.)); w /= w.x + w.y + w.z; vec3 p = vRest * k; return texture2D(uDetail, p.zy).rgb * w.x + texture2D(uDetail, p.xz).rgb * w.y + texture2D(uDetail, p.xy).rgb * w.z; }
      vec3 cNow; float cMoss;`)
      .replace('#include <color_fragment>', `#include <color_fragment>
      { float away = smoothstep(uNear * .45, uNear, length(vViewPosition)); if (uHero.z > .5 && vViewPosition.z < uHero.z - .45) away = min(away, 1. - .8 * smoothstep(uHero.z - .45, uHero.z - 1.05, vViewPosition.z) * smoothstep(2.1, 1.25, length((-vViewPosition.xy / vViewPosition.z - uHero.xy) * uHero.z))); if (away < 1. && fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(.06711056, .00583715)))) >= away) discard; }
      cNow = cDetail(uScale); vec3 cFine = cDetail(uScale * 3.7); float cH = cNow.r * .65 + cFine.b * .35;
      if (uGone > 0. && cH + cFine.r * .2 < uGone * 1.15) discard;
      #ifdef FUR
      { vec3 st = cDetail(uScale * 5.5); if (vShell > 0. && st.b * .62 + cFine.r * .38 < .34 + vShell * .3) discard; diffuseColor.rgb *= .62 + vShell * .62; }
      #endif
      diffuseColor.rgb = pow(diffuseColor.rgb, vec3(.86)) * (.62 + cH * 1.15); diffuseColor.rgb *= 1. - .45 * smoothstep(.8, 1., cNow.g) * (1. - vMat.y);
      diffuseColor.rgb = mix(diffuseColor.rgb, diffuseColor.rgb * vec3(.3, .42, .4), vMat.y * smoothstep(.72, .35, cH) * .95); // tarnish
      cMoss = uMoss * (1. - step(.95, vMat.z)) * smoothstep(.35, .8, normalize(vRestN).y + (cNow.r - .5) * 1.4); diffuseColor.rgb = mix(diffuseColor.rgb, uMossCol * (.35 + cFine.b * .9), cMoss * .85);
      float cMud = smoothstep(uMud.w, uMud.w * .25, vRest.y + (cNow.r - .5) * uMud.w); diffuseColor.rgb = mix(diffuseColor.rgb, uMud.rgb * (.5 + cFine.b), cMud * .8);`)
      .replace('#include <roughnessmap_fragment>', 'float roughnessFactor = clamp(mix(vMat.x + (cNow.b - .5) * .35, .95, cMoss) - cMud * .35, .12, 1.);')
      .replace('#include <metalnessmap_fragment>', 'float metalnessFactor = vMat.y * (1. - cMoss) * (1. - cMud * .7) * smoothstep(.25, .45, cH);')
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      { vec3 px = dFdx(-vViewPosition), py = dFdy(-vViewPosition); float h = cH * uBump * (1. - .65 * vMat.y); vec3 r1 = cross(py, normal), r2 = cross(normal, px); float det = dot(px, r1); vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2); normal = normalize(max(abs(det), 1e-9) * normal - g * (1. - smoothstep(14., 34., length(vViewPosition)))); }`)
      .replace('#include <emissivemap_fragment>', `#include <emissivemap_fragment>
      { float k = vMat.z, g = k > .95 ? 1. : k <= .01 ? 0. : smoothstep(1. - k * .8, 1.02 - k * .5, cNow.g); totalEmissiveRadiance += mix(uGlow, uGlowCore, (k > .95 ? cNow.r * .16 : g * g * .12)) * g * (k > .95 ? .34 + .5 * cNow.r : .8) * uGain * uPulse;
        float f = 1. - abs(dot(normalize(vViewPosition), normal)); totalEmissiveRadiance += uRim * f * f * f + diffuseColor.rgb * uHit;
        if (uGone > 0.) totalEmissiveRadiance += uGlow * uEdge * (1. - smoothstep(0., .05, cH + cFine.r * .2 - uGone * 1.15)); }`);
  };
  return m;
}
