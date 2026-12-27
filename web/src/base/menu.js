// What each player can do where they stand, as plain data. Job 8 draws it; panel.js draws a simple version until then.
//   game.base.menu(i) -> null, or { kind: 'build'|'building'|'heart'|'bell'|'fish'|'garden'|'practice', title, text, tier?, tiers?, hp?, items: [{ id, name, text, cost, currency, ok, why }], index, button }
//   Controls: prev/next moves index, `build` (or `interact` where button says so) does it. Also callable: game.base.choose(i, step), game.base.confirm(i).
import * as THREE from 'three';
import { PALETTE, GLOW } from '../core/art.js';
import { BUILDINGS, ORDER, stageOf, SHRINE, stats, HELPS, HELP_RANGE } from './data.js';
const near = (p, o, r) => Math.hypot(o.x - p.pos.x, o.z - p.pos.z) < r;
export function createMenu(game, base) {
  const fresh = [0, 0], shown = [null, null], at = [0, 0], open = [false, false], was = [null, null], now = [null, null], D = () => game.save.data, cache = [{}, {}];
  const item = (id, name, text, cost, currency, extra) => { const have = currency ? D()[currency] : 0, ok = !cost || have >= cost; return { id, name, text, cost: cost || 0, currency: currency || null, ok, why: ok ? '' : `Needs ${cost - have} more ${currency}`, ...extra }; };
  const buildItems = () => ORDER.map((id) => { const B = BUILDINGS[id]; const q = item(id, B.name, B.role, B.tiers[0].cost, 'scrap', { hint: B.hint, gives: B.tiers[0].gives }); if (base.buildings.full(id)) { q.ok = false; q.why = `No more than ${B.limit}`; } return q; });
  function buildingItems(b) {
    const B = BUILDINGS[b.type], T = B.tiers[b.tier], c = base.buildings.repairCost(b), out = [];
    if (c) out.push(item('repair', b.ruined ? 'Raise again' : 'Repair', 'Back to full strength', c, 'scrap')); if (T && !b.ruined) { const cost = base.buildings.upgradeCost(b), ok = D().scrap >= cost && b.ready; if (T.forms) for (const f of ['a', 'b']) out.push(item('upgrade:' + f, T.forms[f].name, T.forms[f].gives, cost, 'scrap', { ok, form: f })); else out.push(item('upgrade', 'Upgrade', T.gives, cost, 'scrap', { ok })); } if (!out.length) out.push({ id: 'rest', name: b.ready ? 'Fully grown' : 'Rising', text: b.ready ? stats(b.type, b.tier, b.form).gives : 'Stand back', cost: 0, currency: null, ok: false, why: B.hint }); const sure = game.time < b.sure; out.push(item('sell', sure ? 'Press again to take it down' : 'Take down', `Returns ${base.buildings.sellValue(b)} scrap`, 0)); return out;
  }
  function heartItems(i) {
    const p = game.players[i], set = game.combat.UPGRADES?.[p.classId] || {}, mine = D().upgrades[i], out = [];
    for (const id in set) { const n = mine[id] | 0, node = set[id].nodes[n]; out.push(node ? item('path:' + id, `${set[id].name} ${n + 1}: ${node.name}`, node.text, node.cost, 'essence', { path: id, level: n, of: set[id].nodes.length }) : { id: 'path:' + id, name: `${set[id].name} complete`, text: set[id].about, cost: 0, currency: null, ok: false, why: 'Mastered', path: id, level: n, of: n }); }
    for (const id of base.relics.owned()) { const r = base.relics.info(id), on = base.relics.worn(i) === id; out.push(item('relic:' + id, r.name, r.text, 0, null, { relic: true, worn: on, verb: on ? 'Set down' : 'Carry' })); } return out;
  }
  function place(i) {
    const p = game.players[i], L = game.world.level; if (L.kind !== 'home' || p.downed || p.manning || game.flow.state !== 'home') return null;
    if (base.craft.on(i)) return null; if (base.raid.active && !base.hands.near(p, true)) { const c = base.craft.hurt(p); if (c) return { kind: 'fitting', key: 'mend', title: c.name, text: '', button: 'interact', items: [{ id: 'mend', name: 'Hold to mend', text: `${c.name}, ${Math.round(c.e.hp / c.e.maxHp * 100)}%`, cost: 0, currency: null, ok: true, why: '' }] }; } const fit = base.homely.spot(i); if (fit) return fit; let b = null, d = 2.9; for (const q of base.buildings.built) { const m = Math.hypot(q.at.x - p.pos.x, q.at.z - p.pos.z); if (m < d && Math.abs(q.at.y - p.pos.y) < 1.7) { d = m; b = q; } } if (b) return { kind: 'building', key: 'b' + b.node.id, node: b.node, building: b };
    const w = base.ward.spot(i); if (w) return w; if (!base.raid.active && near(p, L.bell, 2.8)) return { kind: 'bell', key: 'bell' }; if (!base.raid.active && near(p, L.shrine, 6.4)) return { kind: 'heart', key: 'heart' }; return base.raid.active ? null : base.calm.spot(i);
  }
  function fill(i, s) {
    if (!s) return null; const m = cache[i]; m.kind = s.kind; m.node = s.node || null; m.building = s.building || null; m.button = 'build'; m.tier = 0; m.hp = null;
    if (s.kind === 'build') { m.items = buildItems(); m.title = m.items[at[i] % m.items.length].name; m.text = 'Choose, then build'; at[i] = ORDER.indexOf(api.choice[i]); if (at[i] < 0) at[i] = 0; }
    else if (s.kind === 'building') { const b = s.building, B = BUILDINGS[b.type]; const st = stats(b.type, b.tier, b.form); m.title = st.name || B.name; m.form = b.form || null; m.use = base.hands.use(i); m.text = b.ruined ? 'In ruins' : st.gives; m.tier = b.tier; m.tiers = 3; m.hp = b.ruined ? 0 : b.e.hp / b.e.maxHp; m.items = buildingItems(b); }
    else if (s.kind === 'heart') { m.title = 'The Heart'; m.text = SHRINE.names[stageOf(D()) - 1]; m.items = heartItems(i); }
    else if (s.kind === 'bell') { const due = game.flow.raidDue() || (D().bossesDone || []).includes('r1-boss'), extra = due && !game.flow.raidDue(); m.title = 'The Night Bell'; m.button = 'interact'; const f = due ? base.raid.forecast() : null; m.text = extra ? `Another night, if you want one. ${f.count} of the drowned` : due ? `Night ${f.n}: ${f.count} of the drowned` : 'It is quiet. Bring home more light first'; m.forecast = f; m.items = due ? [item('ring', 'Ring the bell', 'Night falls. Hold the Heart until dawn', 0)] : []; }
    else { Object.assign(m, s); m.items ||= []; }
    if (m.items.length) at[i] = ((at[i] % m.items.length) + m.items.length) % m.items.length; m.index = at[i]; return m;
  }
  const api = {
    choice: ['bolt', 'bolt'], get: (i) => now[i], heart: heartItems,
    choose(i, step) { const m = now[i]; if (!m?.items.length) return; at[i] = (at[i] + step + m.items.length) % m.items.length; if (m.kind === 'build') api.choice[i] = m.items[at[i]].id; game.events.emit('base:choose', { player: game.players[i], menu: m, index: at[i] }); },
    confirm(i) {
      const m = now[i], q = m?.items[at[i]], p = game.players[i]; if (!q) return false; let ok = false;
      if (q.ok || m.kind === 'building') { if (m.kind === 'build') ok = base.place(m.node, q.id); else if (m.kind === 'building') { const b = m.building; if (q.id === 'sell' && !game.ui.drawsBase && !(game.time < b.sure)) { b.sure = game.time + 2.5; ok = true; } else ok = q.form ? base.buildings.upgrade(b, q.form) : base.buildings[q.id]?.(b); } else if (m.kind === 'bell') ok = base.startRaid(); else if (q.path) ok = buy(i, q); else if (q.relic) ok = base.relics.wear(i, q.id.slice(6)); else if (m.kind === 'fitting') ok = q.id === 'mend' || base.homely.act(i, q.id); else if (m.kind === 'ward' || m.kind === 'pulse') ok = base.ward.act(i, q.id); else ok = base.calm.act(i, q.id); }
      fresh[i] = 0; if (ok) { if (p.state === 'idle' || p.state === 'run') game.combat.setState?.(p, m.kind === 'build' || m.kind === 'building' ? 'build' : 'interact'); game.input.rumble(i, 0.4, 70); } else game.events.emit('base:refused', { player: p, item: q }); return !!ok;
    },
    update(dt) {
      for (let i = 0; i < 2; i++) {
        const s = place(i), inp = game.input.players[i], key = s?.key || null; if (key !== was[i]) { was[i] = key; if (s?.kind !== 'build') at[i] = 0; } fresh[i] -= dt; if (key !== shown[i] || fresh[i] <= 0 || s?.urgent || (s && !now[i])) { now[i] = fill(i, s); shown[i] = key; fresh[i] = 0.12; } if (!s) now[i] = null;
        if (!s) { if (base.craft.on(i)) continue; base.buildings.ghost(i, null); reach(i, null); if (inp.build.pressed && !game.players[i].downed && !game.players[i].manning && !game.players[1 - i].downed && game.flow.state === 'home') { base.craft.open(i); continue; } if (inp.next.pressed || inp.prev.pressed) { const k = ORDER.indexOf(api.choice[i]); api.choice[i] = ORDER[(k + (inp.next.pressed ? 1 : ORDER.length - 1)) % ORDER.length]; } continue; }
        if (inp.next.pressed) api.choose(i, 1); if (inp.prev.pressed) api.choose(i, -1); now[i].index = at[i]; const hit = now[i].button === 'interact' ? inp.interact.pressed : inp.build.pressed || (now[i].kind === 'heart' && inp.interact.pressed); if (hit && !(game.players[1 - i].downed && inp.interact.pressed)) api.confirm(i);
        base.buildings.ghost(i, s.kind === 'build' && !base.buildings.at(s.node) ? s.node : null, api.choice[i]);
        if (s.kind === 'build' || s.kind === 'building') { const R = s.building ? stats(s.building.type, s.building.tier, s.building.form).range : BUILDINGS[api.choice[i]].tiers[0].range; if (s.kind === 'build') links(i, s.node, dt); now[i].range = R || 0; reach(i, R ? s.node : null, R); } else reach(i, null);
      }
    }, preview(i, node, type, R, dt) { if (!node) { reach(i, null); return; } api.choice[i] = type; links(i, node, dt); reach(i, R ? node : null, R); }, prepare(node) { for (let i = 0; i < 2; i++) { reach(i, node, 5); reach(i, null); } }, unload() { was[0] = was[1] = now[0] = now[1] = shown[0] = shown[1] = null; fresh[0] = fresh[1] = 0; for (let i = 0; i < 2; i++) if (lines[i]) { lines[i].geometry.dispose(); lines[i].material.dispose(); lines[i] = null; } },
  };
  // Thin lines from what you are about to place to every neighbour it would help, or that would help it.
  const la = new THREE.Vector3(), lb = new THREE.Vector3(), wait = [0, 0];
  function links(i, node, dt) { if ((wait[i] -= dt) > 0) return; wait[i] = 0.45; const t = api.choice[i]; for (const b of base.buildings.built) { if (b.ruined || !(HELPS[t]?.includes(b.type) || HELPS[b.type]?.includes(t)) || Math.hypot(b.node.x - node.x, b.node.z - node.z) > HELP_RANGE) continue; la.set(node.x, game.world.heightAt(node.x, node.z) + 1.3, node.z); lb.set(b.at.x, b.at.y + 1.3, b.at.z); game.combat.fx.beam(la, lb, { color: 'safe', width: 0.05, life: 0.6, sag: 0.9, gain: 1.2 }); } }
  // How far a building reaches: a thin line laid over the ground, with small gaps so it reads as a mark and not a wall.
  const lines = [null, null], N = 60;
  function reach(i, node, R) {
    let m = lines[i]; if (!node) { if (m) m.visible = false; return; }
    if (!m) { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(N * 12), 3)); const idx = []; for (let k = 0; k < N; k++) { const a = k * 4; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } g.setIndex(idx); m = lines[i] = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ color: PALETTE.safe.clone().multiplyScalar(GLOW.hint), transparent: true, opacity: 0.6, depthWrite: false, side: THREE.DoubleSide })); m.frustumCulled = false; m.renderOrder = 4; base.root.add(m); }
    m.visible = true; const key = node.id + R; if (m.key === key) return; m.key = key; const p = m.geometry.attributes.position; for (let k = 0; k < N; k++) for (let e = 0; e < 2; e++) { const a = (k + e * 0.62) / N * Math.PI * 2, s = Math.sin(a), c = Math.cos(a); for (let q = 0; q < 2; q++) { const r = R - q * 0.075, x = node.x + s * r, z = node.z + c * r; p.setXYZ(k * 4 + e * 2 + q, x, Math.max(game.world.heightAt(x, z), game.world.waterLevel) + 0.07, z); } } p.needsUpdate = true;
  }
  function buy(i, q) { const D0 = D(); if (D0.essence < q.cost) return false; D0.essence -= q.cost; D0.upgrades[i] ||= {}; D0.upgrades[i][q.path] = (D0.upgrades[i][q.path] | 0) + 1; game.save.write(); const p = game.players[i], fx = game.combat.fx, at0 = base.heart.point; fx.beam(at0, { x: p.pos.x, y: p.pos.y + 1.1, z: p.pos.z }, { color: p.classId, width: 0.3, life: 0.7, sag: -1.2 }); fx.burst('heal', p.pos, { color: p.classId, count: 2.4 }); fx.ring(p.pos, { color: p.classId, radius: 5, life: 0.8 }); fx.ring(p.pos, { kind: 'glyph', color: p.classId, radius: 2.4, life: 1.6 }); game.cameras.shake(i, 0.3); base.heart.beat(1); game.events.emit('base:learned', { player: p, path: q.path, level: q.level + 1 }); return true; }
  return api;
}
