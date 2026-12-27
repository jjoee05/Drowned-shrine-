// node web/src/characters/strip.mjs name class state [seconds from] [seconds to] [frames] [yaw] [tier]   A strip of moments from one move, seen from the player's camera.
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import { mkdirSync } from 'node:fs'; import { serve } from '../../../tools/serve.mjs';
const need = createRequire(import.meta.url); let pw; try { pw = need('playwright'); } catch { pw = need(execSync('npm root -g').toString().trim() + '/playwright'); }
mkdirSync('shots/characters', { recursive: true }); const jobs = process.argv.slice(2).join(' ').split(' -- ').map((j) => j.split(' '));
const s = await serve(8135), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), page = await b.newPage({ viewport: { width: 1800, height: 560 } });
page.on('pageerror', (e) => console.log('ERROR', e.message, e.stack?.split('\n')[1] || '')); await page.goto('http://localhost:8135/src/characters/viewer.html?test=1'); await page.waitForFunction(() => window.ready, null, { timeout: 90000 });
for (const [name, ids, state, from = 0.05, to = 0.6, count = 6, yaw = 2.6, tier = 2] of jobs) {
  await page.evaluate(([ids, state, from, to, count, yaw, tier]) => { const V = window.V, turns = state === 'turns', run = state === 'run' || turns; ids = ids.split(','); V.stage(Array.from({ length: count }, (_, i) => ({ id: ids[i % ids.length], tier, x: i * 30, state: 'idle', yaw: 0 })));
    V.cast.forEach((c, i) => { c.at = from + (to - from) * i / Math.max(1, count - 1); }); const dt = 1 / 30; for (let k = 0; k < 20; k++) V.step(dt); V.cast.forEach((c) => { c.p.state = run ? 'run' : state; c.p.stateTime = 0; c.p.speed = run ? 6.5 : state === 'dodge' ? 9 : 0; c.p.fighting = !run; c.t = 0; });
    for (let k = 0; k < Math.ceil(to / dt) + 1; k++) { V.step(dt, (c) => { c.t += dt; if (c.t >= c.at) { c.p.stateTime = c.at; } if (turns) c.p.yaw += dt * 5 * (Math.floor(c.t / 0.5) % 2 ? -1 : 1); }); V.cast.forEach((c) => { if (!c.held && c.t + dt > c.at) { c.held = 1; const m = c.m; c.p.speed = 0; m.pose = () => {}; } }); }
    V.draw(V.cast.map((c, i) => ({ who: i, yaw: +yaw, dist: 3.6, fov: 46, pitch: 0.2, look: 1 })), count); }, [ids, state, +from, +to, +count, +yaw, +tier]);
  await page.screenshot({ path: `shots/characters/${name}.png` }); console.log(name); }
await b.close(); s.close(); process.exit(0);
