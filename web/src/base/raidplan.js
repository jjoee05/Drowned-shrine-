// What each night brings. Pure data and arithmetic, shared with sim.mjs, so the game plays exactly what was measured.
// A raid is five waves and a last one led by a champion. Waves name a path by number: 0 west, 1 east, 2 south, 3 the lake (surprise only).
export const ROSTER = { // raiders use these numbers whatever the same creature has in a level, so balance stays measured
  husk: { hp: 75, speed: 3, dps: 6.5, worth: 1 }, lanternfox: { hp: 60, speed: 4.6, dps: 5.5, worth: 1 }, wisp: { hp: 45, speed: 3.4, dps: 6, worth: 1, far: true },
  shieldbearer: { hp: 170, speed: 2.3, dps: 9, worth: 3 }, siege: { hp: 620, speed: 1.5, dps: 34, worth: 8, siege: true },
  brasshound: { hp: 70, speed: 4.2, dps: 9, worth: 2 }, mirecaller: { hp: 85, speed: 2.4, dps: 8, worth: 3, far: true }, bogknight: { hp: 200, speed: 2.1, dps: 13, worth: 4 },
};
// Points per wave: a gentle start, a breath in the middle, a hard finish. at = seconds after nightfall if nothing is cleared early.
export const SHAPE = [{ at: 6, share: 0.13, paths: 1 }, { at: 42, share: 0.17, paths: 1 }, { at: 80, share: 0.22, paths: 2 }, { at: 122, share: 0.15, paths: 1, surprise: true }, { at: 160, share: 0.2, paths: 2 }, { at: 202, share: 0.13, paths: 1, champion: true }];
// Total strength of raid n (1 is the first). Region 1 has raids 1 to 3; later regions keep climbing, more slowly than a well-spent income.
export const strength = (n) => Math.round(n <= 3 ? [0, 30, 68, 146][n]   : 146 + (n - 3) * 7.5);
export const toughness = (n) => (n <= 3 ? [1, 1, 1.15, 1.35][n] : 1.35 + (n - 3) * 0.055);
// Runners ignore the two of you and make straight for the Heart. They are why walls, frost and bells matter, and there are more of them each night.
export const RUN = 1.22; // how much faster a runner is
export const runners = (n) => Math.min(0.62, [0, 0, 0.26, 0.5][n] ?? 0.5 + n * 0.01);
const OPEN = { husk: 1, lanternfox: 1, wisp: 2, brasshound: 2, mirecaller: 3, bogknight: 3, shieldbearer: 2 };
// Until a type exists in the game, this one stands in for it.
export const STAND_IN = { siege: 'bogknight', shieldbearer: 'bogknight' };
// Siege giants outrange the spires and break walls. They are what the Moon Cannon is for: none, one, then two in raid 3.
const GIANTS = (n) => (n < 2 ? [] : n === 2 ? [4] : n < 6 ? [2, 4] : [2, 4, 5]);
// Surprises take turns, so no two nights in a row share one.
export const SURPRISES = {
  lake: { name: 'They rise from the lake', text: 'Something is climbing out of the lake', paths: [3] },
  hush: { name: 'The hush', text: 'The lights are failing. Each of you: stand in a ring of light', paths: [0, 1], split: true },
  pincer: { name: 'The pincer', text: 'Both sides at once. Split up', paths: [0, 1], burst: true },
};
const TURN = ['lake', 'hush', 'pincer'];
export const CHAMPIONS = [{ type: 'bogknight', name: 'The Toll-Keeper', hp: 900, dps: 17 }, { type: 'mirecaller', name: 'She Who Counts the Drowned', hp: 1000, dps: 16 }, { type: 'brasshound', name: 'Old Gnaw', hp: 1200, dps: 19 }, { type: 'bogknight', name: 'The Ferryman’s Son', hp: 1500, dps: 21 }];
// On home ground the shrine lifts a fallen player by itself if the other still stands, and pays for it with a little of its own strength.
export const RISE = { after: 6, cost: 0.06 };
// Standing in the shrine's own light mends players, so falling back is always a choice.
export const AURA = { range: 6.5, heal: 6 };
export const BREATH = 13; // seconds of quiet after a wave is cleared early
function seeded(s) { return () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; }; }

// plan(3) -> { n, tough, surprise, champion, waves: [{ at, spawns: [{ t, type, path }], paths: [..], count }] }
export function plan(n, pathCount = 3) {
  const r = seeded(n * 7919 + 11), total = strength(n), tough = toughness(n), pool = Object.keys(ROSTER).filter((k) => OPEN[k] <= n), kind = TURN[(n - 1) % TURN.length]; let last = -1;
  const waves = SHAPE.map((S, i) => {
    let left = Math.max(2, Math.round(total * S.share)), paths;
    if (S.surprise) paths = SURPRISES[kind].paths.filter((p) => p === 3 || p < pathCount);
    else { paths = []; const want = S.paths + (n > 2 && i > 0 ? 1 : 0), all = [...Array(pathCount).keys()].filter((p) => p !== last || want > 1); while (paths.length < Math.min(want, pathCount)) { const p = all.splice(Math.floor(r() * all.length), 1)[0]; paths.push(p); } last = paths[paths.length - 1]; }
    const spawns = [], giant = GIANTS(n).includes(i); if (giant) { spawns.push({ t: 1.5, type: 'siege', path: paths[0] }); left = Math.max(3, left - ROSTER.siege.worth); }
    const lead = pool[Math.floor(r() * pool.length)]; let t = 0, k = 0;
    while (left > 0) {
      const fits = pool.filter((p) => ROSTER[p].worth <= left); let type = i === 0 ? 'husk' : r() < 0.4 && ROSTER[lead].worth <= left ? lead : fits[Math.floor(r() * fits.length)]; if (!type) type = 'husk';
      spawns.push({ t, type, path: paths[k++ % paths.length], runner: i > 0 && !ROSTER[type].far && type !== 'bogknight' && r() < runners(n) * 1.35 }); left -= ROSTER[type].worth; t += (S.surprise && kind === 'pincer' ? 0.45 : 0.9 + r() * 0.9) * (n > 1 ? 24 / (22 + total * 0.12) : 1);
    }
    return { at: S.at, spawns, paths, count: spawns.length, surprise: S.surprise ? kind : null, champion: S.champion ? { ...CHAMPIONS[(n - 1) % CHAMPIONS.length], path: paths[0] } : null };
  });
  return { n, tough, surprise: kind, waves, champion: waves[5].champion };
}
