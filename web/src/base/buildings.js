// Placing, raising, upgrading, mending, selling and losing buildings. What they do in a fight is in powers.js.
import * as THREE from 'three';
import { ease, damp, PALETTE, GLOW } from '../core/art.js';
import { BUILDINGS, sellValue, repairCost, stats, NIGHT_COST } from './data.js';
import { bake, rock, move } from './kit.js';
import { model } from './models.js';
const UP = new THREE.Vector3(0, 1, 0), E = new THREE.Euler(0, 0, 0, 'YXZ'), Q = new THREE.Quaternion(), V = new THREE.Vector3(), S = new THREE.Vector3(), M = new THREE.Matrix4();
const PIECES = 5, RAISE = 1.9, LOCK = 0.55; // seconds to raise a building, and for one piece to fly home

export function createBuildings(game, base) {
  const built = [], raising = [], fx = () => game.combat.fx, D = () => game.save.data; let rubble = null, ghostMat = null, ghostBad = null; const AX = new THREE.Vector3(), Q2 = new THREE.Quaternion(), ONE = new THREE.Vector3(1, 1, 1); const ghosts = [null, null], ghostGeo = new Map();
  const tall = new Map(), tierOf = (b) => { const T = stats(b.type, b.tier, b.form); if (!b.up || !T.range) return T; let U = tall.get(T); if (!U) tall.set(T, (U = Object.create(T, { range: { value: T.range * 1.25, enumerable: true } }))); return U; }, // high ground reaches a quarter further
    night = () => base.raid.active;
  const where = (b) => (b.node.free ? { node: b.node.id, x: +b.node.x.toFixed(2), y: b.up ? +b.node.y.toFixed(2) : undefined, z: +b.node.z.toFixed(2), yaw: +b.yaw.toFixed(2) } : { node: b.node.id });
  const store = () => { D().buildings = built.map((b) => ({ ...where(b), type: b.type, tier: b.tier, form: b.form, hp: +(b.ruined ? 0 : b.e.hp / b.e.maxHp).toFixed(2) })); game.save.write(); };

  // lean is a tilt over the ground: x and z say how far the top has moved, per metre of height.
  function frame(b) { const l = Math.hypot(b.lean.x, b.lean.z); Q.setFromAxisAngle(UP, b.yaw); if (l > 1e-5) Q.premultiply(Q2.setFromAxisAngle(AX.set(b.lean.z / l, 0, -b.lean.x / l), l)); return M.compose(b.at, Q, ONE); }
  const upright = (b, turn = 0) => M.compose(b.at, Q.setFromAxisAngle(UP, b.yaw + turn), ONE), W = new THREE.Matrix4(), W2 = new THREE.Matrix4();
  // The still part is stored upright in the world, so its matrix only has to tilt it about its foot.
  function draw(b) { const l = Math.hypot(b.lean.x, b.lean.z); if (l < 1e-5) W.identity(); else { W.makeRotationAxis(AX.set(b.lean.z / l, 0, -b.lean.x / l), l); V.copy(b.at).applyMatrix4(W); W.setPosition(b.at.x - V.x, b.at.y - V.y, b.at.z - V.z); } base.batch.set(b.owner, W); }
  function stand(b) { const m = base.shapes.get(b.type, b.tier, b.form); b.owner = base.batch.owner(); b.batch = base.batch.add(m.still, upright(b), b.owner); b.parts = m.parts.map((q) => { const o = base.batch.owner(); return { q, o, h: base.batch.add(q.baked, W2.identity(), o, b.at) }; }); draw(b); moveParts(b); }
  function moveParts(b) { const F = frame(b); for (const p of b.parts) base.batch.set(p.o, base.shapes.pose(p.q, b, F, W2)); }
  function vanish(b) { if (!b.parts) return; base.batch.remove(b.batch); for (const p of b.parts) base.batch.remove(p.h); base.batch.free(b.owner); for (const p of b.parts) base.batch.free(p.o); b.batch = b.parts = null; }
  function heap(b) { b.heap = base.batch.add(rubble, upright(b, b.seed)); }
  function unheap(b) { base.batch.remove(b.heap); b.heap = null; }
  function entity(b, share) {
    const B = BUILDINGS[b.type], T = tierOf(b);
    b.e = game.entities.add({ team: B.low ? 'trap' : 'build', kind: b.type, building: b, hp: T.hp * share, maxHp: T.hp, radius: B.radius, height: B.height, low: B.low });
    b.e.pos.copy(b.at); b.e.onHit = (hit) => { const T = tierOf(b), s = hit.source?.pos, k = Math.min(1, hit.amount / 18); if (s) { V.subVectors(b.at, s).setY(0).normalize(); b.push.x += V.x * k * 1.6; b.push.z += V.z * k * 1.6; } V.copy(b.at).y += 0.9; fx().burst('dust', V, { count: 0.7, spread: 0.6 }); if (T.slow && hit.source?.alive && hit.source.team === 'enemy') game.combat.status.slow(hit.source, T.slow, 2); if (T.thorns && hit.source?.alive && hit.source.team === 'enemy' && hit.source.pos.distanceTo(b.at) < 4) game.entities.damage(hit.source, { amount: T.thorns, source: b.e, type: 'physical', knock: 0, parryable: false }); };
    b.e.onDeath = () => fall(b);
  }
  function solid(b, on) { if (b.col) b.col.off = true; b.col = null; const B = BUILDINGS[b.type]; if (!on || B.low || tierOf(b).gate) return; b.col = b.type === 'wall' ? { x: b.node.x, z: b.node.z, hx: 1.6, hz: 0.35, yaw: b.yaw } : { x: b.node.x, z: b.node.z, r: B.radius * 0.85 }; b.col.top = b.at.y + B.height; if (!b.up) game.world.colliders.push(b.col); }
  function fall(b) { // it does not vanish: it becomes a ruin you can mend at dawn
    b.ruined = true; game.entities.remove(b.e); vanish(b); solid(b, false); heap(b); base.powers?.lost(b); V.copy(b.at).y += 1;
    fx().burst('dust', V, { count: 3, scale: 1.6, spread: 1 }); fx().burst('heavy', V); fx().ring(b.at, { radius: 4, life: 0.5, color: 'danger' }); shake(b.at, 0.5); game.events.emit('base:ruined', { building: b, type: b.type }); store();
  }
  function shake(at, k) { game.players.forEach((p) => { const d = p.pos.distanceTo(at); if (d < 14) { game.cameras.shake(p.index, k * (1 - d / 14)); game.input.rumble(p.index, k * (1 - d / 14), 120); } }); }

  function put(node, type, tier, share, quick, form) {
    const y = node.y ?? game.world.heightAt(node.x, node.z), b = { node, up: node.y != null, type, tier, form: tier === 3 && BUILDINGS[type].tiers[2].forms ? form || 'a' : undefined, at: new THREE.Vector3(node.x, y - 0.04, node.z), yaw: node.yaw ?? Math.atan2(node.x, node.z), lean: { x: 0, z: 0 }, push: { x: 0, z: 0 }, size: 1, t: Math.random() * 9, seed: built.length * 1.7, fire: 0, open: 0, pitch: 0.35, kick: 0, kickV: 0, aim: 0, aimNow: 0, spun: 0, cd: 0.5, ready: quick, smoke: 0, n: 0, owner: 0, parts: null };
    built.push(b); if (share <= 0) { b.ruined = true; heap(b); return b; } entity(b, share); solid(b, true); base.powers?.gained(b); if (quick) stand(b); else raise(b); return b;
  }
  // The pieces climb out of the ground in a slow spiral, lowest first, and each one locks with a knock.
  function raise(b) {
    const m = model(b.type, b.tier, b.form), g = new THREE.Group(), all = m.still.map((p) => { p.geo.computeBoundingBox(); return { ...p, y: p.geo.boundingBox.min.y * 0.7 + p.geo.boundingBox.max.y * 0.3 }; }).sort((p, q) => p.y - q.y), n = Math.min(PIECES, all.length), bits = [];
    for (let i = 0; i < n; i++) { const part = all.slice(Math.floor(i * all.length / n), Math.floor((i + 1) * all.length / n)), baked = bake(part), o = new THREE.Group(); for (const k in baked) { const mesh = new THREE.Mesh(baked[k], base.surfaces.get(k)); mesh.receiveShadow = !base.surfaces.isGlow(k); game.render.noReflect?.(mesh); o.add(mesh); } o.visible = false; g.add(o); bits.push({ o, at: i / n * (RAISE - LOCK), a: i * 2.4, y: part[part.length - 1].y, done: false }); }
    g.position.copy(b.at); g.rotation.y = b.yaw; base.root.add(g); b.ready = false; raising.push({ b, g, bits, t: 0 }); fx().ring(b.at, { kind: 'glyph', color: 'safe', radius: BUILDINGS[b.type].radius + 1.4, life: RAISE + 0.6 });
  }
  function lift(r, dt) {
    r.t += dt; const b = r.b; let all = true;
    for (const p of r.bits) {
      const k = Math.min(1, Math.max(0, (r.t - p.at) / LOCK)); p.o.visible = k > 0; if (k < 1) all = false; const e = ease.back(k), q = 1 - ease.inOut(k); p.o.position.set(Math.cos(p.a + q * 4) * q * 1.7, (e - 1) * 1.5 + q * 0.4, Math.sin(p.a + q * 4) * q * 1.7); p.o.rotation.y = q * 3; p.o.scale.setScalar(0.35 + 0.65 * Math.min(1.04, e));
      if (k > 0 && !p.on) { p.on = true; V.copy(b.at).y += 0.15; fx().burst('dust', V, { count: 0.8, spread: 0.8 }); } if (k >= 1 && !p.done) { p.done = true; V.copy(b.at).y += Math.max(0.2, p.y); fx().burst('spark', V, { count: 0.5, scale: 0.7, color: 'safe' }); shake(b.at, 0.16); game.events.emit('base:knock', { pos: b.at, step: r.bits.indexOf(p), of: r.bits.length }); }
    }
    if (!all || r.t < RAISE) return false; clear(r); if (b.gone) return true; stand(b); b.ready = true; b.push.x = 0.5; b.fire = 1; V.copy(b.at).y += BUILDINGS[b.type].height * 0.6; fx().burst('heal', V, { count: 1.2 }); fx().ring(b.at, { color: 'safe', radius: 5, life: 0.6 }); fx().light(b.at, { color: 'safe', radius: 6, life: 0.8 }); shake(b.at, 0.35); game.events.emit('base:raised', { building: b, type: b.type, tier: b.tier }); return true;
  }
  const clear = (r) => { r.g.traverse((o) => o.geometry?.dispose()); base.root.remove(r.g); };

  const api = {
    built, tierOf, store, shake,
    at(node) { for (const b of built) if (b.node === node || b.node.id === node.id) return b; return undefined; },
    full: (type) => BUILDINGS[type].limit && built.filter((b) => b.type === type).length >= BUILDINGS[type].limit,
    place(node, type, free, tier = 1, share = 1, form) { const B = BUILDINGS[type]; if (!B || api.at(node) || (!free && api.full(type)) || (!free && D().scrap < B.tiers[0].cost)) return false; if (!free) D().scrap -= B.tiers[0].cost; put(node, type, Math.min(3, Math.max(1, tier)), share, !!free, form); if (!free) { store(); game.events.emit('build', { type, node }); } return true; },
    // During a raid an upgrade is instant and costs a quarter more. By day it is a small show.
    upgradeCost: (b) => { const T = BUILDINGS[b.type].tiers[b.tier]; return T ? Math.ceil(T.cost * (night() ? NIGHT_COST : 1)) : 0; },
    upgrade(b, form) { const T = BUILDINGS[b.type].tiers[b.tier], c = api.upgradeCost(b); if (!T || !b.ready || b.ruined || D().scrap < c) return false; D().scrap -= c; const share = b.e.hp / b.e.maxHp; vanish(b); b.tier++; if (T.forms) b.form = form === 'b' ? 'b' : 'a'; b.e.maxHp = tierOf(b).hp; b.e.hp = b.e.maxHp * Math.max(share, 0.6); solid(b, true); if (night()) { stand(b); b.fire = 1; b.push.x = 0.6; V.copy(b.at).y += 1.5; fx().burst('heal', V, { count: 2.4 }); fx().ring(b.at, { color: 'safe', radius: 5, life: 0.5 }); shake(b.at, 0.3); } else raise(b); store(); game.events.emit('base:upgraded', { building: b, type: b.type, tier: b.tier, form: b.form }); return true; },
    repairCost: (b) => repairCost(b.type, b.tier, b.ruined ? 0 : b.e.hp / b.e.maxHp),
    repair(b) { const c = api.repairCost(b); if (!c || D().scrap < c || (!b.ready && !b.ruined)) return false; D().scrap -= c; if (b.ruined) { b.ruined = false; unheap(b); entity(b, 1); solid(b, true); base.powers?.gained(b); raise(b); } else { b.e.hp = b.e.maxHp; V.copy(b.at).y += 1.2; fx().burst('heal', V, { count: 1.6 }); fx().ring(b.at, { color: 'safe', radius: 3, life: 0.5 }); b.push.z = 0.6; } store(); game.events.emit('base:repaired', { building: b, type: b.type }); return true; },
    sellValue: (b) => sellValue(b.type, b.tier, b.ruined ? 0 : b.e.hp / b.e.maxHp, night()),
    sell(b) { if (!b.ready && !b.ruined) return false; D().scrap += api.sellValue(b); if (b.ruined) unheap(b); else { vanish(b); game.entities.remove(b.e); solid(b, false); base.powers?.lost(b); } b.gone = true; built.splice(built.indexOf(b), 1); V.copy(b.at).y += 0.8; fx().burst('dust', V, { count: 2.4, spread: 1 }); fx().burst('spark', V, { color: 'sun' }); store(); game.events.emit('base:sold', { type: b.type, node: b.node }); return true; },
    // A lost night hurts the base but never takes it: everything still stands, at a quarter to three fifths of its strength.
    batter() { for (const b of built) { if (b.ruined) { b.after = 0.25; continue; } b.after = Math.min(0.6, Math.max(0.25, b.e.hp / b.e.maxHp)); } D().buildings = built.map((b) => ({ ...where(b), type: b.type, tier: b.tier, form: b.form, hp: b.after })); game.save.write(); },
    // The floor under it is gone: down it comes, in pieces, to be mended where it lands.
    drop(b) { const r = raising.findIndex((q) => q.b === b); if (r >= 0) { clear(raising[r]); raising.splice(r, 1); b.ready = true; } if (b.ruined) unheap(b); b.at.y = game.world.heightAt(b.at.x, b.at.z) - 0.04; b.up = false; b.node.y = undefined; if (b.ruined) heap(b); else { b.e.pos.copy(b.at); b.e.hp = 0; fall(b); } store(); },
    ghostMat: (bad) => (bad ? ghostBad : ghostMat),
    mend(amount) { for (const b of built) if (!b.ruined) b.e.hp = Math.min(b.e.maxHp, b.e.hp + b.e.maxHp * amount); },
    // A see-through copy of what you are about to build. Null hides it.
    ghost(i, node, type) {
      let g = ghosts[i]; if (!node) { if (g) g.visible = false; return; }
      if (!ghostGeo.has(type)) { const m = model(type, 1), all = [...m.still, ...m.parts.flatMap((p) => p.pieces.map((q) => ({ geo: move(move(q.geo, 0, 0, 0, 0, p.yaw || 0), ...p.at) })))].map((p) => ({ kind: 'ghost', geo: p.geo })); ghostGeo.set(type, bake(all).ghost); }
      if (!g) { g = ghosts[i] = new THREE.Mesh(ghostGeo.get(type), ghostMat); g.renderOrder = 5; base.root.add(g); } g.geometry = ghostGeo.get(type); g.visible = true; if (g.kind !== type || (!node.id?.includes(',') && g.node !== node)) { g.node = node; g.kind = type; g.pop = 0; } g.pop = Math.min(1, g.pop + game.dt * 4); const s = 0.6 + 0.4 * ease.back(g.pop); g.scale.setScalar(s); g.material = node.bad ? ghostBad : ghostMat; g.position.set(node.x, (node.y ?? game.world.heightAt(node.x, node.z)) + Math.sin(game.time * 2) * 0.03, node.z); g.rotation.y = node.yaw ?? Math.atan2(node.x, node.z);
    },
    load(nodes) {
      const bits = []; for (let i = 0; i < 9; i++) { const a = i * 2.4, r = 0.25 + (i % 4) * 0.27; bits.push({ kind: i % 3 ? 'stone' : 'dark', geo: move(rock(0.34 - (i % 3) * 0.07, 500 + i, 0.7), Math.cos(a) * r, 0.12, Math.sin(a) * r, i, i * 2) }); } rubble = bake(bits);
      ghostMat = new THREE.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { c: { value: PALETTE.safe.clone().multiplyScalar(GLOW.hint) }, t: { value: 0 } }, vertexShader: 'varying vec3 vN,vV;varying float vY;void main(){vec4 w=modelMatrix*vec4(position,1.);vY=w.y;vec4 v=viewMatrix*w;vV=-v.xyz;vN=normalMatrix*normal;gl_Position=projectionMatrix*v;}', fragmentShader: 'uniform vec3 c;uniform float t;varying vec3 vN,vV;varying float vY;void main(){float f=pow(1.-abs(dot(normalize(vN),normalize(vV))),1.6);float b=smoothstep(.75,1.,sin(vY*9.-t*3.)*.5+.5)*.35;gl_FragColor=vec4(c*(.45+f+b),.16+f*.6+b*.4);}' });
      ghostBad = ghostMat.clone(); ghostBad.uniforms.c.value = PALETTE.danger.clone().multiplyScalar(GLOW.hint);
      for (const s of D().buildings) { const n = s.x != null ? { id: s.node, x: s.x, y: s.y, z: s.z, yaw: s.yaw, free: true } : nodes.find((q) => q.id === s.node); if (n && BUILDINGS[s.type]) put(n, s.type, Math.min(3, s.tier || 1), s.hp ?? 1, true, s.form); }
    },
    unload() { for (const r of raising) clear(r); raising.length = 0; built.length = 0; for (const k in rubble) rubble[k].dispose(); rubble = null; ghosts[0] = ghosts[1] = null; for (const g of ghostGeo.values()) g.dispose(); ghostGeo.clear(); ghostMat?.dispose(); ghostBad?.dispose(); ghostMat = ghostBad = null; },
    update(dt, power) {
      if (ghostMat) ghostMat.uniforms.t.value = ghostBad.uniforms.t.value = game.time; for (let i = raising.length - 1; i >= 0; i--) if (lift(raising[i], dt)) raising.splice(i, 1);
      for (const b of built) {
        if (!b.parts) continue; b.t += dt * (0.25 + 0.75 * power); b.fire = damp(b.fire, 0, 3.2, dt); if (b.kick || b.kickV) { b.kickV += (-b.kick * 60 - b.kickV * 11) * dt; b.kick += b.kickV * dt; if (Math.abs(b.kick) + Math.abs(b.kickV) < 0.002) b.kick = b.kickV = 0; } b.spun += b.fire * dt * 9; let d = b.aim - b.aimNow; d = Math.atan2(Math.sin(d), Math.cos(d)); b.aimNow += d * (1 - Math.exp(-7 * dt));
        // A knocked building rocks on a stiff spring and comes back. A badly hurt one keeps a tilt.
        const hurt = 1 - b.e.hp / b.e.maxHp, rest = Math.max(0, hurt - 0.45) * 0.16, L = b.lean; b.push.x += (rest * Math.cos(b.seed) - L.x) * 190 * dt - b.push.x * 9 * dt; b.push.z += (rest * Math.sin(b.seed) - L.z) * 190 * dt - b.push.z * 9 * dt; const was = L.x + L.z; L.x = Math.max(-0.2, Math.min(0.2, L.x + b.push.x * dt)); L.z = Math.max(-0.2, Math.min(0.2, L.z + b.push.z * dt)); if (Math.abs(L.x + L.z - was) > 1e-5) draw(b);
        moveParts(b); if (hurt > 0.5 && (b.smoke -= dt) < 0) { b.smoke = 0.5; V.copy(b.at); V.y += BUILDINGS[b.type].height * 0.6; fx().burst('dust', V, { count: 0.25, scale: 1.2, spread: 0.3 }); }
      }
    },
  };
  return api;
}
