// node tools/check.mjs [--shots] [--pair=bonesinger,glasswright]  Plays the whole first region with scripted input and fails on any error.
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import { mkdirSync } from 'node:fs'; import { serve } from './serve.mjs';
const need = createRequire(import.meta.url); let pw; try { pw = need('playwright'); } catch { pw = need(execSync('npm root -g').toString().trim() + '/playwright'); }
const pair = (process.argv.find((a) => a.startsWith('--pair=')) || '').slice(7).split(',').filter(Boolean);
const shots = process.argv.includes('--shots'); if (shots) mkdirSync('shots', { recursive: true });
const s = await serve(0), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await b.newPage({ viewport: { width: 640, height: 360 } }), errors = [];
page.on('pageerror', (e) => errors.push(e.message)); page.on('console', (m) => m.type() === 'error' && !/favicon|404/.test(m.text()) && errors.push(m.text()));
await page.addInitScript(() => { try { localStorage.clear(); } catch {} }); await page.goto(`http://localhost:${s.address().port}/?test=1`); await page.waitForFunction(() => window.__ready, null, { timeout: 60000 });
const snap = async (n) => { if (!shots) return; await page.evaluate(() => { const g = __game; for (let i = 0; i < 3; i++) g.step(1 / 60); g.render.frame(g.cameras.views(), 1 / 60); }); await page.screenshot({ path: `shots/${n}.png`, timeout: 180000 }); };
await page.evaluate((pair) => { __game.manual = true; if (pair.length === 2) { __game.save.data.classes = pair; __game.characters.refresh(); } }, pair); await snap('title');
// Jobs may add a solver at puzzle.solve() and it is used here; without one the players are put where the plates are.
const play = (id) => page.evaluate(async (id) => {
  const g = __game, log = []; if (g.flow.sceneId !== id) await g.flow.go(id);
  const run = (sec, fn) => { for (let t = 0; t < sec; t += 1 / 30) { if (fn?.()) return true; g.step(1 / 30); if (g.flow.busy) return true; } return false; };
  const put = (p, x, z) => { p.pos.set(x, g.world.heightAt(x, z), z); p.vel.set(0, 0, 0); };
  for (const p of g.puzzles.live) { if (p.solve) await p.solve(run, put); else { put(g.players[0], p.spec.x - 4, p.spec.z); put(g.players[1], p.spec.x + 4, p.spec.z); run(3); } log.push(p.spec.id + ':' + p.solved); }
  for (const e of g.world.level.encounters) { put(g.players[0], e.x, e.z + 2); put(g.players[1], e.x + 2, e.z + 2); run(0.5);
    run(480, () => { for (const p of g.players) { p.hp = p.maxHp; const t = g.entities.nearest(p.pos, 80, 'enemy'), s = {}; if (t) { const d = t.pos.distanceTo(p.pos); if (d > t.radius + 1.6) put(p, t.pos.x + (p.index ? 1 : -1) * (t.radius + 1), t.pos.z); p.yaw = Math.atan2(t.pos.x - p.pos.x, t.pos.z - p.pos.z); s.attack = Math.floor(g.time * 15) % 2 === 0; } g.input.players[p.index].script = s; } return g.enemies.allClear(); }); }
  g.input.players.forEach((p) => (p.script = null)); log.push('clear:' + g.enemies.allClear()); return log; }, id);
const leave = () => page.evaluate(async () => { const g = __game, e = g.world.level.exit; for (let i = 0; i < 40 && !g.flow.busy; i++) { g.players.forEach((p, k) => { if (g.flow.exitOpen) p.pos.set(e.x + k, g.world.heightAt(e.x, e.z), e.z); }); g.step(1 / 30); } for (let i = 0; i < 200 && g.flow.busy; i++) await new Promise((r) => setTimeout(r, 20)); return g.flow.sceneId; });
const raid = () => page.evaluate(() => { const g = __game; for (const n of g.world.level.buildNodes) g.base.place(n, 'bolt'); g.base.startRaid(); for (let i = 0; i < 9000 && g.base.raidActive; i++) { for (const p of g.players) { p.hp = p.maxHp; const t = g.entities.nearest(p.pos, 80, 'enemy'); if (t) { p.pos.set(t.pos.x + (p.index ? 1.4 : -1.4), t.pos.y, t.pos.z); p.yaw = Math.atan2(t.pos.x - p.pos.x, 0); } g.input.players[p.index].script = { attack: i % 4 < 2 }; } g.step(1 / 30); } g.input.players.forEach((p) => (p.script = null)); return g.save.data.raidsWon; });
let ok = true; await page.evaluate(() => __game.flow.start()); await snap('home');
for (const id of ['r1-l1', 'r1-l2', 'r1-l3', 'r1-boss']) { let at = await leave(); if (at !== id) { ok = false; console.log('expected', id, 'got', at); } await snap(id); const log = await play(id); console.log(id, log.join(' ')); if (log.some((l) => l.endsWith('false'))) ok = false; at = await leave(); if (at !== 'home') { ok = false; console.log('did not return home from', id); } if (id !== 'r1-boss') { const w = await raid(); console.log('raids won', w); } }
await snap('end'); console.log(await page.evaluate(() => JSON.stringify(__game.save.data))); if (errors.length) { ok = false; console.log('ERRORS\n' + [...new Set(errors)].slice(0, 10).join('\n')); }
console.log(ok ? 'PASS' : 'FAIL'); await b.close(); s.close(); process.exit(ok ? 0 : 1);
