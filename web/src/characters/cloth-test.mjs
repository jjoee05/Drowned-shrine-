// node web/src/characters/cloth-test.mjs [label] [class,class] [state,state]
// Plays every state for every class at uneven frame rates, without drawing, and measures three things:
//   poke: how far any point of the body that should be covered sticks out through the outside of a cloth panel (cm, real drawn shapes)
//   sunk: how far any cloth point lies inside the arms, legs, trunk or head (cm, true body sizes, not the padded ones the cloth uses)
//   jump: the largest step of a cloth point in one frame, seen from the bone it hangs on (cm), and shake: how much one step differs from the next
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import { serve } from '../../../tools/serve.mjs';
const need = createRequire(import.meta.url); let pw; try { pw = need('playwright'); } catch { pw = need(execSync('npm root -g').toString().trim() + '/playwright'); }
const [label = 'now', only = '', states = ''] = process.argv.slice(2);
const s = await serve(8134), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), page = await b.newPage({ viewport: { width: 320, height: 180 } });
page.on('pageerror', (e) => console.log('ERROR', e.message, e.stack?.split('\n')[1] || ''));
await page.goto('http://localhost:8134/src/characters/viewer.html?test=1'); await page.waitForFunction(() => window.ready, null, { timeout: 90000 });
await page.evaluate(() => {
  const V = window.V, T = V.THREE, NB = 25, sin = Math.sin;
  const RATES = { '60 uneven': [16, 17, 15, 19, 16, 14, 24, 16], '30 uneven': [33, 30, 41, 33, 26, 50, 33], '20 fps': [50, 50, 47, 50], mixed: [8, 33, 16, 50, 12, 16, 50, 25, 7, 42] };
  // Each plan: [seconds, (t, c) => state]. c.p is the player; go moves it.
  const go = (c, yaw, speed, dt) => { c.p.yaw = yaw; c.p.pos.x += sin(yaw) * speed * dt; c.p.pos.z += Math.cos(yaw) * speed * dt; c.p.vel.set(sin(yaw) * speed, 0, Math.cos(yaw) * speed); };
  const still = (name, len, extra) => [len + 0.5, (t, c, dt) => { c.p.vel.set(0, 0, 0); extra?.(t, c, dt); return t < len ? name : 'idle'; }];
  const PLANS = {
    idle: still('idle', 1.5), guard: still('idle', 1, (t, c) => (c.p.fighting = true)), run: [1.8, (t, c, dt) => (go(c, 0.4, 6.5, dt), 'run')],
    turns: [2.4, (t, c, dt) => { const k = Math.floor(t / 0.4); const want = [0, 3.1, 1.4, -1.5, 2.6, 0.2][k % 6]; let d = want - c.p.yaw; d = Math.atan2(sin(d), Math.cos(d)); go(c, c.p.yaw + d * Math.min(1, dt * 18), 6.5, dt); return 'run'; }],
    circle: [1.5, (t, c, dt) => (go(c, c.p.yaw + dt * 7, 6.5, dt), 'run')],
    dodge: [1.3, (t, c, dt) => { if (t < 0.4) return go(c, 0, 6.5, dt), 'run'; if (t < 0.85) return go(c, 1.6, 13 * (1 - (t - 0.4)), dt), 'dodge'; return go(c, 1.6, 6.5, dt), 'run'; }],
    attack1: still('attack1', 0.44, (t, c, dt) => go(c, 0, t < 0.2 ? 3 : 0, dt)), attack2: still('attack2', 0.42), attack3: still('attack3', 0.66, (t, c, dt) => go(c, 0, t < 0.25 ? 4 : 0, dt)), heavy: still('heavy', 0.9), parry: still('parry', 0.42), cast1: still('cast1', 0.8), cast2: still('cast2', 0.8), ultimate: still('ultimate', 1.4),
    jump: [1.4, (t, c, dt) => { go(c, 0, 6, dt); const y = 7 * t - 9.8 * t * t; if (t < 0.71) { c.p.grounded = false; c.p.vel.y = 7 - 19.6 * t; c.p.pos.y = y; return t < 0.36 ? 'jump' : 'fall'; } c.p.grounded = true; c.p.pos.y = 0; return t < 0.95 ? 'land' : 'run'; }],
    hurt: [1, (t, c, dt) => { go(c, 0, t > 0.2 && t < 0.35 ? -7 : 0, dt); return t > 0.2 && t < 0.5 ? 'hurt' : 'idle'; }], downed: still('downed', 1.6), revive: still('revive', 1.2), interact: still('interact', 0.5), cannon: still('cannon', 1.2),
    teleport: [1.2, (t, c, dt) => { if (t > 0.4 && !c.hop) { c.hop = 1; c.p.pos.x += 20; c.p.yaw += 2; } else go(c, c.p.yaw, 6.5, dt); return 'run'; }, (c) => (c.hop = 0)],
    spinning: [1, (t, c, dt) => { c.p.yaw += dt * 14; return 'idle'; }], stairs: [1.6, (t, c, dt) => (go(c, 0, 5.5, dt), 'run'), null, (x, z) => Math.floor(Math.max(0, z) / 0.35) * 0.17],
  };
  const v = new T.Vector3(), w = new T.Vector3();
  function rigFor(c) { // what to test on this body
    const m = c.m, p = m.parts, g = p.body, pos = g.attributes.position.array, si = g.attributes.skinIndex.array, sw = g.attributes.skinWeight.array, full = new Set(g.index.array.slice(g.lod[0], g.lod[0] + g.lod[1])), solid = [], sheets = m.sheets();
    for (const i of full) { let cloth = false; for (let e = 0; e < 4; e++) if (sw[i * 4 + e] > 0 && si[i * 4 + e] >= NB) cloth = true; if (!cloth) solid.push(i); }
    const panels = p.panels.filter((q) => q.nv > 1 && q.nu > 3).map((q) => { const W = q.nu + 1, H = q.nv + 1, nrm = (P, i, j, o) => { const at = (a, b) => (b * W + a) * 3, l = at(q.wrap && i === 0 ? W - 2 : Math.max(0, i - 1), j), r = at(q.wrap && i === W - 1 ? 1 : Math.min(W - 1, i + 1), j), u = at(i, Math.max(0, j - 1)), d = at(i, Math.min(H - 1, j + 1)); v.set(P[r] - P[l], P[r + 1] - P[l + 1], P[r + 2] - P[l + 2]); w.set(P[d] - P[u], P[d + 1] - P[u + 1], P[d + 2] - P[u + 2]); o.crossVectors(w, v).normalize(); if (q.flip) o.negate(); return o; };
      const n = W * H, ids = Array.from({ length: n }, (_, i) => q.v + i); return { q, W, H, n, ids, nrm, P: new Float32Array(n * 3), cover: [] }; });
    // Only points that lie just beneath the cloth in the resting shape count as covered.
    const o = new T.Vector3(); for (const L of panels) { L.ids.forEach((i, k) => { for (let e = 0; e < 3; e++) L.P[k * 3 + e] = pos[i * 3 + e]; }); for (let s = 0; s < solid.length; s += 2) { const i = solid[s], h = near(L, pos[i * 3], pos[i * 3 + 1], pos[i * 3 + 2], o); if (h && h.d < -0.001 && h.d > -0.22) L.cover.push(i); } }
    return { panels, sheets, pos, si, sw };
  }
  function near(L, x, y, z, o) { let best = 1e9, k = -1; const P = L.P; for (let i = 0; i < L.n; i++) { const a = P[i * 3] - x, b = P[i * 3 + 1] - y, c = P[i * 3 + 2] - z, d = a * a + b * b + c * c; if (d < best) { best = d; k = i; } } const i = k % L.W, j = (k / L.W) | 0; if ((!L.q.wrap && (i < 1 || i > L.W - 2)) || j < 1 || j > L.H - 2) return null; L.nrm(P, i, j, o); const dx = x - P[k * 3], dy = y - P[k * 3 + 1], dz = z - P[k * 3 + 2], d = dx * o.x + dy * o.y + dz * o.z; if (best - d * d > 0.05 ** 2) return null; return { d }; }
  const skin = (R, arr, i, out) => { let x = 0, y = 0, z = 0; const a = R.pos[i * 3], b = R.pos[i * 3 + 1], c = R.pos[i * 3 + 2]; for (let e = 0; e < 4; e++) { const q = R.sw[i * 4 + e]; if (!q) continue; const m = R.si[i * 4 + e] * 16; x += q * (arr[m] * a + arr[m + 4] * b + arr[m + 8] * c + arr[m + 12]); y += q * (arr[m + 1] * a + arr[m + 5] * b + arr[m + 9] * c + arr[m + 13]); z += q * (arr[m + 2] * a + arr[m + 6] * b + arr[m + 10] * c + arr[m + 14]); } out[0] = x; out[1] = y; out[2] = z; };
  // True sizes, a little under the drawn ones.
  const BODY = [['thighL', 'shinL', 0.07, 0.048], ['shinL', 'footL', 0.048, 0.036], ['thighR', 'shinR', 0.07, 0.048], ['shinR', 'footR', 0.048, 0.036], ['armL', 'foreL', 0.05, 0.04], ['foreL', 'handL', 0.04, 0.027], ['armR', 'foreR', 0.05, 0.04], ['foreR', 'handR', 0.04, 0.027], ['hips', 'chest', 0.09, 0.105], ['head', 'head', 0.07, 0.07, 0.1]];
  V.run = (id, name, rate, tier = 2) => {
    const [len, f, init, ground] = PLANS[name], steps = RATES[rate]; V.game.world.heightAt = ground || (() => 0); V.stage([{ id, tier, x: 0, state: 'idle' }]); const c = V.cast[0], m = c.m, B = {}; init?.(c); ['hips', 'spine', 'chest', 'neck', 'head', 'clavL', 'armL', 'foreL', 'handL', 'fingL', 'clavR', 'armR', 'foreR', 'handR', 'fingR', 'thighL', 'shinL', 'footL', 'toeL', 'thighR', 'shinR', 'footR', 'toeR', 'main', 'off'].forEach((n, i) => (B[n] = i));
    const R = rigFor(c), arr = m.body.skeleton.boneMatrices, caps = BODY.map(([a, bb, ra, rb, up]) => [B[a], B[bb], ra, rb, up || 0]), out = [0, 0, 0], o = new T.Vector3(), q = new T.Quaternion(), res = { poke: 0, sunk: 0, jump: 0, shake: 0, nan: 0, where: {} };
    for (let i = 0; i < 40; i++) V.step(1 / 60); let t = 0, k = 0, last = 'idle', n = 0; const hist = R.sheets.map((s) => ({ a: new Float32Array(s.count * 3), b: new Float32Array(s.count * 3), n: 0, skip: new Uint8Array(s.count) }));
    const worst = (key, val, at) => { if (val > res[key]) { res[key] = val; res.where[key] = at + ' t' + t.toFixed(2); } };
    while (t < len) { const dt = steps[k++ % steps.length] / 1000; t += dt; const st = f(t, c, dt); if (st !== last) { c.p.state = st; c.p.stateTime = 0; last = st; } const y = c.p.pos.y; if (c.p.grounded === false) c.p.pos.y = y; V.step(dt); n++;
      R.sheets.forEach((s, si) => { const H = hist[si], bone = s.bone; v.copy(m.rig.pos[bone]); q.copy(m.rig.quat[bone]).invert(); for (let i = 0; i < s.count; i++) { const a = (s.start + i) * 16, r = s.rest, x = arr[a] * r[i * 3] + arr[a + 4] * r[i * 3 + 1] + arr[a + 8] * r[i * 3 + 2] + arr[a + 12], yy = arr[a + 1] * r[i * 3] + arr[a + 5] * r[i * 3 + 1] + arr[a + 9] * r[i * 3 + 2] + arr[a + 13], z = arr[a + 2] * r[i * 3] + arr[a + 6] * r[i * 3 + 1] + arr[a + 10] * r[i * 3 + 2] + arr[a + 14]; if (!(Math.abs(x) + Math.abs(yy) + Math.abs(z) < 50)) { res.nan++; continue; }
          for (const [A, Bb, ra, rb, up] of caps) { const p = m.rig.pos[A], e = m.rig.pos[Bb], ex = e.x - p.x, ey = e.y - p.y, ez = e.z - p.z, py = p.y + up, l2 = ex * ex + ey * ey + ez * ez || 1; let h = ((x - p.x) * ex + (yy - py) * ey + (z - p.z) * ez) / l2; h = Math.min(1, Math.max(0, h)); const d = ra + (rb - ra) * h - Math.hypot(x - p.x - ex * h, yy - py - ey * h, z - p.z - ez * h); if (d > 0 && i >= s.fixed) worst('sunk', d * 100, s.name + ' in ' + Object.keys(B)[A]); }
          w.set(x, yy, z).sub(v).applyQuaternion(q); const oo = i * 3; if (H.n > 0) { const dx = w.x - H.a[oo], dy = w.y - H.a[oo + 1], dz = w.z - H.a[oo + 2]; worst('jump', Math.hypot(dx, dy, dz) * 100, s.name + ' ' + i); if (H.n > 1) worst('shake', Math.hypot(dx - H.b[oo], dy - H.b[oo + 1], dz - H.b[oo + 2]) * 100, s.name + ' ' + i); H.b[oo] = dx; H.b[oo + 1] = dy; H.b[oo + 2] = dz; } H.a[oo] = w.x; H.a[oo + 1] = w.y; H.a[oo + 2] = w.z; } H.n++; });
      if (n % 3 === 0) for (const L of R.panels) { L.ids.forEach((i, z) => { skin(R, arr, i, out); L.P[z * 3] = out[0]; L.P[z * 3 + 1] = out[1]; L.P[z * 3 + 2] = out[2]; }); for (const i of L.cover) { skin(R, arr, i, out); const h = near(L, out[0], out[1], out[2], o); if (h && h.d > 0.002 && h.d < 0.25) { let bone = 0, big = 0; for (let e = 0; e < 4; e++) if (R.sw[i * 4 + e] > big) { big = R.sw[i * 4 + e]; bone = R.si[i * 4 + e]; } worst('poke', h.d * 100, L.q.sheet.spec.name + ' by ' + Object.keys(B)[bone]); } } }
    }
    return res; };
  V.plans = Object.keys(PLANS); V.rates = Object.keys(RATES);
});
const ids = only && only !== 'all' ? only.split(',') : ['stormbinder', 'bonesinger', 'glasswright', 'tidecaller'], { plans, rates } = await page.evaluate(() => ({ plans: V.plans, rates: V.rates })), total = {};
for (const id of ids) { const t = { poke: 0, sunk: 0, jump: 0, shake: 0, nan: 0 }, rows = []; for (const plan of states ? states.split(',') : plans) { const r = { poke: 0, sunk: 0, jump: 0, shake: 0, nan: 0, where: {} }; for (const rate of rates) { const q = await page.evaluate(([a, b, c]) => V.run(a, b, c), [id, plan, rate]); for (const k of ['poke', 'sunk', 'jump', 'shake']) if (q[k] > r[k]) { r[k] = q[k]; r.where[k] = q.where[k] + ' @' + rate; } r.nan += q.nan; } for (const k in t) t[k] = k === 'nan' ? t[k] + r[k] : Math.max(t[k], r[k]); rows.push(`  ${plan.padEnd(10)} poke ${r.poke.toFixed(1).padStart(5)}  sunk ${r.sunk.toFixed(1).padStart(5)}  jump ${r.jump.toFixed(1).padStart(5)}  shake ${r.shake.toFixed(1).padStart(5)}  nan ${r.nan}   ${r.where.poke || ''} | ${r.where.sunk || ''} | ${r.where.jump || ''}`); }
  console.log(`${label} ${id}: poke ${t.poke.toFixed(1)} cm, sunk ${t.sunk.toFixed(1)} cm, jump ${t.jump.toFixed(1)} cm, shake ${t.shake.toFixed(1)} cm, NaN ${t.nan}`); console.log(rows.join('\n')); }
await b.close(); s.close(); process.exit(0);
