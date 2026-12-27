// Sounds for things that arrived after the score was finished: the held block, rain, building anywhere, great creatures, memories.
// recipes() adds to the bank (it also runs in the worker, so nothing here may touch the page). hear() listens to the game.
import { make, tone, hiss, strike, pluck, crackle, voice, sat, reverse, add, lowpass, finish, loop } from './dsp.js';
export function recipes({ def, M, thump, scale }) {
  // A held block: something heavy stopped dead. The same low wall for everyone, then what each ward is made of. Short, so a flurry stays readable.
  const wall = (o, r, v) => { thump(o, 62 + v * 5, 1.5, 0.3); hiss(o, { r, f: 1100, f1: 260, bend: 0.03, d: 0.12, g: 0.9, q: 0.7 }); strike(o, { f: 118 + v * 11, body: 'wood', d: 0.16, g: 0.7, r }); };
  const WARD = {
    storm: (o, r, v) => { strike(o, { f: 262 + v * 22, body: 'plate', d: 0.5, g: 0.8, r }); crackle(o, { r, rate: 1100, d: 0.16, g: 0.7, t: 0.01 }); },
    bone: (o, r, v) => { strike(o, { f: 176 + v * 14, body: 'wood', d: 0.34, g: 1.1, r }); voice(o, { r, f: 118, f1: 88, a: 0.01, hold: 0.05, d: 0.3, g: 0.6, breath: 0.3, shapes: [[420, 820, 2200], [300, 640, 2000]] }); },
    glass: (o, r, v) => { strike(o, { f: M([74, 77, 81][v]), body: 'glass', d: 0.55, g: 0.75 }); strike(o, { f: M([81, 84, 86][v]), body: 'chime', d: 0.4, g: 0.25, t: 0.012 }); },
    tide: (o, r, v) => { hiss(o, { r, f: 900, f1: 300, bend: 0.12, a: 0.008, d: 0.34, g: 0.9, q: 0.7 }); for (let i = 0; i < 6; i++) tone(o, { f: 280 + r() * 380, f1: 700 + v * 80 + r() * 600, bend: 0.03, d: 0.06, g: 0.2, t: 0.03 + r() * 0.2 }); },
  };
  for (const c in WARD) def('block.' + c, { g: 0.72, wet: 0.2, n: 3, pri: 3, gap: 0.05 }, (r, v) => { const o = make(0.75); wall(o, r, v); WARD[c](o, r, v); return finish(sat(o, 1.8)); });
  def('guard.up', { g: 0.26, wet: 0.2, n: 2, pri: 2, gap: 0.2 }, (r, v) => { const o = make(0.5); hiss(o, { r, f: 420, f1: 1500 + v * 200, bend: 0.08, a: 0.06, d: 0.18, g: 0.7, q: 1.2 }); tone(o, { f: M(50), a: 0.03, d: 0.35, g: 0.5, wave: 'tri' }); return finish(o); });
  // The guard gives out: a crack, pieces falling, and the floor dropping away. Must never be mistaken for a good block.
  def('guard.break', { g: 0.95, wet: 0.35, pri: 3 }, (r) => { const o = make(1.7); thump(o, 46, 1.6, 0.6); hiss(o, { r, f: 4200, f1: 300, bend: 0.06, d: 0.4, g: 1.1, q: 0.6 }); for (let i = 0; i < 11; i++) strike(o, { f: 900 + r() * 2600, body: 'glass', d: 0.18 + r() * 0.3, g: 0.4, t: 0.02 + r() ** 1.6 * 0.6 }); tone(o, { f: M(57), f1: M(44), bend: 0.22, a: 0.01, d: 0.9, g: 0.5, wave: 'tri' }); return finish(sat(o, 2)); });
  def('blast', { g: 0.55, wet: 0.3, n: 3, pri: 2, gap: 0.09 }, (r, v) => { const o = make(0.9); thump(o, 52 + v * 5, 1.3, 0.42); hiss(o, { r, f: 1700, f1: 160, bend: 0.07, d: 0.42, g: 1, q: 0.55 }); crackle(o, { r, rate: 260, d: 0.35, g: 0.4, t: 0.03 }); return finish(sat(o, 2)); });
  // Rain: a soft bed, with separate drops on leaf and stone close by, or it is only static.
  def('rain', { g: 0.26, loop: true, pri: 3 }, (r) => { const o = make(11); hiss(o, { r, f: 2300, a: 0.01, hold: 11, d: 1, g: 0.3, q: 0.45, flutter: 0.14, rate: 0.4 }); hiss(o, { r, f: 620, a: 0.01, hold: 11, d: 1, g: 0.22, q: 0.6, flutter: 0.25, rate: 0.27 }); lowpass(o, 6200); for (let i = 0; i < 520; i++) { const t = r() * 10.8, soft = 0.25 + r() ** 3; if (r() < 0.72) hiss(o, { r, f: 1500 + r() * 2600, a: 0.001, d: 0.02 + r() * 0.025, g: 0.55 * soft, q: 1.6, t }); else tone(o, { f: 520 + r() * 700, f1: 1100 + r() * 900, bend: 0.014, d: 0.035, g: 0.16 * soft, t }); } return loop(o, 2); });
  // --- building and home
  def('creak', { g: 0.4, wet: 0.2, n: 2, gap: 0.4 }, (r, v) => { const o = make(0.95); let t = 0.02; for (let i = 0; i < 17; i++) { strike(o, { f: 250 + v * 40 + i * 9 + r() * 30, body: 'wood', d: 0.05, g: 0.35 + 0.4 * Math.sin(i / 16 * Math.PI), t, r }); t += 0.024 + r() * 0.03; } strike(o, { f: 128, body: 'wood', d: 0.22, g: 1, t: 0.7, r }); thump(o, 74, 0.7, 0.14, 0.7); return finish(o); });
  def('chest', { g: 0.6, wet: 0.4, pri: 3 }, (r) => { const o = make(2.2); strike(o, { f: 300, body: 'plate', d: 0.18, g: 0.7, r }); for (let i = 0; i < 8; i++) strike(o, { f: 210 + i * 14, body: 'wood', d: 0.05, g: 0.4, t: 0.1 + i * 0.035, r }); [62, 69, 74, 77, 81].forEach((m, i) => pluck(o, { r, f: M(m), d: 1.4, g: 0.55, t: 0.42 + i * 0.07, tone: 0.8 })); return finish(o); });
  // --- the drowned
  def('clear', { g: 0.5, wet: 0.6, pri: 2 }, (r) => { const o = make(3); [[57, 0], [62, 0.16], [69, 0.34]].forEach(([m, t]) => { strike(o, { f: M(m), body: 'chime', d: 2, g: 0.5, t }); tone(o, { f: M(m), a: 0.3, d: 1.8, g: 0.14, t, vib: 0.08 }); }); hiss(o, { r, f: 700, f1: 260, bend: 1, a: 0.2, d: 1.8, g: 0.12 }); return finish(o); });
  def('champion.free', { g: 0.85, wet: 0.6, pri: 3 }, (r) => { const o = make(4); thump(o, 42, 1.3, 0.9); voice(o, { r, f: 96, f1: 146.8, bend: 0.7, a: 0.12, hold: 0.7, d: 1.6, g: 0.8, breath: 0.3, growl: 0.25, shapes: [[320, 700, 2000], [560, 1000, 2400], [420, 860, 2300]] }); [50, 57, 62, 69, 74].forEach((m, i) => strike(o, { f: M(m), body: i < 2 ? 'bell' : 'chime', d: 2.8, g: 0.45, t: 0.5 + i * 0.13 })); return finish(sat(o, 1.3)); });
  // Something vast under the ice, felt more than heard.
  def('beneath', { g: 1, wet: 0.7, pri: 3 }, (r) => { const o = make(6); for (const f of [49, 73.6]) voice(o, { r, f, f1: f * 0.8, bend: 2.4, a: 1.1, hold: 1.7, d: 2.6, g: 0.9, breath: 0.12, growl: 0.35, vib: 0.7, rate: 1.7, shapes: [[180, 420, 1200], [300, 620, 1500], [170, 400, 1100]], qf: 6 }); for (let i = 0; i < 7; i++) tone(o, { f: 900 + r() * 900, f1: 180 + r() * 120, bend: 0.05, d: 0.5, g: 0.22, t: 0.4 + r() * 3.6 }); tone(o, { f: 38, a: 1.4, hold: 1.4, d: 2.6, g: 0.6 }); return finish(sat(o, 1.5), 0.9, 0.3); });
  // --- a memory opens: struck glass running backwards into the present, then held breath
  def('memory', { g: 0.6, wet: 0.75, pri: 3, gap: 1 }, (r) => { const a = make(1.5); [62, 69, 74, 77, 81].forEach((m, i) => strike(a, { f: M(m), body: 'glass', d: 1.5, g: 0.4, t: i * 0.06 })); hiss(a, { r, f: 3400, f1: 500, bend: 0.7, d: 1.4, g: 0.16 }); reverse(a); const o = make(4.6); add(o, a, 0.8); strike(o, { f: M(62), body: 'bell', d: 2.8, g: 0.55, t: 1.5 }); [50, 57, 65].forEach((m) => tone(o, { f: M(m), a: 0.9, hold: 0.6, d: 1.6, g: 0.13, t: 1.4, wave: 'tri', vib: 0.1 })); for (let i = 0; i < 6; i++) strike(o, { f: M(scale(Math.floor(r() * 8)) + 24), body: 'chime', d: 0.8, g: 0.12, t: 1.8 + i * 0.3 }); return finish(o, 0.9, 0.2); });
}

