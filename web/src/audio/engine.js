// The mixer: buses, one shared echo of a stone hall, a limiter, and a fixed number of voices.
import { BANK } from './bank.js'; import { SR, rand } from './dsp.js';
const MAX_FX = 14, MAX_NOTES = 18;
export function createEngine(ctx) {
  const gain = (v, to) => { const g = ctx.createGain(); g.gain.value = v; g.connect(to); return g; };
  const limit = ctx.createDynamicsCompressor(); Object.assign(limit.threshold, { value: -9 }); limit.knee.value = 6; limit.ratio.value = 20; limit.attack.value = 0.002; limit.release.value = 0.18; const trim = gain(1.1, ctx.destination); limit.connect(trim);
  const master = gain(0.8, limit), fx = gain(0.9, master), duck = gain(1, master), bright = ctx.createBiquadFilter(), deep = ctx.createBiquadFilter(), music = gain(0.7, deep), echo = ctx.createConvolver(), send = ctx.createGain(); send.connect(echo); echo.connect(gain(0.55, master));
  Object.assign(bright, { type: 'highshelf' }); bright.frequency.value = 2200; bright.gain.value = 5; deep.type = 'lowshelf'; deep.frequency.value = 110; deep.gain.value = -3; deep.connect(bright); bright.connect(duck); // a television is thin at the top and loose at the bottom
  { const n = Math.floor(ctx.sampleRate * 2.6), ir = ctx.createBuffer(2, n, ctx.sampleRate), r = rand(5); for (let c = 0; c < 2; c++) { const d = ir.getChannelData(c); let y = 0; for (let i = 0; i < n; i++) { const t = i / n; y += ((r() * 2 - 1) - y) * (0.6 - 0.45 * t); d[i] = y * (1 - t) ** 3.2 * Math.min(1, i / 400) * 0.6; } } echo.buffer = ir; }
  const store = {}, live = [], notes = [], last = {}; let count = 0;
  const load = (n, v, data) => { const b = ctx.createBuffer(1, data.length, SR); b.copyToChannel(data, 0); (store[n] ||= [])[v] = b; count++; };
  const reap = (list) => { const t = ctx.currentTime; for (let i = list.length - 1; i >= 0; i--) if (list[i].end < t) list.splice(i, 1); };
  function room(list, max, pri) { reap(list); if (list.length < max) return true; let k = -1; for (let i = 0; i < list.length; i++) if (list[i].pri <= pri && (k < 0 || list[i].pri < list[k].pri || (list[i].pri === list[k].pri && list[i].end < list[k].end))) k = i; if (k < 0) return false; const v = list[k]; v.g.gain.setTargetAtTime(0, ctx.currentTime, 0.012); try { v.src.stop(ctx.currentTime + 0.06); } catch {} list.splice(k, 1); return true; }
  function voice(buf, { vol, pan = 0, rate = 1, at = ctx.currentTime, wet = 0, to, loop = false, len = 0, attack = 0 }) {
    const src = ctx.createBufferSource(), g = ctx.createGain(); src.buffer = buf; src.playbackRate.value = rate; src.loop = loop; let out = g; src.connect(g); g.gain.value = vol; if (attack) { g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(vol, at + attack); } const dur = buf.duration / rate;
    if (len && len < dur) { g.gain.setValueAtTime(vol, at + len); g.gain.setTargetAtTime(0, at + len, 0.09); } let p = null; if (pan !== 0 || loop) { p = ctx.createStereoPanner(); p.pan.value = Math.max(-1, Math.min(1, pan)); g.connect(p); out = p; } out.connect(to); if (wet) { const w = ctx.createGain(); w.gain.value = wet; out.connect(w); w.connect(send); }
    const end = loop ? Infinity : at + (len ? Math.min(dur, len + 0.6) : dur); src.start(at); if (len) src.stop(end + 0.05); return { src, g, p, end };
  }
  const api = {
    ctx, load, store, live, notes, get count() { return count; }, get voices() { reap(live); reap(notes); return live.length + notes.length; },
    // semis shifts pitch, v picks a version, otherwise both vary a little so nothing repeats exactly.
    play(name, { vol = 1, pan = 0, semis = null, v = null, delay = 0, stretch = 0 } = {}) {
      const b = BANK[name], s = store[name]; if (!b || !s) return false; const t = ctx.currentTime; if (delay === 0 && t - (last[name] ?? -9) < b.gap) return false; if (vol * b.g < 0.006) return false;
      const buf = s[v ?? Math.floor(Math.random() * b.n)] || s.find(Boolean); if (!buf || !room(live, MAX_FX, b.pri)) return false; last[name] = t + delay;
      const o = voice(buf, { vol: b.g * vol * (semis === null && b.n > 1 ? 0.88 + Math.random() * 0.24 : 1), pan, rate: stretch ? buf.duration / stretch : semis !== null ? 2 ** (semis / 12) : b.n > 1 ? 0.95 + Math.random() * 0.1 : 1, at: t + delay, wet: b.wet, to: fx }); o.pri = b.pri; live.push(o); return true;
    },
    loop(name, pan = 0) { const b = BANK[name], buf = store[name]?.[0]; if (!buf) return null; const o = voice(buf, { vol: 0, pan, loop: true, to: fx, wet: 0.05, rate: 1 + pan * 0.03 }); return { set(v, tau = 0.8) { o.g.gain.setTargetAtTime(v * b.g, ctx.currentTime, tau); }, stop() { o.src.stop(); } }; },
    // One note of the score, from the nearest recording.
    note(inst, midi, at, vol, to, len = 0, pan = 0) {
      let best = null, d = 99; for (const n in store) if (n.startsWith('i.' + inst) && BANK[n] && /^\d*$/.test(n.slice(2 + inst.length))) { const q = Math.abs(BANK[n].root - midi); if (q < d) { d = q; best = n; } } if (!best || !store[best][0] || !room(notes, MAX_NOTES, 1)) return; const b = BANK[best]; const o = voice(store[best][0], { vol: b.g * vol, pan, rate: 2 ** ((midi - b.root) / 12), at, wet: b.wet, to, len }); o.pri = 1; notes.push(o);
    },
    layer: (v = 0) => gain(v, music),
    duck(depth = 0.45, sec = 0.9) { const t = ctx.currentTime; duck.gain.cancelScheduledValues(t); duck.gain.setTargetAtTime(depth, t, 0.02); duck.gain.setTargetAtTime(1, t + 0.12, sec / 3); },
    volumes(m, mu, ef) { const t = ctx.currentTime; master.gain.setTargetAtTime(m, t, 0.05); music.gain.setTargetAtTime(mu, t, 0.05); fx.gain.setTargetAtTime(ef, t, 0.05); },
  };
  return api;
}
