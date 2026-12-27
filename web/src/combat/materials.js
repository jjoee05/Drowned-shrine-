// Glass and ice: a lit surface with a bright rim and drifting inner glints. Works on skinned meshes too, so the Echo can wear it.
import * as THREE from 'three';
import { tint } from './colors.js';
export function crystal({ color = 'glasswright', part = 'core', rim = 'glasswright', opacity = 0.3, rimPower = 1, vertexColors = false, flat = true, roughness = 0.12 } = {}) {
  const mat = new THREE.MeshStandardMaterial({ color: tint(color, part), roughness, metalness: 0, transparent: true, opacity, side: THREE.DoubleSide, flatShading: flat, vertexColors }), u = { uRim: { value: new THREE.Color().set(tint(rim)) }, uPow: { value: rimPower }, uTime: { value: 0 } };
  mat.onBeforeCompile = (s) => { Object.assign(s.uniforms, u); s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform vec3 uRim; uniform float uPow, uTime;').replace('#include <opaque_fragment>', `
    { vec3 cv = normalize(vViewPosition); float cr = pow(1.0 - abs(dot(normal, cv)), 2.4), gl = dot(normal, vec3(0.5, 0.7, 0.3)) * 5.0 + dot(vViewPosition, vec3(0.5, 1.1, 0.2)) * 1.4 + uTime * 0.35;
      float st = pow(0.5 + 0.5 * sin(gl), 22.0) + 0.5 * pow(0.5 + 0.5 * sin(gl * 1.7 + 1.3), 34.0);
      outgoingLight = outgoingLight * 0.9 + (uRim * cr * 1.1 + mix(uRim, vec3(1.0), 0.65) * st * 0.55) * uPow; diffuseColor.a = clamp(diffuseColor.a + diffuseColor.a * (cr * 1.6 + st * 0.9), 0.0, 0.96); }
    #include <opaque_fragment>`); };
  mat.customProgramCacheKey = () => 'crystal'; mat.crystal = u; return mat;
}
