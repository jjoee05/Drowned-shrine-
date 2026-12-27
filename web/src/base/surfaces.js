// The surfaces this folder uses, asked from the renderer once. Glows are ours to animate; the rest are shared with the whole game.
import * as THREE from 'three';
import { PALETTE, MAGIC, GLOW } from '../core/art.js';
export const shift = (c, l = 0, s = 0, h = 0) => c.clone().offsetHSL(h, s, l);
// Spirit flesh: dark and clear in the middle, bright at the outline, with light running through it and feet that fade away.
function spiritSkin() {
  return new THREE.ShaderMaterial({ transparent: true, depthWrite: true, uniforms: { edge: { value: MAGIC.bonesinger.edge.clone().multiplyScalar(GLOW.seam) }, core: { value: MAGIC.bonesinger.dark }, hot: { value: MAGIC.bonesinger.core }, t: { value: 0 } },
    vertexShader: `varying vec3 vN, vV, vL; void main(){ mat4 m = modelMatrix;
      #ifdef USE_INSTANCING
        m = modelMatrix * instanceMatrix;
      #endif
      vec4 w = m * vec4(position, 1.); vL = vec3(position.xy, w.y - m[3].y); vL.z = position.z; vec4 v = viewMatrix * w; vV = -v.xyz; vN = mat3(viewMatrix) * mat3(m) * normal; gl_Position = projectionMatrix * v; }`,
    fragmentShader: `uniform vec3 edge, core, hot; uniform float t; varying vec3 vN, vV, vL; void main(){ float f = 1. - abs(dot(normalize(vN), normalize(vV))), rim = pow(f, 2.2), flow = pow(.5 + .5 * sin(vL.z * 9. - t * 5. + sin(vL.y * 11. + t * 2.) * 1.3), 7.);
      vec3 c = core * .55 + edge * (rim * 1.25 + flow * .3) + hot * pow(f, 7.) * 1.4; float a = clamp(.34 + rim * .75 + flow * .22, 0., .96); gl_FragColor = vec4(c, a);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
    }` });
}
export function createSurfaces(game) {
  const R = game.render, V = { vertexColors: true, moving: true }, cache = {};
  const lamp = (color, strength) => { const m = R.glow(color, strength); m.userData.base = strength; return m; };
  const MAKE = {
    slab: () => R.material('stone', { ...V, moss: 0.12, wet: 0.15 }), stone: () => R.material('stone', { ...V, moss: 0.5 }),  earth: () => R.material('earth', V), bark: () => R.material('bark', { ...V, moss: 0.5 }), brass: () => R.material('brass', { ...V, moss: 0.05 }), ceramic: () => R.material('ceramic', { ...V, moss: 0.1, glyph: 0.4 }),
    bone: () => R.material('bone', { ...V, side: THREE.DoubleSide }), leaf: () => R.material('leaf', { ...V, sway: 0.03, side: THREE.DoubleSide }), golden: () => R.material('leaf', { ...V, sway: 0.03, side: THREE.DoubleSide, color: PALETTE.gold }),
    ice: () => R.material('glass', { ...V, color: PALETTE.water.clone().lerp(PALETTE.moon, 0.45), opacity: 0.62, depthWrite: true }), glass: () => R.material('glass', { ...V, opacity: 0.5 }),
    seam: () => lamp(PALETTE.safe, GLOW.seam), heart: () => lamp(PALETTE.safe, GLOW.magic), warm: () => lamp(PALETTE.sun, GLOW.seam), storm: () => lamp(MAGIC.stormbinder.edge, GLOW.magic), spirit: () => lamp(MAGIC.bonesinger.edge, GLOW.seam), ghost: spiritSkin, omen: () => lamp(PALETTE.danger, GLOW.magic),
  };
  const get = (k) => (cache[k] ||= MAKE[k]?.() || R.material('stone', V));
  return { get, GLOWS: ['seam', 'heart', 'warm', 'storm', 'spirit'],
    // 1 is awake, 0 is dark. The hush uses it on everything at once.
    power(p) { for (const k of this.GLOWS) if (cache[k]) cache[k].emissiveIntensity = cache[k].userData.base * p; }, isGlow: (k) => LIT.has(k),
    dispose() { for (const k in cache) if (cache[k].userData.base || cache[k].isShaderMaterial) cache[k].dispose(); for (const k in cache) delete cache[k]; } };
}
const LIT = new Set(['seam', 'heart', 'warm', 'storm', 'spirit', 'omen', 'ghost']);
