// Small helpers for drawing full-screen passes and baking textures on the graphics card.
import * as THREE from 'three';
const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), tri = new THREE.BufferGeometry();
tri.setAttribute('position', new THREE.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
export const VERT = 'varying vec2 uv0; void main(){ uv0=position.xy*.5+.5; gl_Position=vec4(position.xy,0.,1.); }';
export const triangle = tri;
// Plain lookups say which mip they want. Without that, Microsoft's shader compiler (Xbox, Windows) must unroll every loop around them.
export const TEX0 = '#define tex0(s, u) textureLod(s, u, 0.)\n';
export const passes = []; // every full-screen pass, so all can be prepared before the first picture
export function pass(fragmentShader, uniforms, extra = {}) {
  const material = new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: TEX0 + fragmentShader, uniforms, depthTest: false, depthWrite: false, blending: THREE.NoBlending, toneMapped: false, ...extra });
  const scene = new THREE.Scene(), mesh = new THREE.Mesh(tri, material); mesh.frustumCulled = false; scene.add(mesh); scene.matrixWorldAutoUpdate = false;
  const p = { material, u: uniforms, scene, cam, screen: false, draw(renderer, target) { renderer.setRenderTarget(target); renderer.render(scene, cam); }, dispose() { material.dispose(); } }; passes.push(p); return p;
}
export const target = (w, h, o = {}) => new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, depthBuffer: false, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter, ...o });
export function noiseTexture() {
  // R: random. G: the same shifted by (37,17), so one lookup gives two slices of 3D noise. B, A: independent values.
  const n = 256, d = new Uint8Array(n * n * 4), r = new Uint8Array(n * n), hash = (i) => { let t = Math.imul(i + 0x6d2b79f5, 0x2c1b3c6d); t = Math.imul(t ^ (t >>> 15), 0x297a2d39); return ((t ^ (t >>> 13)) >>> 0) & 255; };
  for (let i = 0; i < n * n; i++) r[i] = hash(i);
  for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) { const i = y * n + x; d[i * 4] = r[i]; d[i * 4 + 1] = r[((y - 17) & 255) * n + ((x - 37) & 255)]; d[i * 4 + 2] = hash(i + 99991); d[i * 4 + 3] = hash(i + 777777); }
  const t = new THREE.DataTexture(d, n, n); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.minFilter = t.magFilter = THREE.LinearFilter; t.needsUpdate = true; return t;
}