const WARDS = { stormbinder: 'block.storm', bonesinger: 'block.bone', glasswright: 'block.glass', tidecaller: 'block.tide' };
export function hear({ game, on, at, mine, duck, mixer, score }) {
  const up = [false, false]; let rain = null;
  on('block', ({ target, hit }) => { if (target?.kind !== 'player') return; const big = Math.min(1, (hit?.amount || 10) / 40); mine(WARDS[target.classId], target, { vol: 0.75 + big * 0.5 }); if (big > 0.6) duck(0.6, 0.5); });
  on('block:break', ({ target }) => { mine('guard.break', target); duck(0.4, 1); });
  on('combat:blast', ({ x, z, radius }) => at('blast', { x, z }, { vol: 0.6 + Math.min(0.7, (radius || 2) / 6) }));
  on('enemies:land', ({ enemy, hard }) => at('body', enemy.pos, { vol: Math.min(1.3, 0.4 + (hard || 1) * 0.08) }));
  on('enemies:champion', ({ enemy, down }) => { if (!down) return; at('champion.free', enemy.pos, { vol: 1.4 }); duck(0.25, 2.5); });
  on('enemies:beneath', () => { at('beneath'); duck(0.1, 6); }); on('enemies:risen', ({ boss }) => { at('bloom', boss?.pos, { vol: 1.4 }); score()?.phrase(0); });
  // The last body falls first; the quiet note comes after it, never on top of it.
  on('encounter:clear', () => { if (!game.flow.busy) at('clear', null, { delay: 0.7 }); });
  on('story:memory', ({ x, z, seconds }) => { at('memory', { x, z }, { vol: 1.3 }); duck(0.35, Math.min(9, seconds || 5)); });
  on('base:broken', ({ pos }) => at('ruined', pos, { vol: 0.8 })); on('base:gate', ({ pos }) => at('creak', pos)); on('base:walls', () => at('raised', null, { semis: -5 })); on('base:chest', ({ player }) => mine('chest', player));
  on('base:sleep', ({ player, on: down }) => mine(down ? 'rest' : 'learn', player, { vol: 0.7 })); on('base:craft', ({ player, on: open }) => mine(open ? 'ui.open' : 'ui.back', player)); on('map:toggle', () => at('ui.open'));
  return {
    frame() { for (let i = 0; i < 2; i++) { const p = game.players[i], b = !!p?.blocking; if (b && !up[i]) mine('guard.up', p); up[i] = b; } },
    slow() {
      const E = mixer(); if (!E) return; if (!rain) { if (!E.store.rain) return; rain = [E.loop('rain', -0.75), E.loop('rain', 0.75)]; }
      const w = game.flow.state === 'title' ? 0 : game.world.weather?.rain || 0, v = Math.sqrt(w) * (game.paused ? 0.4 : 1); rain[0].set(v); rain[1].set(v);
    },
  };
}
