// Fair warnings. Ember shapes on the ground mean "get out", a white star means "parry now". Two draw calls for all of it.
import * as THREE from 'three';
import { PALETTE, GLOW } from '../../core/art.js';
const N = 14, W = N + 1, VERTS = W * W, MAX = 26, DOTS = 160, SHAPE = { disc: 0, ring: 1, lane: 2, cone: 3, wave: 4, safe: 5 };
const fogV = 'uniform vec3 uFog; uniform float uFogK; varying float vFog;', fogM = 'vFog = 1. - exp(-uFogK * uFogK * mv.z * mv.z);';
export function createMarks(game) {
  const pos = new Float32Array(MAX * VERTS * 3), loc = new Float32Array(MAX * VERTS * 2), a = new Float32Array(MAX * VERTS * 4), b = new Float32Array(MAX * VERTS * 4), idx = [];
  for (let m = 0; m < MAX; m++) for (let i = 0; i < N; i++) for (let j = 0; j < N; j++) { const k = m * VERTS + i * W + j; idx.push(k, k + 1, k + W, k + 1, k + W + 1, k + W); }
  const g = new THREE.BufferGeometry(), attr = { position: [pos, 3], aLoc: [loc, 2], aA: [a, 4], aB: [b, 4] }; for (const k in attr) g.setAttribute(k, new THREE.BufferAttribute(attr[k][0], attr[k][1]).setUsage(THREE.DynamicDrawUsage)); g.setIndex(idx);
  const U = { uTime: { value: 0 }, uFog: { value: new THREE.Color() }, uFogK: { value: 0 }, uHot: { value: PALETTE.danger.clone() }, uCore: { value: PALETTE.sun.clone() }, uSafe: { value: PALETTE.safe.clone() }, uGain: { value: GLOW.seam } };
  const mat = new THREE.ShaderMaterial({ uniforms: U, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, polygonOffset: true, polygonOffsetFactor: -4, polygonOffsetUnits: -8, side: THREE.DoubleSide,
    vertexShader: `attribute vec2 aLoc; attribute vec4 aA, aB; varying vec2 vL; varying vec4 vA, vB; ${fogV} uniform float uTime;
      void main(){ vL = aLoc; vA = aA; vB = aB; vec4 mv = modelViewMatrix * vec4(position, 1.); ${fogM} gl_Position = projectionMatrix * mv; if (uTime > aA.y + aA.z + .3) gl_Position = vec4(2., 2., 2., 1.); }`,
    fragmentShader: `varying vec2 vL; varying vec4 vA, vB; varying float vFog; uniform float uTime, uGain; uniform vec3 uHot, uCore, uSafe, uFog;
      float h(vec2 p){ p = fract(p * vec2(.1031, .103)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
      float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
      void main(){ float t = uTime - vA.y, k = clamp(t / vA.z, 0., 1.), gone = clamp((t - vA.z) / .28, 0., 1.), kind = vA.x, d, fill, R = vB.x; // d: metres inside the edge
        float r = length(vL); vec2 q = vL; float nz = n(vL * 2.2 + uTime * .4) * .6 + n(vL * 6. - uTime * .7) * .4;
        if (kind < .5 || kind > 4.5) { d = R - r; fill = step(r, R * k); }
        else if (kind < 1.5) { d = min(R - r, r - vB.y); fill = step(r, mix(vB.y, R, k)); }
        else if (kind < 2.5) { d = min(vB.y - abs(vL.x), min(vL.y, R - vL.y)); fill = step(vL.y, R * k); }
        else if (kind < 3.5) { float an = abs(atan(vL.x, vL.y)); d = min(R - r, (vB.y - an) * r); fill = step(r, R * k); }
        else { float e = R * k; d = vB.y - abs(r - e); fill = 1.; }
        float inside = smoothstep(0., .1, d), edge = inside * (1. - smoothstep(.06, .34 + nz * .18, d)), body = inside * mix(.05, .24, fill) * (.45 + nz * 1.1);
        float front = 0.; if (kind < 3.5 || kind > 4.5) { float e = kind > 1.5 && kind < 2.5 ? vL.y - R * k : r - (kind > .5 && kind < 1.5 ? mix(vB.y, R, k) : R * k); front = inside * smoothstep(.35, 0., abs(e)) * .7; }
        if (kind > 3.5 && kind < 4.5) { float w = 1. - abs(r - R * k) / vB.y; body = inside * w * w * (.6 + nz); edge = inside * smoothstep(.72, 1., w) * 1.3; }
        float lit = edge * 1.25 + body + front, a = clamp(lit, 0., 1.) * smoothstep(0., .1, t + .03) * (1. - gone); float beat = 1. + smoothstep(.75, 1., k) * .9 * (1. - gone);
        vec3 c = kind > 4.5 ? uSafe : mix(uHot, uCore, clamp(edge * nz * .8 + smoothstep(.0, .1, gone) * (1. - gone), 0., 1.)); c *= uGain * beat * a * (kind > 4.5 ? vB.z : 1.);
        gl_FragColor = vec4(c * (1. - vFog), a * .42);
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
      }` });
  const mesh = new THREE.Mesh(g, mat); mesh.frustumCulled = false; mesh.renderOrder = 4; mesh.name = 'enemy-marks'; for (let i = 0; i < MAX * VERTS; i++) a[i * 4 + 1] = -99;

  // Glowing dots, drawn afresh each frame: eyes, lanterns, tells, shots.
  const quad = new THREE.InstancedBufferGeometry(); quad.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); quad.setIndex([0, 1, 2, 0, 2, 3]);
  const dp = new Float32Array(DOTS * 4), dc = new Float32Array(DOTS * 4), ap = new THREE.InstancedBufferAttribute(dp, 4).setUsage(THREE.DynamicDrawUsage), ac = new THREE.InstancedBufferAttribute(dc, 4).setUsage(THREE.DynamicDrawUsage); quad.setAttribute('aP', ap); quad.setAttribute('aC', ac); quad.instanceCount = 0;
  const dmat = new THREE.ShaderMaterial({ uniforms: U, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending,
    vertexShader: `attribute vec4 aP, aC; varying vec2 vQ; varying vec4 vC; ${fogV} void main(){ vQ = position.xy; vC = aC; vec4 mv = viewMatrix * vec4(aP.xyz, 1.); mv.xyz += normalize(-mv.xyz) * .25; ${fogM} mv.xy += position.xy * aP.w; gl_Position = projectionMatrix * mv; }`,
    fragmentShader: `varying vec2 vQ; varying vec4 vC; varying float vFog; void main(){ float r = length(vQ), f = max(0., 1. - r); float g = vC.a > .5 ? (pow(max(0., 1. - abs(vQ.x)), 3.) * smoothstep(.07, 0., abs(vQ.y)) + pow(max(0., 1. - abs(vQ.y)), 3.) * smoothstep(.07, 0., abs(vQ.x))) * 1.6 + pow(f, 5.) * 2.5 : pow(f, 2.6) * .55 + smoothstep(.22, .05, r) * .9; if (g < .003) discard; gl_FragColor = vec4(vC.rgb * g * (1. - vFog * .7), 1.);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
      }` });
  const dots = new THREE.Mesh(quad, dmat); dots.frustumCulled = false; dots.renderOrder = 6; dots.name = 'enemy-glows'; let nd = 0; const flashes = Array.from({ length: 10 }, () => ({ t: 1, life: 0.3, size: 1, p: new THREE.Vector3(), of: null }));
  let next = 0;
  // shape: disc, ring (inner w), lane (length r, half width w), cone (half angle w), wave (spreads to r, band w), safe. sec is the time until it hits.
  function mark(shape, x, z, r, sec, o = {}) {
    const m = next; next = (next + 1) % MAX; const kind = SHAPE[shape], yaw = o.yaw || 0, s = Math.sin(yaw), c = Math.cos(yaw), w = o.w || 0, lane = kind === 2, pad = kind === 4 ? w : 0.3, t0 = game.time;
    for (let i = 0; i <= N; i++) for (let j = 0; j <= N; j++) { const k = m * VERTS + i * W + j, lx = (i / N * 2 - 1) * (lane ? w + 0.2 : r + pad), lz = lane ? j / N * r : (j / N * 2 - 1) * (r + pad), px = x + lx * c + lz * s, pz = z - lx * s + lz * c; pos[k * 3] = px; pos[k * 3 + 1] = Math.max(game.world.heightAt(px, pz), game.world.waterLevel ?? -99) + 0.06; pos[k * 3 + 2] = pz; loc[k * 2] = lx; loc[k * 2 + 1] = lz; a[k * 4] = kind; a[k * 4 + 1] = t0; a[k * 4 + 2] = sec; b[k * 4] = r; b[k * 4 + 1] = w; b[k * 4 + 2] = o.gain ?? 1; }
    for (const n in attr) { const A = g.attributes[n]; A.addUpdateRange(m * VERTS * A.itemSize, VERTS * A.itemSize); A.needsUpdate = true; }
    return m;
  }
  function cancel(m) { if (m == null) return; for (let k = m * VERTS; k < (m + 1) * VERTS; k++) a[k * 4 + 2] = Math.min(a[k * 4 + 2], Math.max(0.01, game.time - a[k * 4 + 1])); g.attributes.aA.addUpdateRange(m * VERTS * 4, VERTS * 4); g.attributes.aA.needsUpdate = true; }
  function dot(p, size, c, gain = 1, star = 0) { if (nd >= DOTS) return; const i = nd++ * 4; dp[i] = p.x; dp[i + 1] = p.y; dp[i + 2] = p.z; dp[i + 3] = size; dc[i] = c.r * gain; dc[i + 1] = c.g * gain; dc[i + 2] = c.b * gain; dc[i + 3] = star; }
  // follow(out) may move the star with the weapon it warns about.
  function flash(p, size = 1, follow = null, life = 0.35) { const f = flashes.find((q) => q.t >= q.life) || flashes[0]; f.t = 0; f.size = size; f.life = life; f.of = follow; f.p.copy(p); }
  return { mark, cancel, dot, flash, meshes: [mesh, dots], begin() { nd = 0; },
    end(dt) { for (const f of flashes) if (f.t < f.life) { f.t += dt; const k = f.t / f.life; f.of?.(f.p); dot(f.p, f.size * (1.5 - k * 0.7) * Math.min(1, f.t / 0.05), PALETTE.parry, 5 * (1 - k * k), 1); }
      quad.instanceCount = nd; if (nd) { ap.clearUpdateRanges(); ap.addUpdateRange(0, nd * 4); ap.needsUpdate = true; ac.clearUpdateRanges(); ac.addUpdateRange(0, nd * 4); ac.needsUpdate = true; } dots.visible = nd > 0; U.uTime.value = game.time; const f = game.scene.fog; if (f) { U.uFog.value.copy(f.color); U.uFogK.value = f.isFogExp2 ? f.density : 1.1 / f.far; } },
    clear() { for (let i = 0; i < MAX * VERTS; i++) a[i * 4 + 1] = -99; g.attributes.aA.clearUpdateRanges(); g.attributes.aA.needsUpdate = true; for (const f of flashes) f.t = f.life; nd = 0; quad.instanceCount = 0; } };
}
