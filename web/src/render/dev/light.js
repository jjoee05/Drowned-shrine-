// Development only: measures the light each mood's sky casts, as eight strips from sharp to soft, each a map of all directions. Saved as sqrt(colour / 8).
import * as THREE from 'three';
import { DOME, DOME_VERT } from '../sky.glsl.js';
import { triangle, pass, target } from '../gpu.js';
export function lightLayer(renderer, sky, moods, name) {
  moods.set(name, 0); sky.update(0, 0); const scene = new THREE.Scene(), mesh = new THREE.Mesh(triangle, new THREE.ShaderMaterial({ vertexShader: DOME_VERT, fragmentShader: DOME, uniforms: { ...sky.uniforms, isEnv: { value: 1 } }, depthWrite: false, toneMapped: false })); mesh.frustumCulled = false; scene.add(mesh);
  const g = new THREE.PMREMGenerator(renderer), rt = g.fromScene(scene, 0, 0.1, 10), p = pass(`#define ENVMAP_TYPE_CUBE_UV
#define CUBEUV_TEXEL_WIDTH ${1 / rt.width}
#define CUBEUV_TEXEL_HEIGHT ${1 / rt.height}
#define CUBEUV_MAX_MIP ${(Math.log2(rt.height) - 2).toFixed(1)}
#include <common>
#include <cube_uv_reflection_fragment>
varying vec2 uv0; uniform sampler2D tex; void main(){ float k=floor(uv0.y*8.), v=fract(uv0.y*8.), a=(uv0.x-.5)*6.2831853, e=(v-.5)*3.14159265; vec3 d=vec3(sin(a)*cos(e),sin(e),cos(a)*cos(e)); gl_FragColor=vec4(textureCubeUV(tex,d,k/7.).rgb,1.); }`, { tex: { value: rt.texture } });
  const W = 128, H = 512, t = target(W, H, { type: THREE.FloatType }), f = new Float32Array(W * H * 4), d = new Uint8Array(W * H * 4); p.draw(renderer, t); renderer.readRenderTargetPixels(t, 0, 0, W, H, f); for (let i = 0; i < f.length; i++) d[i] = i % 4 === 3 ? 255 : Math.min(255, Math.sqrt(Math.max(0, f[i]) / 8) * 255); g.dispose(); return d;
}
