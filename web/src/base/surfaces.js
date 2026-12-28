// The surfaces this folder uses, asked from the renderer once. One glow material serves every colour of light at home, so the hush can dim them all together.
import * as THREE from 'three';
import { PALETTE, MAGIC, GLOW } from '../core/art.js';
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
  const R = game.render, V = { vertexColors: true, moving: true, sway: 0, unique: true }, cache = {}, glows = [];
  // White-hot where it faces you, coloured at the edge, like render.glow, but the colour comes from each vertex.
  function glow() { const m = new THREE.MeshStandardMaterial({ color: 0x000000, emissive: 0xffffff, emissiveIntensity: 1, roughness: 0.4, vertexColors: true }); m.onBeforeCompile = (s) => { s.fragmentShader = s.fragmentShader.replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\n{ totalEmissiveRadiance *= vColor.rgb; float f = clamp(dot(normalize(vNormal), normalize(vViewPosition)), 0., 1.), top = max(max(totalEmissiveRadiance.r, totalEmissiveRadiance.g), totalEmissiveRadiance.b); totalEmissiveRadiance = mix(totalEmissiveRadiance * .62, totalEmissiveRadiance + vec3(top) * .32, f * f * f); }'); }; m.customProgramCacheKey = () => 'homeglow'; glows.push(m); return m; }
  const MAKE = {
    wood: () => R.material('wood', { ...V, moss: 0.03 }), stone: () => R.material('stone', { ...V, moss: 0.24 }), bark: () => R.material('bark', { ...V, moss: 0.34 }), brass: () => R.material('brass', { ...V, moss: 0.05 }), leaf: () => R.material('leaf', { ...V, side: THREE.DoubleSide }), ice: () => R.material('glass', { ...V, color: PALETTE.water.clone().lerp(PALETTE.moon, 0.45), opacity: 0.62, depthWrite: true }), glow, ghost: spiritSkin,
    petal: () => new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.62, side: THREE.DoubleSide, emissive: PALETTE.safe, emissiveIntensity: 0.05 }),
    bone: () => R.material('bone', { ...V, side: THREE.DoubleSide }),
  };
  const own = (k) => (MAKE[k] || MAKE.stone)(), get = (k) => (cache[k] ||= own(k));
  return { get, own, isGlow: (k) => k === 'glow' || k === 'ghost',
    // 1 is awake, 0 is dark.
    power(p) { for (const m of glows) m.emissiveIntensity = p; }, dispose() { for (const k in cache) { cache[k].dispose(); delete cache[k]; } glows.length = 0; } };
}
