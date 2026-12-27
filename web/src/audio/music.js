// The score. One clock, one key (D Dorian), one melody. Layers share the clock, so any mix of them stays in time.
// The melody is broken in the world: exploration plays it with notes missing, and every seal you light puts some back. It is only whole once Vael is free.
const STEP = 60 / 84 / 4, BAR = 16; // seconds per sixteenth
const TUNE = [ // [eighth, note, length in eighths], four bars each
  [[0, 69, 4], [4, 74, 2], [6, 76, 2], [8, 77, 4], [12, 76, 2], [14, 72, 2], [16, 74, 6], [22, 69, 2], [24, 67, 4], [28, 69, 4]],
  [[0, 69, 4], [4, 74, 2], [6, 76, 2], [8, 79, 4], [12, 77, 2], [14, 76, 2], [16, 74, 4], [20, 72, 2], [22, 69, 2], [24, 74, 8]],
], RETURN = [0, 7, 4, 2, 9, 1, 5, 8, 3, 6]; // the order in which missing notes come back
const CH = { Dm: [50, 57, 62, 65], F: [53, 57, 60, 65], G: [55, 59, 62, 67], Am: [57, 60, 64, 69], C: [48, 55, 60, 64], Bb: [46, 53, 58, 62], Gm: [43, 50, 58, 62], A: [45, 52, 57, 61] };
const LIGHT = [['Dm', 'F', 'G', 'Am'], ['Dm', 'C', 'F', 'Dm']], DARK = [['Dm', 'Bb', 'Gm', 'A'], ['Dm', 'Bb', 'C', 'Dm']];
const FIT = { Bb: { 76: 77, 64: 65 }, Gm: { 76: 74 }, A: { 72: 73, 60: 61, 77: 76 } }; // keeps the tune sweet over the dark chords
export function createMusic(E) {
  const L = { calm: E.layer(), tune: E.layer(), fight: E.layer(), raid: E.layer(), boss: E.layer() }, level = {}; for (const k in L) level[k] = 0; let step = 0, next = 0, whole = 0.4;
  const set = (k, v, up = 0.7, down = 1.8) => { if (Math.abs(level[k] - v) < 0.01) return; L[k].gain.setTargetAtTime(v, E.ctx.currentTime, v > level[k] ? up : down); level[k] = v; };
  const st = { mode: 'calm', phase: 1, heat: 0.5, cave: false, title: false, whole: 0.4 };
  const heard = (k) => level[k] > 0.01 || (E.ctx.currentTime < (quiet[k] || 0)), quiet = {};
  function sing(inst, dark, part, s, t, layer, vol, shift, share = 1) { if (s % 2) return; const e = s / 2, i = TUNE[part].findIndex((n) => n[0] === e); if (i < 0 || RETURN.indexOf(i) >= Math.ceil(share * 10)) return; const [, m, len] = TUNE[part][i], c = (dark ? DARK : LIGHT)[part][Math.floor(e / 8)]; E.note(inst, ((dark && FIT[c]?.[m]) || m) + shift, t, vol, layer, len * STEP * 2); }
  function play(k, t) {
    const s = k % 64, b = Math.floor(s / BAR), q = s % BAR, eight = Math.floor(k / 64), part = eight % 2, bar = Math.floor(k / BAR), dark = st.mode === 'raid' || st.mode === 'boss', chord = CH[(dark ? DARK : LIGHT)[part][b]], hum = 0.85 + Math.random() * 0.3, late = Math.random() * 0.008, T = t + late;
    if (heard('calm')) {
      if (q === 0) chord.slice(0, 3).forEach((m, i) => E.note('pad', m + (i ? 0 : -0), t + i * 0.02, i ? 0.6 : 0.8, L.calm, 2.9, (i - 1) * 0.35));
      const busy = eight % 4 !== 2; if (busy && [0, 6, 10].includes(q) && Math.random() < 0.8) E.note('harp', chord[[0, 2, 3][[0, 6, 10].indexOf(q)]] + 12, T, 0.42 * hum, L.calm, 0, 0.25); if (st.cave && q % 4 === 0) E.note('tick', 74 + (q % 8 ? 5 : 0), t, 0.5, L.calm, 0, q % 8 ? 0.5 : -0.5); if (st.cave && s === 0) E.note('low', 38, t, 0.5, L.calm);
    }
    if (heard('tune')) { const turn = eight % 4; if (turn === 1 || (st.title && turn !== 2)) sing('bell', false, part, s, T, L.tune, 0.75, 0, st.whole); if (turn === 3) { sing('voice', false, part, s, T, L.tune, 0.7, 0, st.whole); if (st.whole > 0.95) sing('harp', false, part, s, T, L.tune, 0.5, -12, 1); } }
    if (heard('fight')) { const root = chord[0] > 52 ? chord[0] - 24 : chord[0] - 12, h = st.heat;
      if ([0, 3, 6, 8, 11, 14].includes(q)) E.note('bow', root + (q === 6 || q === 14 ? 7 : q === 11 ? 12 : 0), T, (q ? 0.7 : 0.95) * hum, L.fight, 0.3); if (q === 0 || q === 6 || (q === 11 && b % 2)) E.note('boom', 38, t, q ? 0.7 : 0.95, L.fight); if (q === 4 || q === 12) E.note('tom', 50, T, 0.8 * hum, L.fight, 0, 0.2); if (b === 3 && q > 12) E.note('tom', 46 + q % 3 * 3, T, 0.6, L.fight, 0, (q - 14) * 0.4); if (q % 2 === 0) E.note('shake', 74, T, (q % 4 ? 0.9 : 0.5) * hum, L.fight, 0, -0.3); if (q === 0) E.note('strings', chord[2], t, 0.42, L.fight, 2.6, -0.2); if (h > 0.5) sing('strings', false, part, s, T, L.fight, 0.62, -12); }
    if (heard('raid')) { const root = chord[0] > 45 ? chord[0] - 12 : chord[0], h = st.heat;
      if (q === 0) { E.note('low', root, t, 0.8, L.raid, 2.7); E.note('voice', chord[2], t, 0.42, L.raid, 2.6, -0.3); E.note('voice', chord[3], t + 0.03, 0.34, L.raid, 2.6, 0.3); } if (q === 0 || q === 10) E.note('boom', 36, t, q ? 0.65 : 1, L.raid); if (q === 3 && b % 2) E.note('boom', 36, t, 0.5, L.raid); if (h > 0.25 && [4, 7, 12, 15].includes(q)) E.note('tom', 48, T, 0.62 * hum, L.raid, 0, 0.25); if (h > 0.5 && q % 2 === 0) E.note('bow', root + 12 + (q === 14 ? 3 : 0), T, 0.55 * hum, L.raid, 0.22); if (h > 0.75 && q % 4 === 2) E.note('shake', 74, T, 1, L.raid, 0, 0.3); sing('strings', true, part, s, T, L.raid, 0.5 + h * 0.25, -12); if (b === 3 && q === 8 && h > 0.5) E.note('rise', 62, t, 0.35, L.raid); }
    if (heard('boss')) { const root = chord[0] > 45 ? chord[0] - 12 : chord[0], p = st.phase;
      if (q === 0) { E.note('low', root, t, 0.9, L.boss, 2.7); E.note('strings', chord[1], t, 0.5, L.boss, 2.7, -0.3); E.note('strings', chord[3], t, 0.45, L.boss, 2.7, 0.3); }
      if (p === 1) { if ([0, 6, 12].includes(q)) E.note('boom', 36, t, q ? 0.6 : 1, L.boss); if (q % 2 === 0) E.note('harp', chord[[0, 1, 2, 3, 2, 1, 2, 3][q / 2]] + 12, T, 0.4 * hum, L.boss, 0, Math.sin(q) * 0.5); sing('voice', true, part, s, T, L.boss, 0.8, 0); if (q === 14) E.note('tom', 48, T, 0.6, L.boss); }
      if (p === 2) { if (q === 0 || q === 2) E.note('boom', 34, t, q ? 0.5 : 0.75, L.boss); if (q % 4 === 0) E.note('tick', 74, t, 0.8, L.boss, 0, q % 8 ? 0.6 : -0.6); sing('voice', true, part, s, T, L.boss, 0.7, 0); if (q % 8 === 4) E.note('bell', chord[3] + 12, T, 0.5, L.boss, 0, 0.4); }
      if (p === 3) { E.note('bow', root + ([0, 0, 12, 0, 7, 0, 12, 0][q % 8]), T, (q % 4 ? 0.62 : 0.95) * hum, L.boss, 0.16); if ([0, 3, 6, 10, 12].includes(q)) E.note('boom', 38, t, q ? 0.75 : 1, L.boss); if ([4, 12].includes(q) || (b === 3 && q > 7)) E.note('tom', 50 + (q % 3) * 2, T, 0.85, L.boss, 0, (q % 5) / 5 - 0.4); if (q % 2 === 0) E.note('shake', 74, T, 1, L.boss, 0, -0.3); sing('strings', true, part, s, T, L.boss, 0.85, 0); sing('voice', true, part, s, T, L.boss, 0.55, 0); } }
  }
  return { state: st, L, STEP,
    // Call often. `ahead` is how far to write, so a slow frame never leaves a gap.
    update(ahead = 0.35) {
      const m = st.mode, was = { ...level }; set('calm', { calm: 0.85, fight: 0.28, raid: 0, boss: 0, hush: 0.25 }[m]); set('tune', { calm: 0.85, hush: 0 }[m] || 0, 1.2, 0.8); set('fight', m === 'fight' ? 0.85 : 0, 0.35, 1.6); set('raid', m === 'raid' ? 0.95 : 0, 0.8, 1.6); set('boss', m === 'boss' ? 1 : 0, 0.5, 2); for (const k in level) if (level[k] < was[k]) quiet[k] = E.ctx.currentTime + 6;
      const now = E.ctx.currentTime; if (next < now - 0.2) { next = now + 0.06; } while (next < now + ahead) { play(step, next); step++; next += STEP; }
    },
    // A seal answers with the next few notes of the melody.
    phrase(i, vol = 1) { const n = TUNE[i % 2].slice(i % 2 ? 0 : 0, 5 + Math.min(5, i)); const t = E.ctx.currentTime + 0.05; for (const [e, m] of n) E.note('bell', m, t + e * 0.115, vol, L.stinger ||= E.layer(1)); } };
}
