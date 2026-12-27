// Tidecaller: decides where everybody stands.
import * as THREE from 'three';
import { PALETTE, MAGIC, fbm, noise, rng } from '../../core/art.js';
import { crystal } from '../materials.js';
import { clamp, flat } from '../util.js';
const COLOR = 'tidecaller', P = new THREE.Vector3(), Q = new THREE.Vector3();
export const tide = (S) => {
  const { game, fx, status, strike, actors, projectiles, floors } = S;
  // A breaking wave: x across, a climbable slope behind it, a curl at the front. Height at (x, z) is shared by the mesh and the floor.
  const W = 3.6, BACK = -3.2, FRONT = 1.5, TOP = 2.7, side = (x) => 1 - Math.min(1, Math.abs(x) / W) ** 4, lift = (x, z) => { const t = clamp((z - BACK) / (FRONT - BACK), 0, 1); return TOP * t ** 1.35 * (1.7 - 0.7 * t) * side(x) * (0.94 + 0.06 * Math.sin(x * 2.3)); };
  // Ice you would believe: broad facets, foam frozen along the lip, icicles hanging off the curl.
  function waveGeo() {
    const cols = 22, rows = 22, v = [], c = [], idx = [], deep = PALETTE.waterDeep.clone().lerp(PALETTE.water, 0.6), mid = MAGIC.tidecaller.edge.clone().lerp(PALETTE.water, 0.25), foam = PALETTE.foam, k = new THREE.Color(), r = rng(7);
    const tone = (h, f, x, s) => { k.copy(deep).lerp(mid, clamp(0.1 + h * 0.95 + (fbm(x * 0.9 + 5, s * 5, { octaves: 3 }) - 0.5) * 0.9, 0, 1)).lerp(foam, clamp(f, 0, 1)); c.push(k.r, k.g, k.b); };
    for (let j = 0; j <= rows; j++) for (let i = 0; i <= cols; i++) {
      const u = i / cols * 2 - 1, s = j / rows, x = u * W + (j && j < rows && i && i < cols ? (r() - 0.5) * 0.3 : 0), e = side(x); let z, y, f;
      if (s < 0.6) { z = BACK + s / 0.6 * (FRONT - BACK); y = lift(x, z); f = (s / 0.6 - 0.72) * 2.6 + (fbm(x * 1.6, s * 9, { octaves: 3 }) - 0.5) * 1.6; }
      else { const t = (s - 0.6) / 0.4, h = lift(x, FRONT); z = FRONT + (Math.sin(Math.min(1, t * 2.6) * 1.57) * 1.15 - Math.max(0, t - 0.3) * 1.55) * e; y = h * (1 + 0.1 * Math.sin(Math.min(1, t * 3) * 3.14)) * (1 - Math.max(0, t - 0.1) / 0.9); f = t < 0.32 ? 1.1 - t : 0.1; }
      const n = (noise(x * 1.7 + 9, s * 8, 3) - 0.5) * 0.34 * e; v.push(x + n * 0.4, y + n * (s < 0.6 ? 0.45 : 1) - 0.12 * (1 - e), z + n * 0.7); tone(y / TOP, f, x, s);
    }
    for (let j = 0; j < rows; j++) for (let i = 0; i < cols; i++) { const a = j * (cols + 1) + i, b = a + cols + 1; if ((i + j) % 2) idx.push(a, b, a + 1, a + 1, b, b + 1); else idx.push(a, b, b + 1, a, b + 1, a + 1); }
    for (let i = 0; i < 26; i++) { // icicles
      const x = (r() * 2 - 1) * W * 0.86, h = lift(x, FRONT), len = (0.35 + r() * 0.75) * side(x), w = 0.05 + r() * 0.06, z = FRONT + (0.75 + r() * 0.35) * side(x), at = v.length / 3; for (let q = 0; q < 5; q++) { const a = q / 5 * 6.283; v.push(x + Math.cos(a) * w, h * 0.99, z + Math.sin(a) * w); tone(1, 0.8, x, 1); } v.push(x + 0.04, h - len, z + 0.06); tone(0.8, 0.3, x, 1); for (let q = 0; q < 5; q++) idx.push(at + q, at + (q + 1) % 5, at + 5); }
    for (let i = 0; i < 15; i++) { // the crest froze mid-throw: blades of ice raked forward, tallest in the middle
      const x = ((i + 0.5) / 15 * 2 - 1) * W * 0.88 + (r() - 0.5) * 0.35, h = lift(x, FRONT) - 0.42, big = (i % 4 === 1 ? 1.3 : 0.6) * (0.7 + r() * 0.6) * (0.35 + 0.65 * side(x)), w = 0.16 + big * 0.2, z = FRONT - 0.35 + r() * 0.7, lean = 1 + r() * 0.7, tw = r() * 6, at = v.length / 3;
      for (let q = 0; q < 5; q++) { const a = q / 5 * 6.283 + tw; v.push(x + Math.cos(a) * w, h, z + Math.sin(a) * w); tone(0.7, 0.05, x, 1); } for (let q = 0; q < 5; q++) { const a = q / 5 * 6.283 + tw; v.push(x + Math.cos(a) * w * 0.72 + x * 0.03 * big, h + 0.2 + big * 0.42, z + Math.sin(a) * w * 0.72 + lean * big * 0.45); tone(1, 0.35, x, 1); } v.push(x + x * 0.07 * big, h + 0.2 + big * 0.7, z + lean * big); tone(1, 1, x, 1);
      for (let q = 0; q < 5; q++) { const n = (q + 1) % 5; idx.push(at + q, at + n, at + 5 + q, at + n, at + 5 + n, at + 5 + q, at + 5 + q, at + 5 + n, at + 10); } }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.setIndex(idx); const f = g.toNonIndexed(); g.dispose(); f.computeVertexNormals(); return f;
  }
  const geo = {}; const getWave = () => (geo.wave ||= waveGeo());
  const waterUniforms = () => ({ uTime: { value: 0 }, uK: { value: 0 }, uDeep: { value: PALETTE.waterDeep }, uTop: { value: PALETTE.water.clone().lerp(MAGIC.tidecaller.edge, 0.4) }, uEdge: { value: MAGIC.tidecaller.edge }, uFoam: { value: PALETTE.foam } });
  const waterMat = (u) => new THREE.ShaderMaterial({ uniforms: u, transparent: true, depthWrite: false, side: THREE.DoubleSide, vertexShader: 'varying vec3 vP, vW; uniform float uTime; void main(){ vP = position; vec3 p = position; p.y += (sin(p.x * 0.8 + uTime * 1.7) + sin(p.z * 1.1 - uTime * 1.3)) * 0.06; vec4 w = modelMatrix * vec4(p, 1.0); vW = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }', fragmentShader: `varying vec3 vP, vW; uniform float uTime, uK; uniform vec3 uDeep, uTop, uEdge, uFoam; float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5); } float ns(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
        void main(){ float r = length(vP.xz) / 17.0; vec2 q = vP.xz * 0.55; float a = ns(q + uTime * 0.35), b = ns(q * 1.9 - uTime * 0.4 + a * 1.5), line = pow(1.0 - abs(a - b), 16.0) * smoothstep(0.35, 0.7, ns(q * 0.4)); vec3 n = normalize(vec3(a - 0.5, 1.6, b - 0.5)), v = normalize(cameraPosition - vW); float fr = pow(1.0 - max(0.0, dot(n, v)), 3.0); float edge = smoothstep(0.86, 0.98, r + (b - 0.5) * 0.08); vec3 col = mix(uDeep, uTop, clamp(0.25 + fr * 1.1 + (a - 0.5) * 0.16, 0.0, 1.0)) + uFoam * pow(max(0.0, dot(reflect(-v, normalize(vec3(a - 0.5, 1.1, b - 0.5))), normalize(vec3(0.5, 0.55, 0.35)))), 40.0) * 0.7 + line * uEdge * 0.5 + edge * uFoam * 0.7; gl_FragColor = vec4(col, (0.7 + fr * 0.2 + line * 0.15 + edge * 0.2) * uK * smoothstep(1.0, 0.975, r));
        #include <tonemapping_fragment>
        #include <colorspace_fragment>
        }` });
  S.waters = () => waterMat(waterUniforms());
  S.waveMesh = () => getWave();
  return {
    spell1: { name: 'Undertow', cost: 30, at: 0.24, end: 0.5, range: 13, cast(p, yaw, target) {
      const c = target ? target.pos.clone() : S.ahead(p, yaw, 6), R = 7.5 * p.mod('reach'); let left = 0.95, tick = 0; fx.ring(c, { color: COLOR, from: R, radius: 0.4, life: 0.6, gain: 1.4 }); fx.ring(c, { kind: 'puddle', color: 'water', add: 0.15, radius: 4, life: 6 }); fx.ring(c, { kind: 'glyph', color: COLOR, radius: R * 0.55, life: 1.1, gain: 0.7 });
      actors.add({ update(dt) { left -= dt; for (const e of game.entities.near(c, R, 'enemy')) { status.soak(e, 7 * p.mod('soak')); const d = flat(e.pos, c); if (d > 1.1) { const k = Math.min(d - 1, 11 * dt) / d, w = 2.4 * dt / d; status.shove(e, (c.x - e.pos.x) * k - (c.z - e.pos.z) * w, (c.z - e.pos.z) * k + (c.x - e.pos.x) * w); } e.stagger = Math.max(e.stagger || 0, e.isBoss ? 0 : 0.12); }
        if ((tick -= dt) <= 0) { tick = 0.06; for (let i = 0; i < 2; i++) { const a = Math.random() * 6.283, r = R * (0.35 + 0.6 * left); P.set(c.x + Math.cos(a) * r, 0, c.z + Math.sin(a) * r); P.y = game.world.heightAt(P.x, P.z) + 0.2; Q.set(c.x - P.x - (c.z - P.z) * 0.7, 0.6, c.z - P.z + (c.x - P.x) * 0.7).normalize(); fx.burst('tide', P, { count: 0.35, dir: Q.multiplyScalar(2.2) }); } }
        if (left > 0) return false; P.copy(c).y += 0.6; fx.burst('tide', P, { count: 3.5, scale: 1.5 }); fx.ring(c, { color: COLOR, radius: 4, life: 0.45, gain: 1.6 }); for (const e of game.entities.near(c, 3.4, 'enemy')) strike(e, p, 26 * p.mod('undertow'), 'tide', { knock: 0, weight: 1.6, burst: 'tide' }); S.combo.hunt(p, c); return true; } });
    } },
    spell2: { name: 'Frozen Wave', cost: 32, at: 0.26, end: 0.55, single: true, cast(p, yaw) {
      const o = S.ahead(p, yaw, 4.1), s = Math.sin(yaw), c = Math.cos(yaw), mat = crystal({ color: 'parry', rim: 'tidecaller', opacity: 0.93, vertexColors: true, roughness: 0.16, rimPower: 0.45 }), m = new THREE.Mesh(getWave(), mat); m.castShadow = true; m.position.copy(o); m.rotation.y = yaw; m.scale.y = 0.01; game.scene.add(m); let left = 9 * p.mod('wave'), age = 0, k = 0, gone = false;
      const local = (x, z) => { const dx = x - o.x, dz = z - o.z; Q.set(dx * c - dz * s, 0, dx * s + dz * c); return Q; };
      const wave = { floor(x, z) { local(x, z); if (Math.abs(Q.x) > W * 0.94 || Q.z < BACK || Q.z > FRONT + 0.5) return null; return o.y + lift(Q.x, Math.min(Q.z, FRONT)) * k; },
        push(e) { local(e.pos.x, e.pos.z); const lx = Q.x, lz = Q.z; if (Math.abs(lx) > W * 0.94 || lz < BACK || lz > FRONT + 0.7) return; const f = o.y + lift(lx, Math.min(lz, FRONT)) * k; if (e.kind === 'player' && e.pos.y >= f - 0.7) return; if (f - e.pos.y < 0.5) return; const out = lz > (BACK + FRONT) / 2 ? FRONT + 0.75 - lz : Math.sign(lx || 1) * 0; const ox = lz > (BACK + FRONT) / 2 ? 0 : Math.sign(lx || 1) * (W * 0.95 - Math.abs(lx)); const dx = ox * c + out * s, dz = -ox * s + out * c; if (e.kind === 'player') { e.pos.x += dx; e.pos.z += dz; } else status.shove(e, dx, dz); } };
      const shield = { owner: p, block(a, b, q) { if (q.team === 'player') return null; const f = wave.floor(b.x, b.z); if (f == null || b.y > f + 0.1) return null; fx.burst('glass', b, { color: 'foam', count: 0.5 }); return 'stop'; } }; floors.add(wave); projectiles.shields.add(shield); const thing = S.things.add({ kind: 'wave', owner: p, pos: o, yaw, broken: false });
      for (const e of game.entities.near(o, 4.5, 'enemy')) { strike(e, p, 18, 'tide', { knock: 5, weight: 1.8, burst: 'tide' }); status.soak(e, 5); } game.cameras.shake(p.index, 0.35); fx.ring(o, { kind: 'puddle', color: 'water', add: 0.15, radius: 5.5, life: 9 });
      for (let i = 0; i < 6; i++) { const x = (i / 5 - 0.5) * 6; P.set(o.x + c * x + s * FRONT, o.y + 1.6, o.z - s * x + c * FRONT); fx.burst('tide', P, { count: 0.9 }); }
      actors.add({ update(dt) { left -= dt; age += dt; k = clamp(age / 0.32, 0, 1); k = 1 - (1 - k) ** 2; m.scale.y = Math.max(0.01, k); for (const e of game.enemies.live) if (e.alive && !e.isBoss) wave.push(e); mat.crystal.uPow.value = left < 1 ? 0.5 + Math.abs(Math.sin(left * 14)) * 1.5 : 0.45; if (thing.broken) left = 0; return left <= 0; }, dispose() { if (gone) return; gone = true; floors.delete(wave); S.things.delete(thing); projectiles.shields.delete(shield); for (let i = 0; i < 6; i++) { const x = (i / 5 - 0.5) * 6; P.set(o.x + c * x + s * 0.6, o.y + 1.3, o.z - s * x + c * 0.6); fx.burst('glass', P, { color: 'foam', count: 1.2, scale: 1.3 }); } game.scene.remove(m); mat.dispose(); } });
    } },
    ultimate: { name: 'Drown', at: 0.5, end: 1, cast(p) {
      const c = p.pos.clone(), R = 17, u = waterUniforms(); const mat = waterMat(u);
      const g = new THREE.CircleGeometry(R, 72).rotateX(-Math.PI / 2), m = new THREE.Mesh(g, mat); game.scene.add(m); let left = 9 * p.mod('ultTime'), age = 0, tick = 0; fx.ring(c, { color: COLOR, radius: R, life: 1.1, gain: 1.6, width: 0.3 }); fx.burst('tide', P.copy(c).setY(c.y + 1), { count: 5, scale: 2 }); game.players.forEach((q) => game.cameras.shake(q.index, 0.5));
      for (const e of game.entities.near(c, R, 'enemy')) strike(e, p, 30, 'tide', { knock: 6, weight: 2.4, burst: 'tide' });
      actors.add({ update(dt) { left -= dt; age += dt; const k = clamp(Math.min(age * 1.4, left * 1.2), 0, 1); u.uTime.value = game.time; u.uK.value = k; m.position.set(c.x, c.y - 0.5 + 1.15 * k, c.z); for (const e of game.entities.near(c, R, 'enemy')) { status.soak(e, 3); status.slow(e, 0.4, 0.3); }
        if ((tick -= dt) <= 0) { tick = 0.5; for (const e of game.entities.near(c, R, 'enemy')) strike(e, p, 5, 'tide', { knock: 0, weight: 0, quiet: true }); for (const q of game.players) if (!q.downed && flat(q.pos, c) < R && Math.hypot(q.vel.x, q.vel.z) > 2) fx.burst('tide', P.copy(q.pos).setY(c.y + 0.6), { count: 0.6 }); } return left <= 0; }, dispose() { game.scene.remove(m); g.dispose(); mat.dispose(); } });
    } },
  };
};
