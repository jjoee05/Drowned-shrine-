// Values every shader in the game shares (sun, haze, water line, wind, time), and the changes that put them into all of three.js's materials.
import * as THREE from 'three';
import { PALETTE, GLOW } from '../core/art.js';
const u = (value) => ({ value });
export const G = {
  drTime: u(0), drWind: u(new THREE.Vector3(1, 0.3, 0.5)), drSunDir: u(new THREE.Vector3(0, 1, 0)), drSunCol: u(new THREE.Color()), drSkyCol: u(new THREE.Color()), drHorizon: u(new THREE.Color()), drFogCol: u(new THREE.Color()),
  drFog: u(new THREE.Vector4(0.0075, 0.012, 0.22, 0)), // distance density, ground mist density, mist falloff per metre, mist base height
  drWaterY: u(-999), drCloud: u(new THREE.Vector4(0.5, 0.55, 0, 0)), // cover, shadow strength, drift x, drift z
  drNoise: u(null), drGlyphs: u(null), drP0: u(new THREE.Vector4()), drP1: u(new THREE.Vector4()), // xyz player, w wakefulness 0..1
  drSeam: u(PALETTE.safe.clone().multiplyScalar(GLOW.seam)), drDetail: u(1), drNight: u(0), drRipA: u(Array.from({ length: 12 }, () => new THREE.Vector4(0, 0, -99, 0))),
};
export const HEAD = /* glsl */`
uniform float drTime, drWaterY, drDetail, drNight; uniform vec3 drWind, drSunDir, drSunCol, drSkyCol, drHorizon, drFogCol, drSeam; uniform vec4 drFog, drCloud, drP0, drP1; uniform highp sampler2D drNoise, drGlyphs;
vec3 drHaze(vec3 rd){ float s = max(dot(rd, drSunDir), 0.); return mix(drFogCol, drHorizon, .35) + drSunCol*(pow(s, 5.)*.055 + pow(s, 40.)*.12); }
// How much haze lies between two points: thin air with distance, plus a mist that lies in low ground.
float drFogAmount(vec3 ro, vec3 rd, float t){ float a = drFog.x*t, cy = max(ro.y - drFog.w, 0.), k = drFog.z*rd.y; float m = drFog.y*exp(-drFog.z*cy)*(abs(k*t) < 1e-3 ? t : (1. - exp(-clamp(k*t, -30., 30.)))/k); return 1. - exp(-a*a - min(m, 3.)*smoothstep(3., 30., t)); }
float drCloudShade(vec3 wp){ if(drCloud.y <= 0.) return 1.; vec2 q = (wp.xz + drSunDir.xz/max(drSunDir.y, .2)*(60. - wp.y))*.0042 + drCloud.zw; float n = textureLod(drNoise, q, 1.).x*.65 + textureLod(drNoise, q*2.7, 1.).y*.35; return 1. - drCloud.y*smoothstep(1. - drCloud.x, 1.16 - drCloud.x, n + .12); }
`;
let patched = false;
export function patchThree() {
  if (patched) return; patched = true;
  const C = THREE.ShaderChunk, swap = (name, a, b) => { if (!C[name].includes(a)) console.warn('render: shader hook missing in', name); C[name] = C[name].replace(a, b); };
  C.fog_pars_vertex = '#ifdef USE_FOG\n varying vec3 vDrFog;\n#endif';
  C.fog_vertex = '#ifdef USE_FOG\n vDrFog = mvPosition.xyz;\n#endif';
  C.fog_pars_fragment = '#ifdef USE_FOG\n varying vec3 vDrFog; uniform vec3 fogColor; uniform float fogDensity;\n#endif\n#ifndef DR_HEAD\n#define DR_HEAD\n' + HEAD + '\n#endif';
  C.fog_fragment = '#ifdef USE_FOG\n { float dT = length(vDrFog); vec3 dD = (vec4(vDrFog, 0.)*viewMatrix).xyz/max(dT, 1e-3); float dF = drFogAmount(cameraPosition, dD, dT);\n #ifdef DR_ADDITIVE\n gl_FragColor.rgb *= 1. - dF;\n #else\n gl_FragColor.rgb = mix(gl_FragColor.rgb, drHaze(dD), dF);\n #endif\n }\n#endif';
  swap('lights_fragment_begin', 'getDirectionalLightInfo( directionalLight, directLight );', 'getDirectionalLightInfo( directionalLight, directLight );\n#ifdef USE_FOG\n if(UNROLLED_LOOP_INDEX == 0) directLight.color *= drCloudShade(cameraPosition + (vec4(geometryPosition, 0.)*viewMatrix).xyz);\n#endif');
  // Shadows fade out at the edge of the map instead of ending in a line.
  const M = 'return mix( 1.0, shadow, shadowIntensity );'; swap('shadowmap_pars_fragment', M, 'vec2 dE = abs(shadowCoord.xy - .5)*2.; return mix(1.0, shadow, shadowIntensity*(1. - smoothstep(.84, .98, max(dE.x, dE.y))));');
  // Every material gets the shared values, including ones other modules write with their own onBeforeCompile.
  const own = Symbol('drHook'), attach = (sh) => { for (const k in G) sh.uniforms[k] = G[k]; };
  const plain = (sh) => attach(sh); plain.toString = () => 'dr';
  Object.defineProperty(THREE.Material.prototype, 'onBeforeCompile', { configurable: true, get() { return this[own] || plain; }, set(f) { const w = function (sh, r) { attach(sh); f.call(this, sh, r); }; w.toString = () => 'dr' + f.toString(); this[own] = w; } });
}
