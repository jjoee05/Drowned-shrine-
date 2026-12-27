// A pose is a set of named numbers. This file mixes them: key tracks inside a move, and soft blends between states.
// spin turns the whole body and carries on past a full circle. power 0..1 lights the outfit.
// h: hips offset and turn. c: chest turn. n: head turn (all in character space, so the gaze stays level by itself).
// lf / rf: ankle position, turn and heel lift (+) or toe lift (-). w: palm of the weapon hand and the way the weapon points
// (wpitch 0 is forward, PI/2 is up). o: the other hand. oon 1 puts it on the shaft at ogrip; ohold 1 means it holds its own blade.
export const CHANNELS = ('hx hy hz hyaw hpitch hroll cyaw cpitch croll nyaw npitch nroll lfx lfy lfz lfyaw lfpitch rfx rfy rfz rfyaw rfpitch knee ' +
  'wx wy wz wyaw wpitch wroll mel mon mbend mtwist mcurl ox oy oz oyaw opitch oroll oel oon ohold ogrip obend otwist ocurl spin power').split(' ');
export const blank = () => Object.fromEntries(CHANNELS.map((k) => [k, 0]));
// Written out by name: about five times faster than looping over CHANNELS, and these run many times a frame.
export function copy(o, a) { o.hx = a.hx; o.hy = a.hy; o.hz = a.hz; o.hyaw = a.hyaw; o.hpitch = a.hpitch; o.hroll = a.hroll; o.cyaw = a.cyaw; o.cpitch = a.cpitch; o.croll = a.croll; o.nyaw = a.nyaw; o.npitch = a.npitch; o.nroll = a.nroll; o.lfx = a.lfx; o.lfy = a.lfy; o.lfz = a.lfz; o.lfyaw = a.lfyaw; o.lfpitch = a.lfpitch; o.rfx = a.rfx; o.rfy = a.rfy; o.rfz = a.rfz; o.rfyaw = a.rfyaw; o.rfpitch = a.rfpitch; o.knee = a.knee; o.wx = a.wx; o.wy = a.wy; o.wz = a.wz; o.wyaw = a.wyaw; o.wpitch = a.wpitch; o.wroll = a.wroll; o.mel = a.mel; o.mon = a.mon; o.mbend = a.mbend; o.mtwist = a.mtwist; o.mcurl = a.mcurl; o.ox = a.ox; o.oy = a.oy; o.oz = a.oz; o.oyaw = a.oyaw; o.opitch = a.opitch; o.oroll = a.oroll; o.oel = a.oel; o.oon = a.oon; o.ohold = a.ohold; o.ogrip = a.ogrip; o.obend = a.obend; o.otwist = a.otwist; o.ocurl = a.ocurl; o.spin = a.spin; o.power = a.power; return o; }
export function mix(o, a, b, t) { o.hx = a.hx + (b.hx - a.hx) * t; o.hy = a.hy + (b.hy - a.hy) * t; o.hz = a.hz + (b.hz - a.hz) * t; o.hyaw = a.hyaw + (b.hyaw - a.hyaw) * t; o.hpitch = a.hpitch + (b.hpitch - a.hpitch) * t; o.hroll = a.hroll + (b.hroll - a.hroll) * t; o.cyaw = a.cyaw + (b.cyaw - a.cyaw) * t; o.cpitch = a.cpitch + (b.cpitch - a.cpitch) * t; o.croll = a.croll + (b.croll - a.croll) * t; o.nyaw = a.nyaw + (b.nyaw - a.nyaw) * t; o.npitch = a.npitch + (b.npitch - a.npitch) * t; o.nroll = a.nroll + (b.nroll - a.nroll) * t; o.lfx = a.lfx + (b.lfx - a.lfx) * t; o.lfy = a.lfy + (b.lfy - a.lfy) * t; o.lfz = a.lfz + (b.lfz - a.lfz) * t; o.lfyaw = a.lfyaw + (b.lfyaw - a.lfyaw) * t; o.lfpitch = a.lfpitch + (b.lfpitch - a.lfpitch) * t; o.rfx = a.rfx + (b.rfx - a.rfx) * t; o.rfy = a.rfy + (b.rfy - a.rfy) * t; o.rfz = a.rfz + (b.rfz - a.rfz) * t; o.rfyaw = a.rfyaw + (b.rfyaw - a.rfyaw) * t; o.rfpitch = a.rfpitch + (b.rfpitch - a.rfpitch) * t; o.knee = a.knee + (b.knee - a.knee) * t; o.wx = a.wx + (b.wx - a.wx) * t; o.wy = a.wy + (b.wy - a.wy) * t; o.wz = a.wz + (b.wz - a.wz) * t; o.wyaw = a.wyaw + (b.wyaw - a.wyaw) * t; o.wpitch = a.wpitch + (b.wpitch - a.wpitch) * t; o.wroll = a.wroll + (b.wroll - a.wroll) * t; o.mel = a.mel + (b.mel - a.mel) * t; o.mon = a.mon + (b.mon - a.mon) * t; o.mbend = a.mbend + (b.mbend - a.mbend) * t; o.mtwist = a.mtwist + (b.mtwist - a.mtwist) * t; o.mcurl = a.mcurl + (b.mcurl - a.mcurl) * t; o.ox = a.ox + (b.ox - a.ox) * t; o.oy = a.oy + (b.oy - a.oy) * t; o.oz = a.oz + (b.oz - a.oz) * t; o.oyaw = a.oyaw + (b.oyaw - a.oyaw) * t; o.opitch = a.opitch + (b.opitch - a.opitch) * t; o.oroll = a.oroll + (b.oroll - a.oroll) * t; o.oel = a.oel + (b.oel - a.oel) * t; o.oon = a.oon + (b.oon - a.oon) * t; o.ohold = a.ohold + (b.ohold - a.ohold) * t; o.ogrip = a.ogrip + (b.ogrip - a.ogrip) * t; o.obend = a.obend + (b.obend - a.obend) * t; o.otwist = a.otwist + (b.otwist - a.otwist) * t; o.ocurl = a.ocurl + (b.ocurl - a.ocurl) * t; o.spin = a.spin + (b.spin - a.spin) * t; o.power = a.power + (b.power - a.power) * t; return o; }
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
