// Memory stones: a broken circle of old stone with a small light in it. A stone for two is two halves facing each other.
// Near one, press Interact and what happened there stands up again in light. All stones of a place are one draw call; a playing memory adds two.
import * as THREE from 'three';
import { toCreasedNormals, mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { PALETTE as P, noise, damp, ease } from '../core/art.js';
import { STONES } from './data.js';
import { buildScene, ghostMaterials } from './figures.js';
const T = new THREE.Vector3(), SEE = 46, REACH = 2.5, TOGETHER = 3.2;
const lump = (g, k, s) => { const p = g.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), n = (noise(x * 3 + 9, y * 3 + z * 2.3 + 5, s) - 0.5) * k; p.setXYZ(i, x + n, y + n * 0.7, z + n * 0.8); } return g; };
function crescent(side, tall, seed) { // one half of the broken circle, tapering to a point at the top
  const R = 0.62, a0 = -1.9, a1 = tall ? 1.25 : 0.95, n = 26, out = [], inn = []; for (let i = 0; i <= n; i++) { const t = i / n, a = a0 + (a1 - a0) * t, w = 0.27 * Math.sin(Math.PI * Math.min(1, 0.28 + t * 0.72)) ** 0.8 + 0.015; out.push(new THREE.Vector2(Math.cos(a) * (R + w * 0.45), Math.sin(a) * (R + w * 0.45))); inn.push(new THREE.Vector2(Math.cos(a) * (R - w * 0.55), Math.sin(a) * (R - w * 0.55))); }
  const g = new THREE.ExtrudeGeometry(new THREE.Shape([...out, ...inn.reverse()]), { depth: 0.13, bevelEnabled: true, bevelThickness: 0.045, bevelSize: 0.04, bevelSegments: 3, steps: 2 }); g.translate(0, 0.78, -0.065); if (side < 0) g.rotateY(Math.PI); return lump(g, 0.05, seed);
}
function bodies(pair, seed) {
  const parts = pair ? [crescent(1, false, seed).translate(0.16, 0, 0).rotateY(0.16), crescent(-1, false, seed + 3).translate(-0.16, 0.02, 0).rotateY(0.16)] : [crescent(1, true, seed).rotateZ(0.12).translate(-0.12, 0, 0)];
  for (const [x, z, s, h] of [[0.05, 0.02, 0.44, 0.42], [-0.42, 0.16, 0.24, 0.55], [0.46, -0.14, 0.2, 0.7]]) parts.push(lump(new THREE.IcosahedronGeometry(s, 3).scale(1, h, 0.85), 0.16, seed + x * 9).translate(x, 0.02, z));
  const g = mergeGeometries(parts.map((q) => { const f = q.index ? q.toNonIndexed() : q; for (const k in f.attributes) if (k !== 'position') f.deleteAttribute(k); return f; })); return toCreasedNormals(g, 0.75);
}
// The cut lines and the small floating light, in the same mesh as the stone: aS.x says what a point is (0 stone, 1 line, 2 light), aS.y whose stone.
function lights(pair) {
  const parts = [], put = (g, kind) => { const f = g.index ? g.toNonIndexed() : g; f.deleteAttribute('uv'); f.userData.kind = kind; parts.push(f); };
  for (const z of [0.118, -0.118]) for (const e of pair ? [1, -1] : [1]) { const g = new THREE.TorusGeometry(0.615, 0.013, 4, 26, pair ? 2.2 : 2.6); g.rotateZ(-1.35); if (e < 0) g.rotateY(Math.PI); if (!pair) g.rotateZ(0.12); g.translate(pair ? e * 0.16 : -0.12, 0.78, z); if (pair) g.rotateY(0.16); put(g, 1); }
  const x = pair ? 0 : -0.02; put(new THREE.OctahedronGeometry(0.085, 1).scale(0.8, 1.25, 0.8).translate(x, 0.8, 0), 2); put(new THREE.TorusGeometry(0.2, 0.01, 4, 32).translate(x, 0.8, 0), 2); put(new THREE.TorusGeometry(0.27, 0.008, 4, 32, 4.4).rotateY(0.9).translate(x, 0.8, 0), 2); return parts;
}
function whole(pair) { const all = [bodies(pair, pair ? 41 : 27), ...lights(pair)]; for (const g of all) { const n = g.attributes.position.count, k = new Float32Array(n); k.fill(g.userData.kind || 0); g.setAttribute('kind', new THREE.BufferAttribute(k, 1)); for (const q in g.attributes) if (!['position', 'normal', 'kind'].includes(q)) g.deleteAttribute(q); } return mergeGeometries(all.map((g) => (g.index ? g.toNonIndexed() : g))); }
const state = { value: Array.from({ length: 6 }, () => new THREE.Vector2()) }, clock = { value: 0 }; // per stone: how brightly it burns, how deep it is still in the ground
function material(game) {
  const m = game.render.material('stone', { space: 'local', moss: 0.35, unique: true }), base = m.onBeforeCompile, key = m.customProgramCacheKey; m.name = 'memory-stone';
  m.onBeforeCompile = (s, r) => { base.call(m, s, r); s.uniforms.uS = state; s.uniforms.uClock = clock; s.uniforms.uSafe = { value: P.safe }; s.uniforms.uFoam = { value: P.foam };
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec2 aS; attribute vec3 aC; uniform vec2 uS[6]; uniform float uClock; varying vec2 vS;').replace('#include <begin_vertex>', '#include <begin_vertex>\n{ vec2 q = uS[int(aS.y + 0.5)]; vS = vec2(aS.x > 1.5 ? 0.7 + 1.5 * q.x : aS.x > 0.5 ? 0.25 + 1.25 * q.x : 0.0, transformed.y - aC.y); if (aS.x > 1.5) { vec3 o = transformed - aC - vec3(0.0, 0.8, 0.0); float a = uClock * 0.5, s = sin(a), c = cos(a); o.xz = mat2(c, s, -s, c) * o.xz; transformed = aC + vec3(0.0, 0.8 + sin(uClock * 1.2 + aS.y) * 0.035, 0.0) + o * (0.85 + q.x * 0.22); } transformed.y -= q.y; }');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform vec3 uSafe, uFoam; varying vec2 vS;').replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\nif (vS.x > 0.0) { float f = abs(dot(normalize(normal), normalize(vViewPosition))); diffuseColor.rgb *= 0.05; totalEmissiveRadiance += mix(uSafe, uFoam, f * f * 0.7) * vS.x; } else diffuseColor.rgb *= 0.42 + 0.58 * smoothstep(-0.02, 0.4, vS.y);'); };
  m.customProgramCacheKey = () => key.call(m) + 'memory'; return m;
}

export function createStones(game, show, api) {
  const root = new THREE.Group(); root.name = 'story'; game.scene.add(root); const ghost = ghostMaterials(), G = {}; let list = [], play = null, held = [0, 0], asking = false, mat = null, one = null;
  const shape = (pair) => (G[pair] ||= whole(pair));
  // Clear, level, dry ground near the wish, with room behind for the figures, facing the road.
  function settle(L, w, room = 10.6) { // room: how far from the middle of a fight
    const W = game.world, I = W.groundInfo, far = (list, r, x, z) => !(list || []).some((q) => Math.hypot(q.x - x, q.z - z) < r); let best = null, top = 1e9; const h = W.heightAt, seg = (p, x, z) => p.some((b, k) => { if (!k) return false; const a = p[k - 1], dx = b.x - a.x, dz = b.z - a.z, t = Math.max(0, Math.min(1, ((x - a.x) * dx + (z - a.z) * dz) / (dx * dx + dz * dz || 1))); return Math.hypot(a.x + dx * t - x, a.z + dz * t - z) < 3; });
    const free = (x, z, r) => { T.set(x, h(x, z), z); W.collide(T, r); return Math.hypot(T.x - x, T.z - z) < 0.02; };
    for (let i = 0; i < 170; i++) {
      const a = i * 2.4, r = Math.sqrt(i) * 0.75, x = w.x + Math.cos(a) * r, z = w.z + Math.sin(a) * r, y = h(x, z); if (y < W.waterLevel + 0.12 || !free(x, z, 0.8) || !far(L.puzzles, 15, x, z) || !far(L.encounters, room, x, z) || !far(L.buildNodes, 3.6, x, z) || !far(L.quiet, 4.5, x, z) || !far(L.spawns, 3.4, x, z) || !far(L.secrets, 4, x, z) || (L.bell && Math.hypot(L.bell.x - x, L.bell.z - z) < 5.5) || (L.exit && Math.hypot(L.exit.x - x, L.exit.z - z) < 6) || (L.areas.garden && Math.hypot(L.areas.garden.x - x, L.areas.garden.z - z) < 8.5) || (L.shrine && Math.hypot(L.shrine.x - x, L.shrine.z - z) < 8) || (L.lifts || []).some((q) => !far([q.a, q.b], 3.4, x, z)) || (L.raidPaths || []).some((p) => seg(p, x, z))) continue;
      for (let k = 0; k < 12; k++) { const yaw = k * Math.PI / 6, s = Math.sin(yaw), c = Math.cos(yaw); let cost = r * 0.22; const bx = x - s * 1.7, bz = z - c * 1.7, fx = x + s * 2, fz = z + c * 2; if (!free(fx, fz, 0.5)) continue; if (!free(bx, bz, 1.1)) cost += 2; for (const e of [-1.2, 1.2]) cost += Math.abs(h(bx + c * e, bz - s * e) - y) * 2.5; cost += Math.abs(h(bx, bz) - y) * 2 + Math.abs(h(fx, fz) - y); if (I) cost += I(x, z).path * 2.4 - I(fx, fz).path * 1.2 - I(x + s * 3.4, z + c * 3.4).path * 0.8; if (cost < top) { top = cost; best = { x, z, yaw }; } }
    }
    return best || (room > 5 ? settle(L, w, room - 2) : null);
  }
  // Every stone of a place goes into one mesh, so all of them together cost one draw call, and no shadow pass.
  function join() {
    if (!list.length) return; const parts = list.map((s, i) => { const { x, z, yaw } = s.at, g = shape(!!s.pair).clone(), n = g.attributes.position.count, k = g.attributes.kind.array, a = new Float32Array(n * 2), c = new Float32Array(n * 3); s.i = i; s.y = game.world.heightAt(x, z); g.rotateY(yaw).translate(x, s.y - 0.06, z); for (let j = 0; j < n; j++) { a[j * 2] = k[j]; a[j * 2 + 1] = i; c[j * 3] = x; c[j * 3 + 1] = s.y - 0.06; c[j * 3 + 2] = z; } g.deleteAttribute('kind'); g.setAttribute('aS', new THREE.BufferAttribute(a, 2)); g.setAttribute('aC', new THREE.BufferAttribute(c, 3)); return g; });
    const g = mergeGeometries(parts); for (const q of parts) q.dispose(); g.userData.noLod = true; g.computeBoundingSphere(); mat ||= material(game); one = new THREE.Mesh(g, mat); one.name = 'fx-memory-stone'; one.receiveShadow = true; one.castShadow = false; game.render.noReflect?.(one); root.add(one);
  }
  function people(s) { // the figures stand behind the stone, and every foot finds the ground
    const { x, z, yaw } = s.at, c = Math.cos(yaw), n = Math.sin(yaw), ox = x - n * 1.3, oz = z - c * 1.3, big = 1.22, h = game.world.heightAt, y0 = h(ox, oz), g = buildScene(s.scene), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const lx = p.getX(i) * big, lz = p.getZ(i) * big; p.setX(i, lx); p.setZ(i, lz); p.setY(i, p.getY(i) * big + Math.max(-0.5, Math.min(0.5, Math.max(h(ox + lx * c + lz * n, oz - lx * n + lz * c), game.world.waterLevel - 0.05) - y0))); }
    s.people = [ghost.depth, ghost.light].map((m, i) => { const o = new THREE.Mesh(g, m); o.name = 'fx-memory'; o.position.set(ox, y0, oz); o.rotation.y = yaw; o.renderOrder = 6 + i; o.visible = false; game.render.noReflect?.(o); root.add(o); return o; }); s.cx = ox; s.cz = oz;
  }
  const near = (p, s) => Math.hypot(p.pos.x - s.at.x, p.pos.z - s.at.z), open = (s) => (s.after || 0) <= api.step();
  function begin(s) {
    play = { s, t: 0, k: -1, who: s.pair ? [0, 1] : [0, 1].filter((i) => near(game.players[i], s) < 15) }; play.len = s.pair ? 1.2 + s.turns.length * 2.7 + 1.6 : 1 + s.lines.length * 4.3 + 0.6; for (const o of s.people) o.visible = true; aside(true);
    const first = !api.save().pages.includes(s.id); if (first) { api.save().pages.push(s.id); game.save.write(); } game.events.emit('story:memory', { id: s.id, title: s.title, pair: !!s.pair, x: s.at.x, y: s.y, z: s.at.z, seconds: play.len, first }); if (s.pair) show.duet(s.title, s.turns, play.len); for (const i of play.who) game.input.rumble(i, 0.25, 180); if (first) game.world.heal?.(s.at.x, s.at.z, 5);
  }
  // While a memory plays the character stands to one side of the picture, so the figures have room.
  const aside = (on) => { for (const i of play.who) { const r = game.cameras.rigs[i], v = game.cameras.VIEWS?.[r.view]; if (v) r.side = on ? Math.max(1.05, v.side) : v.side; } };
  function end() { if (!play) return; aside(false); for (const o of play.s.people) o.visible = false; ghost.uniforms.uK.value = 0; play = null; }
  const quiet = (p) => !p.downed && !game.base?.raidActive && !game.enemies.live.some((e) => e.alive && e.pos.distanceToSquared(p.pos) < 260);
  function touch() {
    asking = false; for (let i = 0; i < 2; i++) {
      const p = game.players[i], mate = game.players[1 - i]; held[i] = Math.max(0, held[i] - game.dt); let s = null, d = 9; for (const q of list) if (q.up > 0.9) { const e = near(p, q); if (e < d) { d = e; s = q; } }
      if (!s || d > (s.pair ? TOGETHER : REACH) || play || !quiet(p) || mate.downed || game.ui?.busy?.(i)) { if (!play || play.t > 0.1) show.ask(i, ''); continue; }
      const both = near(mate, s) < TOGETHER, wait = s.pair && held[i] > 0; show.ask(i, !s.pair ? 'Touch the memory' : !both ? 'This one needs you both' : wait ? 'Now you' : held[1 - i] > 0 ? 'Touch it now' : 'Touch it together', !(s.pair && (!both || wait))); asking = true;
      if (game.input.players[i].interact.pressed && !p.manning) { if (!s.pair) { begin(s); show.ask(0, ''); show.ask(1, ''); return; } if (both) { held[i] = 2.5; game.input.rumble(i, 0.2, 90); if (held[1 - i] > 0) { held[0] = held[1] = 0; begin(s); show.ask(0, ''); show.ask(1, ''); return; } } }
    }
  }
  return {
    get list() { return list; }, ghost, get asking() { return asking; }, get playing() { return play?.s.id || null; }, begin(id) { const s = list.find((q) => q.id === id); if (s && !play) begin(s); },
    load(id) {
      this.unload(); const L = game.world.level; for (const d of STONES) { if (d.place !== id) continue; const s = { ...d, up: 0, k: 0 }, own = L.stones?.find((q) => q.id === d.id); s.at = own ? { x: own.x, z: own.z, yaw: own.yaw ?? settle(L, own)?.yaw ?? 0 } : settle(L, d); if (!s.at) { console.warn('story: no room for', d.id); continue; }
        people(s); s.wall = { x: s.at.x, z: s.at.z, r: d.pair ? 0.62 : 0.5, low: true, off: true }; game.world.colliders.push(s.wall); list.push(s); s.up = open(s) ? 1 : 0; }
      join(); for (const s of list) this.pose(s);
    },
    pose(s) { const e = ease.inOut(Math.min(1, s.up)); s.wall.off = s.up < 0.5; state.value[s.i].set(s.k, (1 - e) * 1.75); },
    unload() { end(); for (const s of list) s.people[0].geometry.dispose(); one?.geometry.dispose(); one = null; root.clear(); list = []; held = [0, 0]; },
    stop: end,
    update(dt, busy) {
      const a = game.players[0], b = game.players[1]; let any = false; clock.value = game.time; for (const s of list) {
        const d = Math.min(near(a, s), near(b, s)), see = d < SEE && (s.up > 0 || open(s)); if (!see) continue; any = true; if (s.up < 1 && open(s) && !busy) { if (s.up === 0) game.world.heal?.(s.at.x, s.at.z, 6); s.up = Math.min(1, s.up + dt / 2.6); this.pose(s); }
        const read = api.save().pages.includes(s.id); s.k = damp(s.k, play?.s === s ? 1.5 : d < 4 ? 1 : read ? 0.22 : 0.62, 3, dt); state.value[s.i].x = s.k;
      } if (one) one.visible = any;
      if (busy) { show.ask(0, ''); show.ask(1, ''); } else touch(); if (!play) return; const s = play.s, u = ghost.uniforms; play.t += dt; u.uT.value = game.time; u.uG.value = game.world.level.mood === 'cave' ? 0.55 : game.world.level.mood === 'boss' ? 0.75 : 1; u.uK.value = Math.min(1, play.t / 1.5) * Math.min(1, Math.max(0, (play.len - play.t) / 1.1)); u.uWalk.value = ease.inOut(Math.min(1, play.t / (play.len * 0.8)));
      if (play.t < 1.3) for (const i of play.who) { const p = game.players[i], r = game.cameras.rigs[i]; if (r.override || Math.abs(game.input.players[i].look.x) > 0.2 || Math.hypot(p.vel.x, p.vel.z) > 2) continue; let q = Math.atan2(p.pos.x - s.cx, p.pos.z - s.cz) - r.yaw; q = Math.atan2(Math.sin(q), Math.cos(q)); r.yaw += q * (1 - Math.exp(-3.2 * dt)); r.pitch = damp(r.pitch, 0.12, 2, dt); } // the view turns gently to the figures
      const k = s.pair ? Math.floor((play.t - 1.2) / 2.7) : Math.floor((play.t - 0.8) / 4.3); if (k !== play.k && k >= 0) { play.k = k; if (s.pair) { if (k < s.turns.length) { show.turn(k); game.events.emit('story:line', { text: s.turns[k][1], player: s.turns[k][0], seconds: 2.7 }); } else show.turn(99); } else if (k < s.lines.length) for (const i of play.who) show.tell({ title: s.title, text: s.lines[k], seconds: 4, player: i }); }
      if (play.t >= play.len) end();
    },
  };
}
