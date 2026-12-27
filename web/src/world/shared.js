// Uniforms every world shader shares: one clock, one wind, two players, one light.
import * as THREE from 'three';
export const U = {
  uTime: { value: 0 }, uWind: { value: new THREE.Vector4(0.8, 0.6, 0.5, 0) }, // x, z direction, gust 0..1
  uP0: { value: new THREE.Vector3(0, -99, 0) }, uP1: { value: new THREE.Vector3(0, -99, 0) },
  uWake: { value: 0 }, uFlash: { value: 0 }, uNight: { value: 0 },
  uSunDir: { value: new THREE.Vector3(0.4, 0.6, 0.3) }, uSunCol: { value: new THREE.Color(1, 0.9, 0.7) }, uSkyCol: { value: new THREE.Color(0.4, 0.6, 0.8) }, uHorizon: { value: new THREE.Color(0.8, 0.85, 0.8) }, uFogCol: { value: new THREE.Color(0.7, 0.8, 0.8) }, uFogDen: { value: 0.0075 },
};
export const WIND_GLSL = /* glsl */`
uniform float uTime; uniform vec4 uWind;
vec3 windAt(vec3 wp, float amount){
  float g = sin(dot(wp.xz, uWind.xy) * 0.22 - uTime * 1.9) * 0.5 + 0.5; g = mix(0.35, 1.0, g) * (0.45 + uWind.z);
  float f = sin(uTime * 3.1 + wp.x * 1.7 + wp.z * 1.3) * 0.22 + sin(uTime * 5.3 + wp.z * 2.9) * 0.1;
  return vec3(uWind.x * (g + f), -0.18 * g, uWind.y * (g - f)) * amount;
}`;
export const FOG_GLSL = /* glsl */`
uniform vec3 uFogCol, uSunDir, uSunCol, uHorizon; uniform float uFogDen;
vec3 haze(vec3 col, vec3 wp, vec3 cam){ vec3 v = wp - cam; float d = length(v); float f = 1.0 - exp(-pow(d * uFogDen, 1.5)); float s = pow(max(dot(v / d, uSunDir), 0.0), 6.0);
  return mix(col, mix(uFogCol, uSunCol * 1.05, s * 0.45), clamp(f, 0.0, 1.0)); }`;
// Add our uniforms and code to a standard material without losing its own onBeforeCompile (job 1 may set one).
export function patch(mat, key, fn, uniforms = {}) {
  const before = mat.onBeforeCompile, k0 = mat.customProgramCacheKey?.bind(mat);
  mat.onBeforeCompile = (s, r) => { before?.call(mat, s, r); Object.assign(s.uniforms, uniforms); fn(s); };
  mat.customProgramCacheKey = () => (k0 ? k0() : '') + key; return mat;
}
export const bin = []; // things to dispose of when the scene goes
export const keep = (o) => { bin.push(o); return o; };
export const clearBin = () => { for (const o of bin) o.dispose?.(); bin.length = 0; };
