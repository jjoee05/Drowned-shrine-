// Sound and music (job 9). Listens to events and the game's state; nothing else needs to call it. See README.md.
import { createEngine } from './engine.js'; import { createMusic } from './music.js'; import { scale } from './bank.js';
const CLASS = { stormbinder: 'storm', bonesinger: 'bone', glasswright: 'glass', tidecaller: 'tide' }, IMPACT = { storm: 'imp.storm', spirit: 'imp.spirit', glass: 'imp.glass', tide: 'imp.tide' };
const PUZZLE = { bell: 'p.bell', stage: 'p.stage', chime: 'p.note', match: 'p.note', whole: 'p.stage', solved: 'p.stage', comet: 'p.note', stone: 'p.stone', seat: 'p.stone', touch: 'p.soft', grab: 'p.soft', take: 'p.soft', pick: 'p.soft', turn: 'p.grind', grind: 'p.grind', drop: 'p.down', leave: 'p.down', lost: 'p.down', dull: 'p.wrong', wrong: 'p.wrong', shadow: 'p.spirit', spirit: 'p.spirit', arrive: 'p.spirit', pump: 'p.water', tide: 'p.water', gate: 'p.stone', beam: 'p.soft', tick: 'ui.move', splash: 'splash' };
const UI = { move: 'ui.move', accept: 'ui.accept', back: 'ui.back', deny: 'ui.deny', open: 'ui.open', ready: 'ui.ready', learn: null, taught: 'ui.taught', results: 'secret' }, SWING = /^(attack|heavy|finish|sweep|break|quake|dash|plunge|lunge)/;
export function create(game) {
  let E = null, M = null, loops = null, worker = null, tryAt = 0, slow = 0, fightHold = 0, boss = null, bossPhase = 1, won = 0, birdIn = 4, wet = 0, streak = 0, streakAt = -9, ultWas = [false, false]; const walk = game.players.map((p) => ({ x: 0, z: 0, d: 0, state: '', id: -1, foot: 0 })), log = game.audioLog || null, set = () => game.save.data.settings || {};
  const now = () => performance.now() / 1000;
  function begin() {
    if (E || (game.test && !game.audioTest)) return; const Ctx = window.AudioContext || window.webkitAudioContext; if (!Ctx) return; let ctx; try { ctx = new Ctx({ latencyHint: 'interactive' }); } catch { return; } E = createEngine(ctx); M = createMusic(E); api.engine = E; api.music = M;
    worker = new Worker(new URL('./worker.js', import.meta.url), { type: 'module' }); worker.onmessage = ({ data }) => { if (data.done) { worker.terminate(); worker = null; } else E.load(data.n, data.v, data.o); }; worker.onerror = (e) => console.warn('sound worker', e.message); ctx.resume?.(); volumes();
  }
  const wake = () => { begin(); if (E && E.ctx.state === 'suspended') E.ctx.resume(); }; addEventListener('keydown', wake); addEventListener('pointerdown', wake);
  document.addEventListener('visibilitychange', () => { if (E) document.hidden ? E.ctx.suspend() : E.ctx.resume(); });
  const volumes = () => { const s = set(); E.volumes(s.master ?? 0.8, (s.music ?? 0.7) * (game.paused ? 0.45 : 1), s.effects ?? 0.9); };
  // Left half of the screen is player 1, so their sounds lean left; the direction from the camera moves them further.
  function place(pos) {
    let i = 0, d = Infinity; for (const p of game.players) { const q = Math.hypot(p.pos.x - pos.x, p.pos.z - pos.z); if (q < d) { d = q; i = p.index; } } const p = game.players[i], a = Math.atan2(pos.x - p.pos.x, pos.z - p.pos.z) - game.cameras.rigs[i].yaw - Math.PI; return { vol: 1 / (1 + (d / 13) ** 2), pan: (i ? 0.25 : -0.25) - Math.sin(a) * 0.4 * Math.min(1, d / 4) };
  }
  function at(name, pos, o = {}) { if (!name) return; log?.push(name); if (!E) return; const q = pos ? place(pos) : { vol: 1, pan: 0 }; E.play(name, { ...o, vol: (o.vol ?? 1) * q.vol, pan: o.pan ?? q.pan }); }
  const mine = (name, p, o = {}) => at(name, null, { pan: p ? (p.index ? 0.28 : -0.28) : 0, ...o }), on = (n, f) => game.events.on(n, f), duck = (d, s) => E?.duck(d, s);
  // --- fighting
  on('hit', ({ target, hit }) => {
    if (target.kind === 'player') { mine('hurt', target, { vol: 0.7 + Math.min(0.5, hit.amount / 60) }); return; } const w = hit.weight ?? (hit.amount > 30 ? 2.4 : hit.amount > 14 ? 1.4 : 0.8), near = target.pos;
    if (target.team === 'build') { at(target.kind === 'shrine' || target.kind === 'heart' ? 'heart' : 'hit.mid', near, { vol: 0.7 }); return; } if (w < 0.6 && Math.random() < 0.4) return;
    at(/hound|knight/.test(target.kind) ? 'hit.brass' : w > 2 ? 'hit.heavy' : w > 1.2 ? 'hit.mid' : 'hit.light', near, { vol: Math.min(1.2, 0.6 + w * 0.25) }); if (w > 2 && /hound|knight/.test(target.kind)) at('hit.heavy', near, { vol: 0.8 }); if (IMPACT[hit.type]) at(IMPACT[hit.type], near, { vol: 0.8, delay: 0.012 }); if (w > 2.4) duck(0.7, 0.4);
  });
  on('parry', ({ target }) => { const t = now(); streak = t - streakAt < 6 ? (streak + 1) % 4 : 0; streakAt = t; target.kind === 'player' ? mine('parry', target, { v: streak }) : at('shield', target.pos); duck(0.3, 1.3); });
  on('death', ({ target }) => { if (target.team === 'enemy' && !target.isBoss) at('freed', target.pos, { delay: 0.05 }); }); on('downed', ({ player }) => { mine('downed', player); duck(0.35, 2); }); on('revived', ({ player }) => mine('revive', player));
  on('spell', ({ player, slot }) => mine(CLASS[player.classId] + slot, player)); on('combat:slip', ({ player }) => mine('slip', player)); on('combat:open', ({ target }) => at('open', target.pos)); on('combat:finisher', ({ player }) => { mine('finisher', player); duck(0.3, 1.4); }); on('combat:woven', ({ player }) => mine('woven', player)); on('combat:flow', ({ player, level }) => { if (level > (player.flowHeard || 0)) mine('flow', player, { v: level }); player.flowHeard = level; });
  on('combat:combo', ({ id }) => { at(id === 'resonance' ? 'resonance' : 'combo'); duck(0.4, 1.4); });
  // --- the drowned
  on('enemies:tell', ({ enemy }) => at('tell', enemy.pos, { vol: 1.3 })); on('enemies:warn', ({ player, dir }) => mine('warn', player, { pan: (player.index ? 0.3 : -0.3) - Math.sin(dir) * 0.6 })); on('enemies:attack', ({ enemy }) => at(enemy.isBoss ? 'roar' : 'growl', enemy.pos, enemy.isBoss ? { vol: 0.4, semis: 3 } : {})); on('enemies:block', ({ enemy }) => at('shield', enemy.pos)); on('enemies:mend', ({ enemy }) => at('mend', enemy.pos));
  on('enemies:roar', ({ boss: b }) => { at('roar', b?.pos, { vol: 1.3 }); duck(0.3, 2); }); on('boss:start', ({ boss: b }) => { boss = b; bossPhase = 1; at('phase'); }); on('enemies:phase', ({ phase }) => { bossPhase = phase; at('phase'); duck(0.2, 2.5); }); on('enemies:gaze', ({ player }) => player && mine('gaze', player)); on('enemies:seal', ({ lit }) => { M?.phrase((lit || 1) - 1); at('p.stage'); }); on('enemies:duet', () => { at('resonance'); duck(0.25, 1.6); });
  const freed = () => { if (!boss) return; boss = null; won = 9; at('fallen'); duck(0.1, 4); }; on('enemies:fallen', freed); on('enemies:freed', freed);
  // --- puzzles and the way on
  on('puzzles:sound', ({ name, pitch, pos }) => { if (name === 'seal') return; const n = PUZZLE[name] || 'p.soft'; at(n, pos, pitch != null && /^p\.(bell|note|soft|stage)$/.test(n) ? { semis: scale(pitch) - 62, vol: 1.2 } : { vol: 1.2 }); }); on('puzzles:seal', ({ index }) => { duck(0.35, 3); M?.phrase(index || 0); at('p.stage', null, { vol: 0.6 }); }); on('puzzle:solved', () => { at('learn', null, { vol: 0.7 }); duck(0.4, 2); });
  on('exit', ({ open }) => { if (open && game.flow.state !== 'title') at('gate', null, { vol: 0.8 }); }); on('level:complete', () => at('dawn')); on('world:heal', ({ x, z }) => at('bloom', { x, z }, { vol: 1.3 })); on('world:secret', () => { at('secret'); duck(0.5, 1.5); }); on('wipe', () => { at('lost'); duck(0.15, 4); });
  on('world:bell', ({ pitch, x, z }) => at('p.bell', { x, z }, { semis: pitch ? 7 : 0, vol: 1.3 })); on('world:duet', (d) => { M?.phrase(0, 0.9); at('p.stage', d); duck(0.4, 2.5); }); on('world:rest', (d) => { at('rest', d); }); on('world:lift', ({ player }) => mine('lift', player)); on('world:sealed', () => { at('p.wrong', null, { vol: 0.7 }); }); on('world:bud', () => at('p.soft'));
  // --- home
  const where = (d) => d.pos || d.node || d.building?.node || d.building?.e?.pos || null; on('raid:start', () => { at('nightbell'); duck(0.1, 5); }); on('raid:won', () => { at('dawn'); won = 8; }); on('raid:lost', () => at('lost'));
  on('base:warn', () => at('horn')); on('base:wave', () => at('drumcall', null, { vol: 0.8 })); on('base:champion', () => { at('horn', null, { semis: -4 }); at('roar', null, { vol: 0.5, delay: 0.7 }); }); on('base:hush', (d) => at(d.on ? 'gaze' : d.good ? 'revive' : 'lost', null, { vol: 0.8 })); on('base:well', ({ index }) => at('p.note', null, { semis: scale((index || 0) * 2) - 62 })); on('base:surprise', () => at('drumcall', null, { semis: -3 }));
  on('base:knock', (d) => at('knock', d.pos, { semis: Math.min(12, Math.round((d.step || 0) / (d.of || 1) * 9)) })); on('build', (d) => { if (!game.base?.menu) at('raised', d.node); }); for (const n of ['raised', 'upgraded']) on('base:' + n, (d) => at('raised', where(d), { vol: 1.2, semis: n === 'upgraded' ? 3 : 0 })); on('base:repaired', (d) => at('knock', where(d), { vol: 1.4 })); on('base:sold', (d) => at('p.stone', where(d))); on('base:ruined', (d) => at('ruined', where(d))); on('base:heart', () => { at('heart'); }); on('base:toll', (d) => at('toll', d.pos)); on('base:perfect', () => at('resonance', null, { vol: 0.7 })); on('base:refused', ({ player }) => mine('ui.deny', player));
  on('base:learned', ({ player }) => { mine('learn', player); duck(0.4, 2); }); on('ui:upgrade', ({ player }) => mine('learn', player)); on('base:relic', ({ player }) => mine('secret', player)); on('base:cast', ({ player }) => { mine('reel', player); mine('plop', player, { delay: 0.55 }); }); on('base:bite', ({ player }) => mine('plop', player, { vol: 1.5 })); on('base:reel', ({ player }) => mine('reel', player)); on('base:fish', ({ player }) => { mine('splash', player); mine('secret', player, { vol: 0.6, delay: 0.25 }); }); for (const n of ['plant', 'harvest']) on('base:' + n, ({ player }) => mine('leaf', player));
  for (const [e, n] of [['charge', 'cannon.charge'], ['fire', 'cannon.fire'], ['hit', 'cannon.hit']]) on('base:cannon:' + e, (d) => { at(n, d.pos || d.at || null, { vol: 1.2 }); if (e !== 'charge') duck(0.5, 0.8); });
  on('ui:sound', ({ name, player }) => { if (UI[name]) mine(UI[name], player == null ? null : game.players[player]); }); on('scene:leave', () => { boss = null; won = 0; fightHold = 0; }); on('pause', () => E && volumes());

  function bodies() { // what each body does: swings, jumps, steps
    for (const p of game.players) {
      const w = walk[p.index], fresh = p.stateId !== undefined ? p.stateId !== w.id : p.state !== w.state; if (fresh || p.state !== w.state) { const s = p.state; if (fresh && SWING.test(s)) { const big = !/^attack/.test(s); mine(big ? 'swing.heavy' : 'swing.' + CLASS[p.classId], p, { delay: big ? 0.16 : 0.07 }); } else if (s !== w.state) { if (s === 'dodge') mine('dodge', p); else if (s === 'jump') mine('jump', p); else if (s === 'land') mine('land', p); } } w.state = p.state; w.id = p.stateId;
      const dx = p.pos.x - w.x, dz = p.pos.z - w.z, d = Math.hypot(dx, dz); w.x = p.pos.x; w.z = p.pos.z; if (p.grounded && p.state === 'run' && d < 2) { w.d += d; if (w.d > 2.05) { w.d = 0; const g = game.world.groundInfo?.(p.pos.x, p.pos.z), n = g ? (g.depth > 0.03 ? 'step.water' : g.grass > 0.4 && g.path < 0.5 ? 'step.grass' : 'step.stone') : 'step.grass'; mine(n, p); } } else if (p.state !== 'run') w.d = 1.2;
      const u = p.ult >= p.maxUlt; if (u && !ultWas[p.index] && p.maxUlt) mine('ultready', p); ultWas[p.index] = u;
    }
  }
  function weather(dt) { // wind, water, insects, the old machine, birds
    if (!loops) { const names = ['wind', 'water', 'insects', 'hum', 'tidehiss']; if (names.some((n) => !E.store[n])) return; loops = {}; for (const n of names) loops[n] = [E.loop(n, -0.7), E.loop(n, 0.7)]; }
    const mood = game.render?.mood || 'day', L = game.world.level, cave = mood === 'cave', night = mood === 'night' || mood === 'raid', raid = !!game.base?.raidActive, gust = game.world.wind?.gust ?? 0.4; let n = 0; const W = game.world.waterLevel; for (const p of game.players) for (let i = 0; i < 8; i++) { const a = i * 0.785, r = 5 + (i % 3) * 5; if (game.world.heightAt(p.pos.x + Math.cos(a) * r, p.pos.z + Math.sin(a) * r) < W) n++; } wet = n / 16;
    const v = { wind: cave ? 0.25 : 0.6 + gust * 0.6, water: Math.min(1, 0.15 + wet * 1.3), insects: raid || cave || L.kind === 'boss' ? 0 : night ? 1 : mood === 'dusk' ? 0.6 : 0.12, hum: cave ? 1 : L.kind === 'boss' ? 0.4 : 0, tidehiss: raid ? 1 : 0 }; for (const k in v) loops[k].forEach((l) => l.set(game.paused ? v[k] * 0.4 : v[k]));
    if ((birdIn -= dt) <= 0 && !game.paused) { birdIn = 2 + Math.random() * 6; if (raid || M.state.mode !== 'calm' || boss) return; E.play(cave ? 'drip' : night ? 'owl' : 'bird', { vol: 0.4 + Math.random() * 0.8, pan: Math.random() * 1.8 - 0.9 }); }
  }
  function score() {
    const near = game.enemies.live.some((e) => e.alive && !e.practice && game.players.some((p) => e.pos.distanceToSquared(p.pos) < 420)); if (near && game.flow.state !== 'title') fightHold = 4; const s = M.state, d = game.save.data, L = game.puzzles.live, n = L.length;
    s.mode = won > 0 ? 'calm' : boss?.alive ? 'boss' : game.base?.raidActive ? 'raid' : fightHold > 0 ? 'fight' : 'calm'; s.phase = bossPhase; s.cave = game.render?.mood === 'cave'; s.title = game.flow.state === 'title'; s.whole = d.bossesDone.length || won > 0 ? 1 : game.flow.state === 'level' && n ? 0.3 + 0.6 * L.filter((p) => p.solved).length / n : 0.3 + 0.15 * d.levelsDone.length;
    const w = game.base?.wave; s.heat = s.mode === 'raid' ? (w ? Math.min(1, (w.index || 1) / (w.of || 5) + (w.heart < 0.35 ? 0.3 : 0)) : 0.6) : Math.min(1, game.enemies.live.length / 5);
  }
  const api = { engine: null, music: null, begin,
    update(dt) {
      dt = Math.max(0, dt); const live = game.flow.state !== 'title' && !game.paused && !game.flow.busy; if (live) bodies(); if (!E) { if (game.input.players.some((p) => p.jump.down || p.attack.down || p.pause.down || p.dodge.down || p.move.x || p.move.y)) begin(); return; }
      if (E.ctx.state === 'suspended' && !document.hidden && (tryAt -= dt) <= 0) { tryAt = 0.5; E.ctx.resume().catch(() => {}); } if (won > 0) won -= dt; if (fightHold > 0) fightHold -= dt; if ((slow -= dt) <= 0) { slow = 0.25; volumes(); score(); weather(0.25); } M.update();
    } };
  return api;
}
