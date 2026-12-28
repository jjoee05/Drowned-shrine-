// Settings live in save.data.settings. Sound reads master, music and effects from there.
const FRESH = { master: 0.8, music: 0.7, effects: 0.9, look: [1, 1], invert: [false, false], shake: 1, text: 1, quality: 0 };
const QUALITY = [{ auto: true }, { level: 0 }, { level: 3 }, { level: 6 }];
export function createSettings(game, el) {
  const get = () => { const d = game.save.data; if (!d.settings || !Array.isArray(d.settings.look) || !Array.isArray(d.settings.invert)) d.settings = { ...structuredClone(FRESH), ...(d.settings || {}), look: d.settings?.look?.length === 2 ? d.settings.look : [1, 1], invert: d.settings?.invert?.length === 2 ? d.settings.invert : [false, false] }; return d.settings; };
  const shake = game.cameras.shake; game.cameras.shake = (i, a) => shake(i, a * get().shake);
  let applied = -1, size = 0;
  function apply() { const s = get(); if (size !== s.text) { size = s.text; el.style.setProperty('--t', s.text); } const q = game.render?.quality; if (q && applied !== s.quality && !game.test) { const k = QUALITY[s.quality] || QUALITY[0]; q.auto = !!k.auto && !game.render.soft; if (k.level != null) q.level = k.level; applied = s.quality; } }
  const pct = (v) => Math.round(v * 100) + '%', slide = (o, k, step, lo, hi) => (d) => { o()[k] = Math.max(lo, Math.min(hi, Math.round((o()[k] + d * step) * 100) / 100)); };
  const rows = [
    { name: 'Everything', group: 'Sound', bar: () => get().master, text: () => pct(get().master), move: slide(get, 'master', 0.1, 0, 1) }, { name: 'Music', bar: () => get().music, text: () => pct(get().music), move: slide(get, 'music', 0.1, 0, 1) }, { name: 'Effects', bar: () => get().effects, text: () => pct(get().effects), move: slide(get, 'effects', 0.1, 0, 1) },
    ...[0, 1].flatMap((i) => [{ name: `Player ${i + 1} camera speed`, group: i ? null : 'Camera', bar: () => (get().look[i] - 0.4) / 1.6, text: () => pct(get().look[i]), move: slide(() => get().look, i, 0.1, 0.4, 2) }, { name: `Player ${i + 1} look up and down`, text: () => (get().invert[i] ? 'Reversed' : 'Normal'), move: () => { get().invert[i] = !get().invert[i]; } }]),
    { name: 'Screen shake', bar: () => get().shake, text: () => pct(get().shake), move: slide(get, 'shake', 0.25, 0, 1) },
    { name: 'Text size', group: 'Picture', text: () => ['Normal', 'Large', 'Largest'][Math.round((get().text - 1) / 0.12)], move: (d) => { get().text = 1 + 0.12 * Math.max(0, Math.min(2, Math.round((get().text - 1) / 0.12) + d)); } },
    { name: 'Picture quality', text: () => ['Automatic', 'Finest', 'Balanced', 'Fastest'][get().quality], move: (d) => { get().quality = (get().quality + d + 4) % 4; } },
  ];
  return { get, apply, rows };
}
