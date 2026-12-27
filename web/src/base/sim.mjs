// node web/src/base/sim.mjs [--economy] [--nights=6]   Plays raids with careless and thoughtful bases, many times each, using the game's own tables.
// play.mjs plays the same layouts in the real game and is the judge; this one is quick and harsher on cannons and hounds.
// It is a model: raiders walk real paths, stop at buildings, and two average players run to trouble. It cannot judge how a fight feels.
import { BUILDINGS, SHRINE, spent, stats } from './data.js';
import { plan, ROSTER, BREATH, RISE, AURA, RUN } from './raidplan.js';
import { REGIONS, ALL_UPGRADES, START_SCRAP } from './economy.js';
const arg = (n, d) => { const a = process.argv.find((q) => q.startsWith('--' + n)); return a ? +(a.split('=')[1] ?? 1) : d; };
const NODES = [[-7.5, -8.5], [7.5, -8.5], [-11.5, 3], [11.8, 1], [-7, 11.5], [9, 13], [-17, -9], [17, -8.5], [-19, 5], [19.5, 7], [-3.5, 20.5], [5, 25], [-24, -11.5], [24, -10.5]];
const PATHS = [[[-60, -27], [-42, -19], [-24, -9], [-11, -4], [0, 0]], [[60, -25], [42, -17], [24, -8], [11, -3], [0, 0]], [[8, 68], [4, 44], [0, 26], [0, 12], [0, 0]], [[33, 18], [22, 12], [10, 6], [0, 0]]];
// Skill: damage per second while in reach, how fast they notice trouble, how often they are hit.
const PLAYER = { weak: { dps: 32, think: 1.1, dodge: 0.6, flee: 28 }, average: { dps: 50, think: 0.5, dodge: 0.85, flee: 35 }, good: { dps: 62, think: 0.4, dodge: 0.9, flee: 40 } }; // calibrated against play.mjs, which plays the real game
// Layouts: [node, type, tier]. `careless` spends the same scrap as `thoughtful` or less.
// The three plans after `thoughtful` in raid 3 spend about the same in other ways. `only-` layouts put everything into one kind of building and should lose.
export const LAYOUTS = {
  1: { careless: [[10, 'bolt', 1], [4, 'bolt', 1]], thoughtful: [[0, 'wall', 1], [1, 'wall', 1], [2, 'bolt', 1], [3, 'bolt', 1]] },
  2: { careless: [[10, 'bolt', 1], [4, 'bolt', 1], [5, 'bolt', 1], [8, 'wall', 1], [9, 'wall', 1]], thoughtful: [[6, 'wall', 1], [7, 'wall', 1], [4, 'cannon', 1], [1, 'bolt', 1], [10, 'wall', 1], [2, 'frost', 1], [0, 'bolt', 1]] },
  3: {
    careless: [[10, 'bolt', 1], [11, 'bolt', 1], [4, 'bolt', 1], [5, 'wall', 1], [8, 'lantern', 1], [9, 'lantern', 1]],
    thoughtful: [[6, 'wall', 2], [7, 'wall', 2], [10, 'wall', 1], [4, 'cannon', 2], [0, 'bolt', 2], [1, 'bolt', 1], [2, 'frost', 1], [3, 'lantern', 1]],
    battery: [[4, 'cannon', 2], [2, 'cannon', 1], [6, 'wall', 1], [7, 'wall', 1], [10, 'wall', 1], [1, 'bolt', 1], [3, 'bolt', 1], [0, 'frost', 1]],
    storm: [[0, 'bolt', 2], [1, 'bolt', 2], [4, 'bolt', 2], [2, 'frost', 1], [3, 'frost', 1], [6, 'wall', 1], [7, 'wall', 1], [10, 'wall', 1]],
    pack: [[2, 'kennel', 2], [3, 'kennel', 2], [6, 'wall', 1], [7, 'wall', 1], [10, 'wall', 1], [4, 'bolt', 1], [0, 'ember', 1], [1, 'ember', 1]],
    'only-wall': [[0, 'wall', 2], [1, 'wall', 2], [2, 'wall', 2], [3, 'wall', 2], [4, 'wall', 2], [6, 'wall', 2], [7, 'wall', 2], [10, 'wall', 2]],
    'only-cannon': [[4, 'cannon', 2], [2, 'cannon', 2]],
    'only-lantern': [[0, 'lantern', 2], [1, 'lantern', 2], [2, 'lantern', 1], [3, 'lantern', 1], [4, 'lantern', 1]],
  },
};
const hyp = Math.hypot;
export function raid(n, layout, skill = 'average', seed = 1) {
  let s = seed * 9301 + 49297; const rnd = () => (s = (s * 1664525 + 1013904223) >>> 0) / 4294967296, P = PLAYER[skill], W = plan(n), dt = 0.1;
  const B = layout.map(([k, type, tier, form]) => ({ type, T: stats(type, tier, form), x: NODES[k][0], z: NODES[k][1], hp: stats(type, tier, form).hp, r: BUILDINGS[type].radius, cd: rnd(), low: BUILDINGS[type].low }));
  const shrine = { x: 0, z: 0, hp: SHRINE.hp[0], r: 1.5, shrine: true }, foes = [], queue = []; let t = 0, wave = 0, next = W.waves[0].at, hush = 0;
  const men = [0, 1].map((i) => ({ x: i * 4 - 2, z: 10, hp: 100, down: 0, think: 0, foe: null, safe: 0 }));
  const hurt = (f, d) => { f.hp -= d; };
  while (t < 420) {
    t += dt; hush -= dt;
    if (wave > 0 && wave < 6 && !foes.length && !queue.length) next = Math.min(next, t + BREATH);
    if (wave < 6 && t >= next) { const w = W.waves[wave++]; for (const q of w.spawns) queue.push({ ...q, at: t + q.t }); if (w.champion) queue.push({ ...w.champion, champ: true, at: t + 4 }); if (w.surprise === 'hush') hush = 14; next = wave < 6 ? t + (W.waves[wave].at - w.at) : 1e9; }
    for (let i = queue.length - 1; i >= 0; i--) if (queue[i].at <= t) { const q = queue.splice(i, 1)[0], R = ROSTER[q.type], p = PATHS[q.path]; foes.push({ x: p[0][0] + rnd() * 2, z: p[0][1] + rnd() * 2, p, leg: 1, hp: (q.champ ? q.hp : R.hp) * W.tough, dps: q.champ ? q.dps : R.dps, v: R.speed * (q.champ ? 0.75 : q.runner ? RUN : 1), slow: 0, k: 1, far: R.far, siege: R.siege, run: q.runner, champ: q.champ, burn: 0, cd: rnd() }); }
    for (const f of foes) {
      const v = f.v * (f.slow > 0 ? f.k : 1); f.slow -= dt; if (f.burn > 0) { f.burn -= dt; f.hp -= f.burnBy * dt; } const reach = f.far ? 7 : 1.6;
      let tgt = null, bd = 1e9; for (const b of B) { if (b.hp <= 0 || b.low) continue; const d = hyp(b.x - f.x, b.z - f.z) - b.r; if (d < 4 + (f.far ? 3 : 0) && d < bd) { bd = d; tgt = b; } } const ds = hyp(f.x, f.z) - 1.5; if (ds < Math.min(bd, 5)) { bd = ds; tgt = shrine; }
      let man = null; for (const m of men) if (!m.down) { const d = hyp(m.x - f.x, m.z - f.z); if (d < 4 && (!man || d < man.d)) man = { m, d }; }
      if (man && !f.run && (!tgt || rnd() < 0.5)) { f.cd -= dt; if (man.d < reach + 0.6 && f.cd <= 0) { f.cd = 1.8; if (rnd() > P.dodge && t > man.m.safe) { man.m.hp -= f.dps * 1.8; man.m.safe = t + 0.5; } } else if (man.d > reach) { f.x += (man.m.x - f.x) / man.d * v * dt; f.z += (man.m.z - f.z) / man.d * v * dt; } continue; }
      const q = tgt || { x: f.p[f.leg][0], z: f.p[f.leg][1], way: true }, dx = q.x - f.x, dz = q.z - f.z, d = hyp(dx, dz) || 1;
      if (q.way) { if (d < 1.5) f.leg = Math.min(f.leg + 1, f.p.length - 1); } else if (d < reach + q.r) { q.hp -= f.dps * dt; if (q.T?.thorns) f.hp -= q.T.thorns * dt * 0.7; continue; }
      f.x += dx / d * v * dt; f.z += dz / d * v * dt;
    }
    if (hush <= 0) for (const b of B) {
      if (b.hp <= 0) continue; const T = b.T; if (T.regen) b.hp = Math.min(T.hp, b.hp + T.regen * dt); b.cd -= dt; if (b.cd > 0 || !T.range) continue;
      const near = foes.filter((f) => f.hp > 0 && hyp(f.x - b.x, f.z - b.z) < T.range).sort((p, q) => hyp(p.x - b.x, p.z - b.z) - hyp(q.x - b.x, q.z - b.z));
      if (b.type === 'lantern') { b.cd = T.rate; for (const o of B) if (o.hp > 0 && hyp(o.x - b.x, o.z - b.z) < T.range) o.hp = Math.min(o.T.hp, o.hp + T.heal); for (const m of men) if (!m.down && hyp(m.x - b.x, m.z - b.z) < T.range) m.hp = Math.min(100, m.hp + T.heal); if (hyp(b.x, b.z) < T.range) shrine.hp = Math.min(SHRINE.hp[0], shrine.hp + T.heal * 0.25); continue; }
      if (!near.length) continue; b.cd = T.rate;
      if (b.type === 'bolt') { hurt(near[0], T.dmg); for (const f of near.slice(1, 1 + (T.chain || 0))) hurt(f, T.dmg * 0.6); }
      else if (b.type === 'cannon') { let best = null, top = 0; for (const f of near) if (hyp(f.x - b.x, f.z - b.z) > BUILDINGS.cannon.near) { let v = f.champ || f.siege ? 3 : 1; for (const o of near) if (o !== f && hyp(o.x - f.x, o.z - f.z) < T.blast) v++; if (v > top) { top = v; best = f; } } if (!best) { b.cd = 0.3; continue; } const bx = best.x, bz = best.z; for (const f of near) if (hyp(f.x - bx, f.z - bz) < T.blast * (T.shells > 1 ? 1.5 : 1)) hurt(f, T.dmg * 0.75 * (T.pierce && (f.champ || f.siege) ? T.pierce : 1)); }
      else if (b.type === 'frost' || b.type === 'bell') for (const f of near) { hurt(f, T.dmg); f.slow = T.hold || 2; f.k = f.champ ? 0.8 : T.slow; }
      else if (b.type === 'mirror') for (const f of near.slice(0, Math.ceil(T.pierce * 0.6))) hurt(f, T.dmg); else if (b.type === 'ember') for (const f of near) { hurt(f, T.dmg); if (T.burn) { f.burn = 3; f.burnBy = T.burn; } } else if (b.type === 'kennel') for (const f of near.slice(0, T.hounds)) hurt(f, T.dmg * 0.8);
    }
    men.forEach((m, i) => {
      const o = men[1 - i]; if (m.down) { m.lie += dt; if (!o.down && m.lie > RISE.after) { m.lie = m.down = 0; m.hp = 50; shrine.hp -= SHRINE.hp[0] * RISE.cost; return; } if (!o.down && hyp(o.x - m.x, o.z - m.z) < 2.2) { m.down += dt; if (m.down > 2) { m.down = 0; m.hp = 40; } } return; } if (m.hp <= 0) { m.down = 0.01; m.lie = 0; return; } if (hyp(m.x, m.z) < AURA.range) m.hp = Math.min(100, m.hp + AURA.heal * dt); if (m.hp < P.flee) m.rest = true; if (m.hp > 70) m.rest = false;
      if (hush > 0 && t % 14 < 6) return; // walking to the rings
      m.think -= dt; if (o.down) m.foe = { x: o.x, z: o.z, mate: true, hp: 1 }; else if (m.think <= 0 || !m.foe || m.foe.hp <= 0) { m.think = P.think; let best = 1e9; m.foe = null; for (const f of foes) { const c = hyp(f.x - m.x, f.z - m.z) + hyp(f.x, f.z) * 0.8 + (o.foe === f && !f.champ ? 14 : 0); if (hyp(f.x, f.z) < 27 && c < best) { best = c; m.foe = f; } } }
      if (m.rest && !o.down) m.foe = null; const f = m.foe, dx = (f ? f.x : i * 6 - 3) - m.x, dz = (f ? f.z : 4) - m.z, d = hyp(dx, dz) || 1; if (d > 2) { m.x += dx / d * 5.5 * dt; m.z += dz / d * 5.5 * dt; } else if (f && !f.mate) f.hp -= P.dps * dt;
    });
    for (let i = foes.length - 1; i >= 0; i--) if (foes[i].hp <= 0) foes.splice(i, 1);
    if (shrine.hp <= 0 || men.every((m) => m.down)) return { won: false, t, wave, why: shrine.hp <= 0 ? 'shrine' : 'fell', shrine: 0, lost: B.filter((b) => b.hp <= 0).length, of: B.length };
    if (wave === 6 && !foes.length && !queue.length) break;
  }
  return { won: t < 420, t, wave, shrine: shrine.hp / SHRINE.hp[0], men: men.map((m) => m.hp), lost: B.filter((b) => b.hp <= 0).length, of: B.length };
}
export const cost = (l) => l.reduce((a, [, type, tier]) => a + spent(type, tier), 0);
export function rate(n, layout, skill, runs = 60) { const o = { win: 0, t: 0, shrine: 0, lost: 0, fell: 0 }; for (let i = 1; i <= runs; i++) { const r = raid(n, layout, skill, i); o.win += r.won; o.fell += r.why === 'fell'; o.t += r.t; o.shrine += r.shrine; o.lost += r.lost / r.of; } return { win: o.win / runs, t: o.t / runs, shrine: o.shrine / runs, lost: o.lost / runs, fell: o.fell / runs }; }
if (typeof process !== 'undefined' && process.argv[1]?.endsWith('sim.mjs')) {
  const pc = (v) => (Math.round(v * 100) + '%').padStart(5); let ok = true;
  console.log('raid layout      scrap  players   won  minutes  shrine left  buildings lost');
  for (const n of [1, 2, 3]) for (const kind of Object.keys(LAYOUTS[n])) for (const skill of ['weak', 'average', 'good']) { const L = LAYOUTS[n][kind], r = rate(n, L, skill); console.log(` ${n}   ${kind.padEnd(11)} ${String(cost(L)).padStart(5)}  ${skill.padEnd(8)}${pc(r.win)}  ${(r.t / 60).toFixed(1).padStart(6)}  ${pc(r.shrine).padStart(10)}  ${pc(r.lost).padStart(12)}   ${pc(r.fell)} both fell`);
    if (n === 3 && skill === 'average' && (kind === 'careless' || kind.startsWith('only-') ? r.win > 0.25 : kind === 'thoughtful' && (r.win < 0.85 || r.shrine > 0.97))) ok = false; if (n < 3 && skill === 'average' && kind === 'thoughtful' && r.win < 0.9) ok = false; }
  if (process.argv.includes('--economy')) { let s = START_SCRAP, e = 0; console.log('\nregion  scrap in  base spend  scrap kept  essence in  upgrades owned'); for (const r of REGIONS) { s += r.scrapIn - r.scrapOut; e += r.essenceIn; console.log(`${String(r.region).padStart(4)}${String(r.scrapIn).padStart(11)}${String(r.scrapOut).padStart(12)}${String(s).padStart(12)}${String(r.essenceIn).padStart(12)}${pc(Math.min(1, e / ALL_UPGRADES)).padStart(14)}`); } }
  console.log(ok ? 'BALANCE OK' : 'BALANCE OFF: raid 3 should beat a careless base and leave a thoughtful one standing but hurt'); process.exit(ok ? 0 : 1);
}
