// Development only: measures the light each mood's sky casts, in the layout three uses for ambient light. Saved as sqrt(colour / 8).
import * as THREE from 'three';
import { DOME, DOME_VERT } from '../sky.glsl.js';
import { triangle } from '../gpu.js';
export function lightLayer(renderer, sky, moods, name) {
  moods.set(name, 0); sky.update(0, 0); const scene = new THREE.Scene(), mesh = new THREE.Mesh(triangle, new THREE.ShaderMaterial({ vertexShader: DOME_VERT, fragmentShader: DOME, uniforms: { ...sky.uniforms, isEnv: { value: 1 } }, depthWrite: false, toneMapped: false })); mesh.frustumCulled = false; scene.add(mesh);
  const g = new THREE.PMREMGenerator(renderer), rt = g.fromScene(scene, 0, 0.1, 10), w = rt.width, h = rt.height, f = new Uint16Array(w * h * 4), d = new Uint8Array(w * h * 4); renderer.readRenderTargetPixels(rt, 0, 0, w, h, f); if (w !== 768 || h !== 1024) throw new Error('light map is ' + w + 'x' + h);
  for (let i = 0; i < f.length; i++) d[i] = i % 4 === 3 ? 255 : Math.min(255, Math.sqrt(Math.max(0, THREE.DataUtils.fromHalfFloat(f[i])) / 8) * 255); g.dispose(); return d;
}
