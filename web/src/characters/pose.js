// A pose is a set of named numbers. This file mixes them: key tracks inside a move, and soft blends between states.
// spin turns the whole body and carries on past a full circle. power 0..1 lights the outfit.
// h: hips offset and turn. c: chest turn. n: head turn (all in character space, so the gaze stays level by itself).
// lf / rf: ankle position, turn and heel lift (+) or toe lift (-). w: palm of the weapon hand and the way the weapon points
// (wpitch 0 is forward, PI/2 is up). o: the other hand. oon 1 puts it on the shaft at ogrip; ohold 1 means it holds its own blade.
export const CHANNELS = ('hx hy hz hyaw hpitch hroll cyaw cpitch croll nyaw npitch nroll lfx lfy lfz lfyaw lfpitch rfx rfy rfz rfyaw rfpitch knee ' +
  'wx wy wz wyaw wpitch wroll mel mon mbend mtwist mcurl ox oy oz oyaw opitch oroll oel oon ohold ogrip obend otwist ocurl spin power').split(' ');
export const blank = () => Object.fromEntries(CHANNELS.map((k) => [k, 0]));
export const copy = (out, a) => { for (const k of CHANNELS) out[k] = a[k]; return out; };
export const mix = (out, a, b, t) => { for (const k of CHANNELS) out[k] = a[k] + (b[k] - a[k]) * t; return out; };
export const set = (out, o) => { for (const k in o) out[k] = o[k]; return out; };
const smooth = (t) => t * t * (3 - 2 * t), EASE = {
  inOut: smooth, out: (t) => 1 - (1 - t) ** 3, in: (t) => t * t * t, snap: (t) => 1 - (1 - t) ** 4, line: (t) => t,
  hit: (t) => (t < 0.7 ? 1.06 * (t / 0.7) ** 1.7 : 1.06 - 0.06 * smooth((t - 0.7) / 0.3)), // speeds up into the blow, passes it a little, settles
};
// keys: [[time, { channel: value }, ease], ...]. Each key only names what changes; the rest carries over from the key before.
// The ease belongs to the travel into that key.
export function track(keys) {
  const out = []; let now = {}; for (const [t, o, e] of keys) { now = { ...now, ...o }; out.push({ t, o: now, e: EASE[e] || smooth }); }
  const names = [...new Set(out.flatMap((k) => Object.keys(k.o)))];
  // `base` supplies channels a key has not named yet. Writes into P.
  return (P, t, base) => {
    let i = 0; while (i < out.length - 1 && t > out[i + 1].t) i++; const a = out[i], b = out[Math.min(i + 1, out.length - 1)], k = a === b ? 1 : b.e(Math.min(1, Math.max(0, (t - a.t) / (b.t - a.t))));
    for (const n of names) { const x = a.o[n] ?? base[n], y = b.o[n] ?? base[n]; P[n] = x + (y - x) * k; }
  };
}
