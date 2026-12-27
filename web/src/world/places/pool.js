// The Moon Pool. The view to remember: a drowned moon the size of a hill, held in a broken machine ring, doubled in black water.
import * as THREE from 'three';
import { PALETTE as P, fbm, noise } from '../../core/art.js';
import { scatter } from '../scatter.js';
import { fireflies, mist, birds } from '../life.js';
import { FOG_GLSL, U, keep } from '../shared.js';
export const look = () => ({ mossy: 0.5, paved: 0, seams: 1, grass: 0, paveColor: P.stoneDark.clone().lerp(P.stone, 0.4), rings: [new THREE.Vector4(0, 0, 26, 1)], water: { clear: 5, glow: 0.12, deep: P.waterDeep } });
export function build(ctx) {
  const { F, K, L, root } = ctx, TAU = 6.283; ctx.gateScale = 1.5;
  for (let i = 0; i < 26; i++) { const a = i / 26 * TAU + K.R(-0.05, 0.05), d = 28.6 + K.R(0, 1.4), x = Math.cos(a) * d, z = Math.sin(a) * d; if (Math.abs(x) < 6 && z > 0) continue; if (Math.abs(x) < 7 && z < 0) continue; const c = K.r(); if (c < 0.5) K.stele(x, z, K.R(3, 5.6), Math.atan2(-x, -z)); else if (c < 0.75) K.column(x, z, 7, 0.7, K.r() < 0.5 ? 1 : 0, K.R(-0.05, 0.05)); else K.cluster(x, z, K.R(1, 2)); }
  for (const s of [-1, 1]) { K.lantern(s * 4.2, 31.4, 1.3, 0); K.lantern(s * 6.6, -27.4, 1.4, 0.9); K.column(s * 7.5, -29.6, 9, 0.8); }
  K.ring(0, -92, 38, { yaw: 0.1, tilt: -0.06, sink: 5, y: 0, a0: -0.25, a1: 2.5, w: 4.5, d: 5, solidAt: false }); K.ring(0, -92, 30, { yaw: -0.25, tilt: 0.1, sink: 5, y: 0, a0: 0.9, a1: 4.4, w: 2, d: 2.2, solidAt: false });
  // the moon itself: craters from noise, lit from one side, with a halo
  const m = keep(new THREE.ShaderMaterial({ transparent: true, depthWrite: false, fog: false, uniforms: { ...U, uC: { value: P.moon }, uB: { value: P.bone } }, vertexShader: 'varying vec2 vU; void main(){ vU = position.xy / 60.0; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }', fragmentShader: `varying vec2 vU; uniform vec3 uC, uB; uniform float uTime; float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); } float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void main(){ vec2 p = vU * 2.0; float r = length(p); vec3 c = vec3(0.0); float a = 0.0; if (r < 1.0) { vec3 q = vec3(p, sqrt(1.0 - r * r)); vec2 s = q.xy / (0.6 + 0.4 * q.z); float t = n(s * 2.2 + 3.0) * 0.55 + n(s * 5.0) * 0.28 + n(s * 13.0) * 0.17; float cr = 0.0; for (int i = 0; i < 9; i++) { vec2 o = vec2(h(vec2(float(i), 1.0)), h(vec2(float(i), 2.0))) * 1.6 - 0.8; float R = 0.05 + 0.13 * h(vec2(float(i), 3.0)); float d = length(s - o) / R; cr += smoothstep(1.25, 1.0, d) * (smoothstep(0.75, 1.0, d) * 0.3 - 0.16); } float lit = smoothstep(-0.35, 0.9, dot(q, normalize(vec3(0.45, 0.4, 0.75)))); c = mix(uC * 0.42, mix(uC, uB, 0.55) * 1.05, smoothstep(0.32, 0.68, t) + cr) * (0.18 + 0.95 * lit); a = smoothstep(1.0, 0.985, r); }
 float halo = pow(max(1.0 - (r - 1.0) / 1.0, 0.0), 3.0) * step(1.0, r) * 0.3; gl_FragColor = vec4(mix(uC, c, a), max(a, halo));
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
}` })), moon = new THREE.Mesh(keep(new THREE.PlaneGeometry(120, 120)), m); moon.position.set(-14, 62, -215); moon.renderOrder = -5; moon.name = 'moon'; root.add(moon);
  const h = m.fragmentShader; void h;
  for (let i = 0; i < 40; i++) { const a = K.r() * TAU, d = K.R(32, 52); if (Math.abs(Math.cos(a) * d) > 7) K.rock(Math.cos(a) * d, Math.sin(a) * d, K.R(0.6, 2.6)); }
  scatter(ctx, { species: [['dead', 5], ['pine', 3]], trees: 1.5, step: 6.5, ferns: 50, reeds: 0, clear: [{ x: 0, z: -70, r: 14 }], farCol: P.leaf.clone().multiplyScalar(0.7) });
  fireflies(ctx, 180, 0.8); mist(ctx, 40, 0.34, 0.5, 110);
}
