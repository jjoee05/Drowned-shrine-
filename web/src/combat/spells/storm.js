// Stormbinder: hits the many, and is never where you left them.
import * as THREE from 'three';
import { GLOW, MAGIC } from '../../core/art.js';
import { tint } from '../colors.js';
import { flat, yawTo } from '../util.js';
const A = new THREE.Vector3(), B = new THREE.Vector3(), COLOR = 'stormbinder';
// A ragged rent in the sky: white-hot lips, and somewhere darker behind it.
const TEAR = new THREE.PlaneGeometry(17, 9);
const tearMat = () => new THREE.ShaderMaterial({ uniforms: { uTime: { value: 0 }, uOpen: { value: 0 }, uFlash: { value: 0 }, uEdge: { value: MAGIC.stormbinder.edge }, uDark: { value: MAGIC.stormbinder.dark } }, side: THREE.DoubleSide, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, premultipliedAlpha: true,
  vertexShader: 'varying vec2 vUv; void main(){ vUv = uv * 2.0 - 1.0; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); }',
  fragmentShader: `varying vec2 vUv; uniform float uTime, uOpen, uFlash; uniform vec3 uEdge, uDark; float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5); } float ns(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
    void main(){ float x = vUv.x, line = (ns(vec2(x * 3.0, 1.0)) - 0.5) * 0.55 + (ns(vec2(x * 11.0, 4.0)) - 0.5) * 0.2, span = max(0.0, 1.0 - pow(abs(x) / max(0.02, uOpen), 2.2)), wide = span * uOpen * (0.1 + 0.3 * ns(vec2(x * 5.0, 9.0))) , d = abs(vUv.y - line) - wide;
      float inside = smoothstep(0.012, -0.012, d) * step(0.001, span), lip = exp(-abs(d) * 26.0) * smoothstep(0.0, 0.12, span), glow = exp(-max(d, 0.0) * 5.5) * smoothstep(0.0, 0.3, span) * smoothstep(1.0, 0.6, abs(vUv.y)) * smoothstep(1.0, 0.8, abs(x));
      vec2 q = vec2(x * 3.0, vUv.y * 5.0); float swirl = ns(q + vec2(uTime * 0.6, -uTime * 0.3) + ns(q * 1.7) * 1.5), stars = pow(h(floor(vUv * vec2(90.0, 50.0))), 60.0) * (0.6 + 0.4 * sin(uTime * 9.0 + x * 80.0));
      vec3 deep = uDark * (0.12 + 0.5 * swirl * swirl) + vec3(stars) * 1.6 + uEdge * uFlash * swirl * 0.9; vec3 c = deep * inside + (mix(uEdge, vec3(1.0), 0.7) * lip * 2.2 + uEdge * glow * (0.38 + uFlash * 0.7)); float a = max(inside, max(lip * 0.8, glow * 0.45)); if (a < 0.004) discard; gl_FragColor = vec4(c, a);
      #include <tonemapping_fragment>
      #include <colorspace_fragment>
    }` });
