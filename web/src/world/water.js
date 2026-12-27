// Still water: sky colour by angle, ripples in the wind, depth from the field texture, a soft foam line, and rings around wading players.
import * as THREE from 'three';
import { PALETTE as P } from '../core/art.js';
import { U, keep } from './shared.js';
import { noiseTexture } from './textures.js';
export function waterMaterial(fu, o = {}) {
  return keep(new THREE.ShaderMaterial({ transparent: true, depthWrite: true, fog: false, uniforms: { ...U, ...fu, tN: { value: noiseTexture() }, uDeep: { value: o.deep || P.waterDeep }, uMid: { value: o.mid || P.water }, uFoam: { value: P.foam }, uSafe: { value: P.safe }, uGlow: { value: o.glow || 0 }, uClear: { value: o.clear ?? 1.4 }, uLevel: { value: o.level ?? fu.uWater.value } },
    vertexShader: 'varying vec3 vW; void main(){ vec4 w = modelMatrix * vec4(position, 1.0); vW = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }',
    fragmentShader: /* glsl */`varying vec3 vW; uniform sampler2D tN, tField; uniform vec4 uField, uWind; uniform vec3 uDeep, uMid, uFoam, uSunDir, uSunCol, uSkyCol, uHorizon, uFogCol, uP0, uP1, uSafe; uniform float uTime, uFogDen, uClear, uLevel, uGlow, uNight, uWake;
void main(){ vec2 p = vW.xz; vec3 V = cameraPosition - vW; float dist = length(V); V /= dist; vec2 uv = (p - uField.xy + 0.5) / uField.zw; float bed = texture2D(tField, uv).r; float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0); float depth = mix(5.0, uLevel - bed, inside);
 vec2 wd = uWind.xy * uTime; vec2 n1 = texture2D(tN, p * 0.045 + wd * 0.006).rg, n2 = texture2D(tN, p * 0.13 - wd.yx * 0.011).rg, n3 = texture2D(tN, p * 0.41 + wd * 0.03).rg; float calm = texture2D(tN, p * 0.009 + wd * 0.001).b;
 vec2 r = (n1 - 0.502) * 0.5 + (n2 - 0.502) * 0.38 + (n3 - 0.502) * 0.24; r *= mix(0.12, 0.5, smoothstep(0.35, 0.7, calm)) * (0.7 + 0.5 * uWind.z) * (1.0 - smoothstep(30.0, 160.0, dist) * 0.75);
 float ringF = 0.0; for (int i = 0; i < 2; i++) { vec3 q = i == 0 ? uP0 : uP1; float d = distance(p, q.xz); float w = step(q.y, uLevel + 0.12) * (1.0 - smoothstep(0.3, 2.6, d)); float s = sin(d * 11.0 - uTime * 8.0); r += normalize(p - q.xz + 1e-3) * s * w * 0.16; ringF += w * smoothstep(0.75, 1.0, s) * 0.35; }
 vec3 N = normalize(vec3(-r.x, 1.0, -r.y)); float F = 0.03 + 0.97 * pow(1.0 - max(dot(N, V), 0.0), 5.0); vec3 R = reflect(-V, N); R.y = abs(R.y);
 vec3 sky = mix(uHorizon, uSkyCol, pow(smoothstep(0.0, 0.62, R.y), 0.62)); float hill = smoothstep(0.17, 0.1, R.y + (texture2D(tN, vec2(atan(R.x, R.z) * 0.7, 0.2)).b - 0.5) * 0.12); sky = mix(sky, mix(uFogCol, uMid, 0.45) * 0.62, hill * 0.75); float cl = texture2D(tN, R.xz / (R.y + 0.2) * 0.055).b; sky += uSunCol * smoothstep(0.55, 0.8, cl) * 0.12;
 float spec = pow(max(dot(R, uSunDir), 0.0), 420.0) * 5.0 + pow(max(dot(R, uSunDir), 0.0), 30.0) * 0.16; float tk = clamp(1.0 - exp(-max(depth, 0.0) * uClear), 0.0, 1.0);
 vec3 body = mix(uMid * 0.8, uDeep, smoothstep(0.1, 1.8, depth)) * (uSkyCol * 0.55 + uSunCol * 0.35 + 0.12); body += uSafe * uGlow * (0.4 + 0.6 * texture2D(tN, p * 0.05 + uTime * 0.01).b) * (0.4 + 0.6 * uWake); vec3 c = mix(body, sky, F) + uSunCol * spec;
 float lace = texture2D(tN, p * 0.55 + r * 0.6 + wd * 0.01).b; float edge = (1.0 - smoothstep(0.0, 0.16 + 0.05 * sin(uTime * 0.8 + p.x * 0.4 + p.y * 0.3), depth)) * step(0.0, depth); float foam = clamp(edge * smoothstep(0.38, 0.6, lace) * 0.75 + ringF, 0.0, 1.0); c = mix(c, uFoam * (uSunCol * 0.5 + uSkyCol * 0.45), foam);
 float a = clamp(max(tk * 0.93, F) + foam, 0.0, 1.0) * smoothstep(-0.02, 0.05, depth); float f = 1.0 - exp(-pow(dist * uFogDen * 0.85, 2.0)); c = mix(c, uFogCol, f); gl_FragColor = vec4(c, max(a, f * step(0.0, depth)));
 #include <tonemapping_fragment>
 #include <colorspace_fragment>
}` }));
}
export function buildWater(F, fu, root, o) { const g = keep(new THREE.PlaneGeometry(1400, 1400).rotateX(-Math.PI / 2)), m = new THREE.Mesh(g, waterMaterial(fu, o)); m.position.set(F.x0 + F.nx / 2, F.L.water, F.z0 + F.nz / 2); m.renderOrder = 2; m.name = 'water'; root.add(m); return m; }
