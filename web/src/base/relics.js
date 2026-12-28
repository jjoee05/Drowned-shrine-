// Relics come from secrets. Each player carries one. They change how you play rather than adding a number, and most reward helping each other.
export const RELICS = [
  { id: 'tidecharm', name: 'Tide Charm', text: 'A block sends every spire’s lightning at your attacker' },
  { id: 'twinthread', name: 'Twin Thread', text: 'While you two stand close, both of you slowly heal' },
  { id: 'moonlens', name: 'Moon Lens', text: 'Defences hit 20% harder while you stand by the Heart', mod: {} },
  { id: 'ferrycoin', name: 'Ferry Coin', text: 'The first time you would fall in each place, you stand back up' },
  { id: 'hollowbell', name: 'Hollow Bell', text: 'A heavy blow that fells a foe slows all others near' },
  { id: 'rootring', name: 'Root Ring', text: 'Dodging mends the nearest building or heals you a little' },
  { id: 'glasseye', name: 'Glass Eye', text: 'For two seconds after a block you hit 35% harder, otherwise 10% softer', mod: { melee: -0.1 } },
  { id: 'emptylantern', name: 'Empty Lantern', text: 'Mana returns 50% faster below half health', low: { mana: 0.5 } },
];
const BY = Object.fromEntries(RELICS.map((r) => [r.id, r]));
export function createRelics(game, base) {
  const D = () => game.save.data, saved = [false, false], worn = (p) => D().worn?.[p.index] || null, has = (p, id) => worn(p) === id && owned().includes(id); let pulse = 0;
  // The n-th secret found gives the n-th relic, so the order of discovery never matters.
  const owned = () => RELICS.slice(0, (D().secrets || []).length).map((r) => r.id);
  for (const p of game.players) { const before = p.mod; if (!before) continue; p.mod = (name, b = 1) => { let v = before(name, b); const r = BY[worn(p)]; if (r && has(p, r.id)) v += (r.mod?.[name] || 0) + (r.low?.[name] && p.hp < p.maxHp / 2 ? r.low[name] : 0) + (r.id === 'glasseye' && name === 'melee' && game.time < p.glassy ? 0.45 : 0); return v; }; }
  const E = game.events, fx = () => game.combat.fx;
  E.on('block', ({ target, hit }) => { const s = hit?.source; if (target?.kind !== 'player') return; if (has(target, 'glasseye')) { target.glassy = game.time + 2; fx().burst('glass', { x: target.pos.x, y: target.pos.y + 1.2, z: target.pos.z }, { count: 0.4 }); } if (!has(target, 'tidecharm') || game.time < (target.charmed || 0) || !s?.alive || s.team !== 'enemy') return; target.charmed = game.time + 1.2; let n = 0; for (const b of base.buildings.built) if (b.type === 'bolt' && b.ready && !b.ruined && b.at.distanceTo(s.pos) < 30) { b.fire = 1; n++; fx().beam({ x: b.at.x, y: b.at.y + 3, z: b.at.z }, s.pos, { color: 'stormbinder', width: 0.2, jitter: 0.6, life: 0.25 }); } game.entities.damage(s, { amount: 14 + n * 14, source: target, type: 'storm', knock: 1, parryable: false }); });
  E.on('hit', ({ target }) => { if (target.kind === 'player' && target.hp <= 0 && !saved[target.index] && has(target, 'ferrycoin')) { saved[target.index] = true; target.hp = target.maxHp * 0.35; target.invuln = 1.6; fx().burst('heal', target.pos, { count: 2.5 }); fx().ring(target.pos, { color: 'safe', radius: 5, life: 0.6 }); game.ui.say?.('The Ferry Coin is spent'); } });
  E.on('death', ({ target, hit }) => { const p = hit?.source?.kind === 'player' ? hit.source : hit?.source?.player; if (target.team !== 'enemy' || !p || p.state !== 'heavy' || !has(p, 'hollowbell')) return; fx().ring(target.pos, { color: 'moon', radius: 8, life: 0.7 }); for (const e of game.entities.near(target.pos, 8, 'enemy')) game.combat.status.slow(e, 0.45, 2.5); });
  E.on('scene:enter', () => { saved[0] = saved[1] = false; });
  const was = ['', ''];
  return {
    RELICS, owned, worn: (i) => worn(game.players[i]), info: (id) => BY[id],
    wear(i, id) { if (!owned().includes(id)) return false; D().worn ||= [null, null]; if (D().worn[1 - i] === id) D().worn[1 - i] = null; D().worn[i] = D().worn[i] === id ? null : id; game.save.write(); E.emit('base:relic', { player: game.players[i], relic: id }); return true; },
    mod(name) { if (name !== 'defence') return 1; for (const p of game.players) if (has(p, 'moonlens') && !p.downed && game.flow.state === 'home' && Math.hypot(p.pos.x - (base.heart.e?.pos.x || 0), p.pos.z - (base.heart.e?.pos.z || 0)) < 7) return 1.2; return 1; },
    update(dt) {
      const [a, b] = game.players; pulse -= dt; if (pulse <= 0) { pulse = 0.5; if ((has(a, 'twinthread') || has(b, 'twinthread')) && !a.downed && !b.downed && a.pos.distanceTo(b.pos) < 4) for (const p of game.players) if (p.hp < p.maxHp) { p.hp = Math.min(p.maxHp, p.hp + 1.5); fx().burst('aura', { x: p.pos.x, y: p.pos.y + 1, z: p.pos.z }, { color: 'safe' }); } }
      for (const p of game.players) { if (p.state === 'dodge' && was[p.index] !== 'dodge' && has(p, 'rootring')) { let best = null, d = 9; for (const q of base.buildings.built) if (!q.ruined && q.e.hp < q.e.maxHp && q.at.distanceTo(p.pos) < d) { d = q.at.distanceTo(p.pos); best = q; } if (best) { best.e.hp = Math.min(best.e.maxHp, best.e.hp + 14); fx().burst('heal', best.at, { count: 0.5 }); } else p.hp = Math.min(p.maxHp, p.hp + 2); } was[p.index] = p.state; }
    },
  };
}