export const storm = (S) => {
  S.tears = tearMat;
  const { game, fx, status, strike, actors, time } = S;
  const mid = (e, out) => out.set(e.pos.x, e.pos.y + e.height * 0.6, e.pos.z);
  function bolt(e, p, dmg, from = 12) { mid(e, B); A.set(B.x + (Math.random() - 0.5) * 3, B.y + from, B.z + (Math.random() - 0.5) * 3); fx.beam(A, B, { color: COLOR, width: 0.34, jitter: 0.8, branches: 4, life: 0.28, gain: 2.2 }); fx.burst('storm', B, { count: 1.4 }); fx.ring(e.pos, { color: COLOR, radius: 2.2, life: 0.35 }); fx.ring(e.pos, { kind: 'scorch', color: COLOR, radius: 1.2, life: 4 }); strike(e, p, dmg, 'storm', { knock: 1, weight: 1.4 }); }
  function rodMesh() { const g = new THREE.Group(), iron = game.render.material('brass'), glow = game.render.glow(tint(COLOR), GLOW.magic); const shaft = new THREE.Mesh(new THREE.CylinderGeometry(0.035, 0.05, 2.1, 7), iron); shaft.position.y = 0.95; g.add(shaft);
    for (const y of [0.7, 1.15, 1.6]) { const r = new THREE.Mesh(new THREE.TorusGeometry(0.1, 0.022, 6, 14).rotateX(Math.PI / 2), glow); r.position.y = y; g.add(r); } const t = new THREE.Mesh(new THREE.ConeGeometry(0.085, 0.42, 5), glow); t.position.y = 2.15; g.add(t); g.traverse((o) => (o.castShadow = o.isMesh)); game.scene.add(g); return g; }
  // Stands a rod where it lands. back: the return point of There and Back.
  function plant(p, spot, from, life, back) {
    const mesh = rodMesh(), trail = fx.trail(mesh, { color: COLOR, width: 0.16, life: 0.25, lift: 1 }), yaw = p.yaw; let t = back ? 0.3 : 0, next = 0, down = false;
    p.rod = actors.add({ spot, life, back, update(dt) {
        t += dt; this.life -= dt; const k = Math.min(1, t / 0.3); mesh.position.lerpVectors(from, spot, k); mesh.position.y += Math.sin(k * Math.PI) * 2.2; mesh.rotation.set(down ? 0.1 : (1 - k) * 2.2, yaw, 0);
        if (k >= 1 && !down) { down = true; trail.stop(); fx.ring(spot, { color: COLOR, radius: 2, life: 0.4 }); fx.burst('dust', spot); fx.ring(spot, { kind: 'glyph', color: COLOR, radius: 1.4, life: life - 0.4, gain: 0.8 }); }
        if (down && !back && (next -= dt) <= 0) { next = 1.1; const e = game.entities.nearest(spot, 5, 'enemy'); if (e) { A.copy(spot).y += 2.2; mid(e, B); fx.beam(A, B, { color: COLOR, jitter: 0.4, width: 0.1 }); strike(e, p, 5, 'storm', { knock: 0, weight: 0.4 }); } }
        return this.life <= 0; }, dispose() { trail.stop(); game.scene.remove(mesh); mesh.traverse((o) => o.geometry?.dispose()); if (p.rod === this) p.rod = null; } });
  }
  return {
    spell1: { name: 'Chain', cost: 28, at: 0.2, end: 0.46, range: 13, cast(p, yaw, first) { S.combo.prism(p, yaw);
      S.hand(p, A); let from = A.clone(), dmg = 24, last = null; const seen = new Set(); let e = first, count = 0;
      if (!e) { B.set(p.pos.x + Math.sin(yaw) * 9, p.pos.y + 1, p.pos.z + Math.cos(yaw) * 9); fx.beam(from, B, { color: COLOR, jitter: 0.5, branches: 3, width: 0.16 }); return; }
      for (let i = 0; e && i < 6 + p.mod('jumps', 0); i++) { // each jump is a beat later, so you can watch it travel
        count = i; const to = mid(e, new THREE.Vector3()), foe = e, a = from, d = dmg, wet = status.wet(e); seen.add(e);
        time.after(i * 0.07, () => { fx.beam(a, to, { color: COLOR, width: wet ? 0.28 : 0.2, jitter: 0.55, branches: wet ? 4 : 2, life: 0.32, gain: 2 }); fx.burst('storm', to); if (foe.alive) strike(foe, p, d * (wet ? 1.35 : 1), 'storm', { knock: 1.5, weight: 1.2 }); if (p.has('charge')) status.of(foe).charge = 7; S.combo.chain(p, foe, d, a, to); if (wet) fx.ring(foe.pos, { color: COLOR, radius: 2.4, life: 0.4 }); });
        from = to; dmg *= 0.86; last = e; e = null; let best = wet ? 9.5 : 5.5; if (i >= 3 + p.mod('jumps', 0) && !wet) break; for (const q of game.entities.near(last.pos, best, 'enemy')) { const l = flat(q.pos, last.pos); if (!seen.has(q) && l < best) { best = l; e = q; } }
      }
      if (p.has('back')) { const foe = first, a = from; time.after((count + 1) * 0.07 + 0.08, () => { const to = mid(foe, new THREE.Vector3()); fx.beam(a, to, { color: COLOR, width: 0.34, jitter: 0.7, branches: 4, life: 0.36, gain: 2.2 }); fx.burst('storm', to, { count: 1.8 }); if (foe.alive) strike(foe, p, 26, 'storm', { knock: 3, weight: 1.8 }); }); }
    } },
    spell2: { name: 'Anchor', cost: 22, at: 0.16, end: 0.36, range: 12, single: true, free: (p) => !!p.rod, cast(p, yaw, target) {
      if (p.rod) { const r = p.rod, was = p.pos.clone(); was.y += 1; fx.burst('storm', was, { count: 2 }); p.pos.copy(r.spot); p.vel.set(0, 0, 0); p.grounded = true; p.invuln = Math.max(p.invuln, 0.3); mid({ pos: p.pos, height: 1.8 }, B); fx.beam(was, B, { color: COLOR, width: 0.42, jitter: 0.5, branches: 5, life: 0.35, gain: 2.4 }); fx.burst('storm', B, { count: 2.5 }); fx.ring(p.pos, { color: COLOR, radius: 4, life: 0.5, gain: 1.6 }); game.cameras.shake(p.index, 0.4); game.input.rumble(p.index, 0.7, 140);
        for (const e of game.entities.near(p.pos, 3.6, 'enemy')) { strike(e, p, 26 * p.mod('blink'), 'storm', { knock: 7, weight: 2, tag: 'blink' }); e.stagger = Math.max(e.stagger || 0, e.isBoss ? 0.15 : 0.8); } r.life = 0; if (p.has('pass')) { const dx = p.pos.x - was.x, dz = p.pos.z - was.z, L2 = dx * dx + dz * dz || 1; for (const e of game.entities.near(p.pos, Math.sqrt(L2) + 2, 'enemy')) { const k = Math.max(0, Math.min(1, ((e.pos.x - was.x) * dx + (e.pos.z - was.z) * dz) / L2)); if (Math.hypot(e.pos.x - was.x - dx * k, e.pos.z - was.z - dz * k) < e.radius + 1.3) strike(e, p, 22 * p.mod('blink'), 'storm', { knock: 4, weight: 1.5, tag: 'blink' }); } }
        if (p.has('twinrod') && !r.back) { p.rod = null; was.y = game.world.heightAt(was.x, was.z); plant(p, was.clone(), was.clone(), 3.5, true); } return; }
      const d = target ? Math.min(12, flat(p.pos, target.pos) - 1.6) : 9, spot = new THREE.Vector3(p.pos.x + Math.sin(yaw) * d, 0, p.pos.z + Math.cos(yaw) * d); game.world.collide(spot, 0.6); spot.y = game.world.heightAt(spot.x, spot.z); plant(p, spot, S.hand(p, new THREE.Vector3()), 10, false);
    } },
    ultimate: { name: 'Sky Wound', at: 0.45, end: 0.9, range: 24, cast(p, yaw, target) {
      const at = target ? target.pos.clone() : S.ahead(p, yaw, 8), long = 8 * p.mod('ultTime'); let e = target, left = long, next = 0.5, puff = 0, shut = false; const slot = fx.ring(at, { kind: 'glyph', color: COLOR, radius: 5, life: long, gain: 0.8 });
      const mat = tearMat(), wound = new THREE.Mesh(TEAR, mat), sky = new THREE.Vector3(at.x, at.y + 9.5, at.z); wound.frustumCulled = false; wound.renderOrder = 14; game.scene.add(wound); S.stage.cue('skytear', at, p); let age = 0; for (let i = 0; i < 6; i++) { const a = i * 1.047; A.set(sky.x + Math.cos(a) * 6, sky.y + 1, sky.z + Math.sin(a) * 6); fx.beam(sky, A, { color: COLOR, width: 0.3, jitter: 0.9, branches: 3, life: 0.6, gain: 2 }); }
      actors.add({ update(dt) { left -= dt; age += dt; if (!e?.alive) e = game.entities.nearest(at, 14, 'enemy'); if (e) { const k = 1 - Math.exp(-2.4 * dt); at.x += (e.pos.x - at.x) * k; at.z += (e.pos.z - at.z) * k; } at.y = game.world.heightAt(at.x, at.z); fx.move(slot, at); sky.set(at.x, at.y + 9.5, at.z);
        wound.position.copy(sky); wound.lookAt(p.pos.x, sky.y - 7, p.pos.z); mat.uniforms.uTime.value = game.time; mat.uniforms.uOpen.value = Math.min(1, age * 2.6) * Math.min(1, Math.max(0, left * 2.2 + 0.25)); mat.uniforms.uFlash.value = Math.max(0, mat.uniforms.uFlash.value - dt * 5);
        if ((puff -= dt) <= 0) { puff = 0.2; const a = age * 1.6 + Math.random(); B.set(sky.x + Math.cos(a) * 5.5, sky.y - 0.5, sky.z + Math.sin(a) * 5.5); fx.burst('cloud', B, { scale: 1.1, count: 0.7 }); }
        if ((next -= dt) <= 0 && left > 0.6) { next = 0.42; mat.uniforms.uFlash.value = 1; const near = game.entities.near(at, 6, 'enemy'), foe = near[Math.floor(Math.random() * near.length)]; if (foe) { bolt(foe, p, status.wet(foe) ? 21 : 15, 8.5); game.players.forEach((q) => game.cameras.shake(q.index, 0.14)); } else { A.copy(sky); B.set(at.x + (Math.random() - 0.5) * 9, 0, at.z + (Math.random() - 0.5) * 9); B.y = game.world.heightAt(B.x, B.z); fx.beam(A, B, { color: COLOR, width: 0.25, jitter: 0.8, branches: 3 }); fx.burst('storm', B); } }
        if (left < 0.42 && !shut) { shut = true; mat.uniforms.uFlash.value = 2; S.stage.cue('skyfall', at, p); time.slow(0.2, 0.3); // everything it has left, at once
          for (let i = 0; i < 5; i++) { const a = i * 1.257; A.set(sky.x + Math.cos(a) * 1.6, sky.y, sky.z + Math.sin(a) * 1.6); B.set(at.x + Math.cos(a) * 0.7, at.y + 0.2, at.z + Math.sin(a) * 0.7); fx.beam(A, B, { color: COLOR, width: 0.55, jitter: 0.6, branches: 3, life: 0.5, gain: 2.4 }); } fx.burst('heavy', at, { color: COLOR, scale: 2 }); fx.burst('storm', at, { count: 4, scale: 1.6 }); fx.ring(at, { color: COLOR, radius: 9, life: 0.7, gain: 2, width: 0.4 }); fx.ring(at, { kind: 'scorch', color: COLOR, radius: 4, life: 9 }); fx.light(at, { color: COLOR, radius: 16, life: 0.8, gain: 0.7 }); game.players.forEach((q) => { game.cameras.shake(q.index, 0.8); game.input.rumble(q.index, 1, 350); });
          for (const f of game.entities.near(at, 5.5, 'enemy')) { strike(f, p, 40, 'storm', { knock: 8, weight: 2.8 }); S.arts.guard(f, 24); } if (p.has('pillars')) { let n = 0; for (const f of game.entities.near(at, 20, 'enemy')) time.after(0.05 + n++ * 0.05, () => f.alive && bolt(f, p, 34, 9)); } }
        return left <= 0; }, dispose() { game.scene.remove(wound); mat.dispose(); } });
    } },
  };
};
