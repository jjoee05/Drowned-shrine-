// node web/src/characters/shoot.mjs name 'plan as JSON'   Photographs the turntable into shots/characters/name.png
// plan: { cast: [{ id, state, tier, speed, ... }], settle: seconds, at: stateTime to stop at, cams: [{ who, yaw, dist, ... }], cols, w, h, mood, slope }
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import { mkdirSync } from 'node:fs'; import { serve } from '../../../tools/serve.mjs';
const need = createRequire(import.meta.url); let pw; try { pw = need('playwright'); } catch { pw = need(execSync('npm root -g').toString().trim() + '/playwright'); }
mkdirSync('shots/characters', { recursive: true }); const jobs = []; for (let i = 2; i < process.argv.length; i += 2) jobs.push([process.argv[i], JSON.parse(process.argv[i + 1])]);
const s = await serve(8133), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), page = await b.newPage({ viewport: { width: 1280, height: 720 } }); let bad = 0;
page.on('pageerror', (e) => { bad++; console.log('ERROR', e.message, e.stack?.split('\n')[1] || ''); }); page.on('console', (m) => { if (['error', 'warning'].includes(m.type()) && !/favicon|404|GPU stall|swiftshader/i.test(m.text())) console.log(m.text().slice(0, 1800)); });
await page.goto('http://localhost:8133/src/characters/viewer.html?test=1'); await page.waitForFunction(() => window.ready, null, { timeout: 60000 }).catch(() => {});
for (const [name, j] of jobs) { if (j.w) { await page.setViewportSize({ width: j.w, height: j.h || 720 }); await page.waitForTimeout(400); }
  const r = await page.evaluate((j) => { const V = window.V; if (j.mood) V.game.render.setMood(j.mood, 0); V.slope = j.slope || 0; V.stage(j.cast.map((c) => ({ ...c, state: j.settle ? 'idle' : c.state })));
    const go = (sec, fn) => { for (let t = 0; t < sec - 1e-6; t += 1 / 60) V.step(1 / 60, fn); }; if (j.settle) { go(j.settle); V.cast.forEach((c, i) => { c.p.state = j.cast[i].state || 'idle'; c.p.stateTime = -1 / 60; }); } V.cast.forEach((c) => (c.stop = c.o.at ?? j.at)); go(j.run ?? (j.settle ? Math.max(...V.cast.map((c) => c.stop ?? 1)) + 0.02 : j.at ?? 1.2), (c) => { if (c.stop != null && c.p.stateTime > c.stop) c.p.stateTime = c.stop; });
    const st = V.draw(j.cams, j.cols || j.cams.length); return { ...st, tris: V.cast.map((c) => { let n = 0; c.m.group.traverse((o) => { if (o.isMesh) n += o.geometry.index.count / 3; }); return c.p.classId + ' ' + n + ' tris ' + c.m.body.skeleton.bones.length + ' bones'; }) }; }, j);
  await page.screenshot({ path: `shots/characters/${name}.png` }); console.log(name, JSON.stringify(r)); }
await b.close(); s.close(); process.exit(bad ? 1 : 0);
