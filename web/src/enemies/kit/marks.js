// Fair warnings. Ember on the ground (job 4's shared warn ring) means "get out". White on the ground, with a white star, means "block or get out".
// The stars, eyes, lanterns and the moon's halo are glow sprites, drawn afresh each frame in one draw call.
import * as THREE from 'three';
import { PALETTE } from '../../core/art.js';
const DOTS = 160, AWAY = { x: 1e4, y: 0, z: 1e4 };
export function createMarks(game) {
  const quad = new THREE.InstancedBufferGeometry(); quad.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3)); quad.setIndex([0, 1, 2, 0, 2, 3]);
  const dp = new Float32Array(DOTS * 4), dc = new Float32Array(DOTS * 4), ap = new THREE.InstancedBufferAttribute(dp, 4).setUsage(THREE.DynamicDrawUsage), ac = new THREE.InstancedBufferAttribute(dc, 4).setUsage(THREE.DynamicDrawUsage); quad.setAttribute('aP', ap); quad.setAttribute('aC', ac); quad.instanceCount = 0;
  const mat = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true, // alpha stays 0: pure light, and the frame's own alpha is left alone
    vertexShader: 'attribute vec4 aP, aC; varying vec2 vQ; varying vec4 vC; varying float vS; void main(){ vQ = position.xy; vC = aC; vS = aP.w; vec4 mv = viewMatrix * vec4(aP.xyz, 1.); mv.xyz += normalize(-mv.xyz) * min(.25 + aP.w * .85, length(mv.xyz) * .6); float size = aC.a > .5 ? min(aP.w, length(mv.xyz) * .085) : aP.w; vC.rgb *= aC.a > .5 ? 1. : smoothstep(aP.w * .5, aP.w * 1.6, length(mv.xyz)); mv.xy += position.xy * size; gl_Position = projectionMatrix * mv; }',
    fragmentShader: `varying vec2 vQ; varying vec4 vC; varying float vS; void main(){ float r = length(vQ), f = max(0., 1. - r); float g = vC.a > .5 ? (pow(max(0., 1. - abs(vQ.x)), 2.5) * smoothstep(.045, 0., abs(vQ.y)) + pow(max(0., 1. - abs(vQ.y)), 2.5) * smoothstep(.045, 0., abs(vQ.x))) * 1.5 + pow(f, 9.) * 2.2 : vC.a > .2 ? pow(f, 2.4) * smoothstep(.35, 1.15, r * vS) * .75 : pow(f, 3.) * .5 + smoothstep(.2, .04, r) * .6; if (g < .003) discard; gl_FragColor = vec4(vC.rgb * g, 0.);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
      }` });
  const dots = new THREE.Mesh(quad, mat); dots.frustumCulled = false; dots.renderOrder = 21; dots.name = 'enemy-glows'; let nd = 0;
  const flashes = Array.from({ length: 10 }, () => ({ t: 1, life: 0.3, size: 1, p: new THREE.Vector3(), of: null })), at = { x: 0, y: 0, z: 0 };
  const A = new THREE.Vector3(), B = new THREE.Vector3(), edge = (out, x, z, s, c, l, d, y) => { out.set(x + c * l + s * d, 0, z - s * l + c * d); out.y = Math.max(game.world.heightAt(out.x, out.z), y) + 0.12; };
  // shape: disc, lane (length r, half width w), cone (length r, half angle w), wave (spreads to r). sec is the time until it hits. Returns a handle for cancel().
  function mark(shape, x, z, r, sec, o = {}) {
    const fx = game.combat.fx, slots = [], y = (game.world.waterLevel ?? -99) + 0.03, s = Math.sin(o.yaw || 0), c = Math.cos(o.yaw || 0), put = (d, rad, wait = 0, from) => { at.x = x + s * d; at.z = z + c * d; slots.push(fx.ring(at, { kind: 'warn', color: 'danger', radius: rad, from: from ?? rad * 0.94, life: sec - wait, delay: wait, y })); };
    if (!fx) return null; if (shape === 'disc') put(0, r); else if (shape === 'wave') put(0, r, 0, 0.2);
    else if (shape === 'lane') { // two clear edges, with small rings running down the middle to show which way it comes
      for (const side of [-1, 1]) for (let d = 0; d < r; d += 8) { const e = Math.min(r, d + 8); edge(A, x, z, s, c, side * o.w, d, y); edge(B, x, z, s, c, side * o.w, e, y); fx.beam(A, B, { color: 'danger', width: o.thin ? 0.16 : 0.26, jitter: 0, life: sec * 1.25, gain: 1.1 }); }
      for (let d = 2.5; d < r - 1; d += 5) put(d, o.w * 0.42, (d / r) * sec * 0.5);
    } else for (let d = 2; d < r;) { const rad = Math.max(0.7, d * Math.tan(o.w)); put(d, rad, (d / r) * sec * 0.45); d += rad * 2.4; }
    return slots;
  }
  // The ground a blow will cross, drawn in white: block it or leave. half is half its angle.
  function fan(x, z, r, yaw, half, sec) {
    const fx = game.combat.fx, y = (game.world.waterLevel ?? -99) + 0.03, n = Math.max(6, Math.round(half * r * 1.7)); if (!fx) return; const o = { color: 'parry', width: 0.24, jitter: 0, life: sec * 1.15, gain: 1 };
    for (let i = 0; i < n; i++) { const a = yaw - half + 2 * half * i / n, b = yaw - half + 2 * half * (i + 1) / n; edge(A, x, z, Math.sin(a), Math.cos(a), 0, r, y); edge(B, x, z, Math.sin(b), Math.cos(b), 0, r, y); fx.beam(A, B, o); }
    // Two fainter arcs nearer in: whoever stands inside the blow has its edge behind them, and must still see white ahead.
    if (r > 4) for (const f of [0.42, 0.7]) { const m = Math.max(5, Math.round(n * f)); for (let i = 0; i < m; i++) { const a = yaw - half + 2 * half * i / m, b = yaw - half + 2 * half * (i + 1) / m; edge(A, x, z, Math.sin(a), Math.cos(a), 0, r * f, y); edge(B, x, z, Math.sin(b), Math.cos(b), 0, r * f, y); fx.beam(A, B, { ...o, width: 0.13, gain: 0.55 }); } }
    for (const a of [yaw - half, yaw + half]) { edge(A, x, z, Math.sin(a), Math.cos(a), 0, r * 0.3, y); edge(B, x, z, Math.sin(a), Math.cos(a), 0, r, y); fx.beam(A, B, { ...o, width: 0.16, gain: 0.7 }); }
  }
  // A white ring that stays under someone until the blow comes.
  function under(p, r, sec) { const fx = game.combat.fx, i = fx.ring(p.pos, { kind: 'warn', color: 'parry', radius: r, from: r * 0.94, life: sec }); return () => fx.move(i, p.pos); }
  function cancel(slots) { if (slots) for (const i of slots) game.combat.fx?.move(i, AWAY); }
  // star: 0 a glow, 1 a warning star, 0.4 a halo that leaves its middle dark.
  function dot(p, size, c, gain = 1, star = 0) { if (nd >= DOTS) return; const i = nd++ * 4; dp[i] = p.x; dp[i + 1] = p.y; dp[i + 2] = p.z; dp[i + 3] = size; dc[i] = c.r * gain; dc[i + 1] = c.g * gain; dc[i + 2] = c.b * gain; dc[i + 3] = star; }
  // A star never fills more than about a twelfth of the view, however close the enemy is.
  // follow(out) may move the star with the weapon it warns about.
  function flash(p, size = 1, follow = null, life = 0.35) { const f = flashes.find((q) => q.t >= q.life) || flashes[0]; f.t = 0; f.size = size; f.life = life; f.of = follow; f.p.copy(p); }
  return { mark, fan, under, cancel, dot, flash, meshes: [dots], begin() { nd = 0; },
    end(dt) { for (const f of flashes) if (f.t < f.life) { f.t += dt; const k = f.t / f.life; f.of?.(f.p); dot(f.p, f.size * (0.95 - k * 0.45) * Math.min(1, f.t / 0.05), PALETTE.parry, 1.7 * (1 - k * k), 1); }
      quad.instanceCount = nd; if (nd) { ap.clearUpdateRanges(); ap.addUpdateRange(0, nd * 4); ap.needsUpdate = true; ac.clearUpdateRanges(); ac.addUpdateRange(0, nd * 4); ac.needsUpdate = true; } dots.visible = nd > 0; },
    clear() { for (const f of flashes) f.t = f.life; nd = 0; quad.instanceCount = 0; } };
}
