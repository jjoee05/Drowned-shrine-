// Both players' views from ONE set of draw calls. The graphics card runs each draw for two layers of the same picture stack, and every scene
// shader is given both cameras and told which layer it is on (OVR_multiview2). The processor hands over each object once instead of twice,
// which is what limited two players on the console. Where the feature is missing, `pair.ok` is false and the views are drawn one by one.
import * as THREE from 'three';
const BLOCK = `
layout(std140) uniform Pair { highp mat4 pairV[2]; highp mat4 pairP[2]; highp vec4 pairE[2]; highp mat4 pairT[2]; };
#define VIEW_ID int(gl_ViewID_OVR)
`; // T: from the first camera's space to this one's, because three works out matrices and lights for the first
const VERT = BLOCK + '#define viewMatrix pairV[VIEW_ID]\n#define projectionMatrix pairP[VIEW_ID]\n#define cameraPosition pairE[VIEW_ID].xyz\n#define modelViewMatrix (pairT[VIEW_ID]*modelViewMatrix)\n#define normalMatrix (mat3(pairT[VIEW_ID])*normalMatrix)\n';
const FRAG = BLOCK + '#define viewMatrix pairV[VIEW_ID]\n#define cameraPosition pairE[VIEW_ID].xyz\n';
const MARK = 'uniform bool isOrthographic;';
function rewrite(s) {
  const at = s.indexOf(MARK); if (at < 0 || !s.startsWith('#version 300 es')) return s; const cut = at + MARK.length, vertex = s.includes('uniform mat4 modelViewMatrix;');
  const head = s.slice(0, cut).replace('#version 300 es', '#version 300 es\n#extension GL_OVR_multiview2 : require' + (vertex ? '\nlayout(num_views=2) in;' : ''));
  return head + (vertex ? VERT : FRAG) + s.slice(cut).replace('light.direction = directionalLight.direction;', 'light.direction = mat3(pairT[VIEW_ID]) * directionalLight.direction;').replace('pointLight.position - geometryPosition', '(pairT[VIEW_ID] * vec4(pointLight.position, 1.0)).xyz - geometryPosition').replace(/(directionalLights\s*\[\s*0\s*\]\.direction)/g, '(mat3(pairT[VIEW_ID]) * $1)');
}
// A tiny real drawing: one triangle into two layers at different depths, coloured from a shared block by layer. Anything unexpected means no.
function works(gl, ext) {
  const made = [], keep = (x, kill) => { made.push(() => gl[kill](x)); return x; }; let good = false;
  try {
    while (gl.getError()) { /* clear */ } const S = 16, tex = (f) => { const t = keep(gl.createTexture(), 'deleteTexture'); gl.bindTexture(gl.TEXTURE_2D_ARRAY, t); gl.texStorage3D(gl.TEXTURE_2D_ARRAY, 1, f, S, S, 2); return t; }, col = tex(gl.RGBA16F), dep = tex(gl.DEPTH_COMPONENT24), fb = keep(gl.createFramebuffer(), 'deleteFramebuffer'); gl.bindTexture(gl.TEXTURE_2D_ARRAY, null); gl.getExtension('EXT_color_buffer_float');
    gl.bindFramebuffer(gl.FRAMEBUFFER, fb); ext.framebufferTextureMultiviewOVR(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, col, 0, 0, 2); ext.framebufferTextureMultiviewOVR(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, dep, 0, 0, 2); if (gl.checkFramebufferStatus(gl.FRAMEBUFFER) !== gl.FRAMEBUFFER_COMPLETE) return false;
    const block = 'layout(std140) uniform T { highp vec4 tint[2]; };\n', p = keep(gl.createProgram(), 'deleteProgram'); for (const [k, body] of [[gl.VERTEX_SHADER, 'layout(num_views=2) in;\nprecision highp float;' + block + 'void main(){ gl_Position=vec4(gl_VertexID==1?3.:-1.,gl_VertexID==2?3.:-1.,tint[int(gl_ViewID_OVR)].w,1.); }'], [gl.FRAGMENT_SHADER, 'precision highp float;' + block + 'out vec4 c; void main(){ c=vec4(tint[int(gl_ViewID_OVR)].rgb,1.); }']]) { const s = keep(gl.createShader(k), 'deleteShader'); gl.shaderSource(s, '#version 300 es\n#extension GL_OVR_multiview2 : require\n' + body); gl.compileShader(s); gl.attachShader(p, s); } gl.linkProgram(p); if (!gl.getProgramParameter(p, gl.LINK_STATUS)) return false;
    const u = keep(gl.createBuffer(), 'deleteBuffer'); gl.bindBuffer(gl.UNIFORM_BUFFER, u); gl.bufferData(gl.UNIFORM_BUFFER, new Float32Array([1, 0.25, 0, 0.1, 0, 0.5, 1, 0.6]), gl.STATIC_DRAW); gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, u); gl.useProgram(p); gl.viewport(0, 0, S, S); gl.disable(gl.SCISSOR_TEST); gl.disable(gl.BLEND); gl.disable(gl.CULL_FACE); gl.enable(gl.DEPTH_TEST); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); gl.bindVertexArray(null); gl.drawArrays(gl.TRIANGLES, 0, 3);
    good = [[1, 0.25, 0], [0, 0.5, 1]].every((want, i) => { const r = keep(gl.createFramebuffer(), 'deleteFramebuffer'), d = new Float32Array(4); gl.bindFramebuffer(gl.READ_FRAMEBUFFER, r); gl.framebufferTextureLayer(gl.READ_FRAMEBUFFER, gl.COLOR_ATTACHMENT0, col, 0, i); gl.readPixels(8, 8, 1, 1, gl.RGBA, gl.FLOAT, d); return want.every((w, k) => Math.abs(w - d[k]) < 0.02); }) && gl.getError() === 0;
  } catch { good = false; } finally { gl.bindFramebuffer(gl.FRAMEBUFFER, null); gl.useProgram(null); gl.bindBuffer(gl.UNIFORM_BUFFER, null); for (const f of made) f(); } return good;
}
export function createPair(renderer, off) {
  const gl = renderer.getContext(), ext = !off && gl.getExtension('OVR_multiview2'), able = !!ext && works(gl, ext); renderer.resetState(); const api = { able, ok: able, on: false, VIEWS: 2 }; if (!able) return api;
  // Changes over at the next place. Shaders of the other kind are set aside under another name and found again when it changes back.
  let wish = true; api.wish = (v) => { wish = !!v; }; api.settle = (materials) => { if (wish === api.ok) return; api.ok = wish; const mine = wish ? '#pair' : '#single', other = wish ? '#single' : '#pair'; for (const p of renderer.info.programs) { if (p.cacheKey.endsWith(mine)) p.cacheKey = p.cacheKey.slice(0, -mine.length); else if (p.scene && !p.cacheKey.endsWith(other)) p.cacheKey += other; } for (const m of materials()) renderer.properties.remove(m); };
  const source = gl.shaderSource.bind(gl); gl.shaderSource = (sh, s) => source(sh, api.on ? rewrite(s) : s);
  const data = new Float32Array(104), buffer = gl.createBuffer(); gl.bindBuffer(gl.UNIFORM_BUFFER, buffer); gl.bufferData(gl.UNIFORM_BUFFER, data.byteLength, gl.DYNAMIC_DRAW); gl.bindBuffer(gl.UNIFORM_BUFFER, null);
  // Something is drawn when either player can see it.
  const seen = [new THREE.Frustum(), new THREE.Frustum()], F = THREE.Frustum.prototype, inBox = F.intersectsObject, inSprite = F.intersectsSprite, m = new THREE.Matrix4(); let busy = false;
  F.intersectsObject = function (o) { return busy ? inBox.call(seen[0], o) || inBox.call(seen[1], o) : inBox.call(this, o); }; F.intersectsSprite = function (o) { return busy ? inSprite.call(seen[0], o) || inSprite.call(seen[1], o) : inSprite.call(this, o); };
  api.sees = (sphere) => seen[0].intersectsSphere(sphere) || seen[1].intersectsSphere(sphere);
  api.aim = (cams) => {
    for (let i = 0; i < 2; i++) { const c = cams[i] || cams[0], e = c.matrixWorld.elements; data.set(c.matrixWorldInverse.elements, i * 16); data.set(c.projectionMatrix.elements, 32 + i * 16); data[64 + i * 4] = e[12]; data[65 + i * 4] = e[13]; data[66 + i * 4] = e[14]; data[67 + i * 4] = 1; m.multiplyMatrices(c.matrixWorldInverse, cams[0].matrixWorld); data.set(m.elements, 72 + i * 16); seen[i].setFromProjectionMatrix(m.multiplyMatrices(c.projectionMatrix, c.matrixWorldInverse)); }
    gl.bindBuffer(gl.UNIFORM_BUFFER, buffer); gl.bufferSubData(gl.UNIFORM_BUFFER, 0, data); gl.bindBufferBase(gl.UNIFORM_BUFFER, 0, buffer); gl.bindBuffer(gl.UNIFORM_BUFFER, null);
  };
  api.render = (scene, cams, stack) => { api.aim(cams); api.cams = cams; api.on = busy = true; try { renderer.setRenderTarget(stack.rt); renderer.clear(); renderer.render(scene, cams[0]); } finally { api.on = busy = false; } };
  // A colour and depth picture with two layers. `texture` is for shaders (sampler2DArray). `copy` puts one layer into an ordinary target.
  api.stack = (w, h, mips) => {
    const col = gl.createTexture(), dep = gl.createTexture(), fb = gl.createFramebuffer(), read = [gl.createFramebuffer(), gl.createFramebuffer()], levels = mips ? Math.floor(Math.log2(Math.max(w, h))) + 1 : 1, rt = new THREE.WebGLRenderTarget(w, h, { type: THREE.HalfFloatType, depthBuffer: true }), P = renderer.properties, slot = gl.getParameter(gl.TEXTURE_BINDING_2D_ARRAY);
    gl.bindTexture(gl.TEXTURE_2D_ARRAY, col); gl.texStorage3D(gl.TEXTURE_2D_ARRAY, levels, gl.RGBA16F, w, h, 2); for (const [k, v] of [[gl.TEXTURE_MIN_FILTER, mips ? gl.LINEAR_MIPMAP_LINEAR : gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D_ARRAY, k, v);
    gl.bindTexture(gl.TEXTURE_2D_ARRAY, dep); gl.texStorage3D(gl.TEXTURE_2D_ARRAY, 1, gl.DEPTH_COMPONENT24, w, h, 2); for (const k of [gl.TEXTURE_MIN_FILTER, gl.TEXTURE_MAG_FILTER]) gl.texParameteri(gl.TEXTURE_2D_ARRAY, k, gl.NEAREST); gl.bindTexture(gl.TEXTURE_2D_ARRAY, slot);
    renderer.setRenderTarget(null); gl.bindFramebuffer(gl.FRAMEBUFFER, fb); ext.framebufferTextureMultiviewOVR(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, col, 0, 0, 2); ext.framebufferTextureMultiviewOVR(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, dep, 0, 0, 2); const good = gl.checkFramebufferStatus(gl.FRAMEBUFFER) === gl.FRAMEBUFFER_COMPLETE;
    read.forEach((f, i) => { gl.bindFramebuffer(gl.FRAMEBUFFER, f); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, col, 0, i); gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.DEPTH_ATTACHMENT, dep, 0, i); }); gl.bindFramebuffer(gl.FRAMEBUFFER, null); renderer.state.bindFramebuffer(gl.FRAMEBUFFER, null); if (!good) api.ok = false;
    renderer.setRenderTargetFramebuffer(rt, fb); const texture = new THREE.DataArrayTexture(null, w, h, 2), p = P.get(texture); p.__webglTexture = col; p.__webglInit = true; texture.version = 0;
    return {
      rt, texture, width: w, height: h,
      mipmap() { gl.activeTexture(gl.TEXTURE0); const b = gl.getParameter(gl.TEXTURE_BINDING_2D_ARRAY); gl.bindTexture(gl.TEXTURE_2D_ARRAY, col); gl.generateMipmap(gl.TEXTURE_2D_ARRAY); gl.bindTexture(gl.TEXTURE_2D_ARRAY, b); renderer.state.activeTexture(gl.TEXTURE0); },
      copy(i, target) { renderer.setRenderTarget(target); const to = P.get(target).__webglFramebuffer; renderer.state.bindFramebuffer(gl.READ_FRAMEBUFFER, read[i]); renderer.state.bindFramebuffer(gl.DRAW_FRAMEBUFFER, to); gl.blitFramebuffer(0, 0, w, h, 0, 0, w, h, gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT, gl.NEAREST); renderer.state.bindFramebuffer(gl.READ_FRAMEBUFFER, null); renderer.state.bindFramebuffer(gl.FRAMEBUFFER, to); },
      dispose() { gl.deleteTexture(col); gl.deleteTexture(dep); gl.deleteFramebuffer(fb); read.forEach((f) => gl.deleteFramebuffer(f)); P.remove(texture); P.remove(rt); },
    };
  };
  return api;
}
