// node tools/beauty.mjs [name]  Same places, same cameras, for every builder. Saves shots/beauty/*.png and prints cost.
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import { mkdirSync } from 'node:fs'; import { serve } from './serve.mjs';
const need = createRequire(import.meta.url); let pw; try { pw = need('playwright'); } catch { pw = need(execSync('npm root -g').toString().trim() + '/playwright'); }
// scene, seconds to settle, optional pose. dist and yaw move both player cameras.
const SHOTS = {
  'home-day': { scene: 'home', yaw: 0.3, pitch: 0.16, dist: 3.6 }, 'home-raid': { scene: 'home', raid: 6, yaw: -0.4, pitch: 0.3, dist: 9 },
  'marsh-vista': { scene: 'r1-l1', yaw: 0, pitch: 0.12, dist: 3.6 }, 'marsh-close': { scene: 'r1-l1', yaw: 2.4, pitch: 0.1, dist: 3.2 },
  'stair-vista': { scene: 'r1-l2', yaw: 0, pitch: 0.12, dist: 3.6 }, 'machine-vista': { scene: 'r1-l3', yaw: 0, pitch: 0.12, dist: 3.6 },
  fight: { scene: 'r1-l1', fight: true, yaw: 0.5, pitch: 0.2, dist: 3.6 }, 'boss-arena': { scene: 'r1-boss', fight: true, yaw: 0, pitch: 0.15, dist: 9 },
  'classes-a': { scene: 'home', classes: ['stormbinder', 'bonesinger'], yaw: 2.7, pitch: 0.08, dist: 3.4 }, 'classes-b': { scene: 'home', classes: ['glasswright', 'tidecaller'], yaw: 2.7, pitch: 0.08, dist: 3.4 },
};
const only = process.argv[2]; mkdirSync('shots/beauty', { recursive: true });
const s = await serve(0), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await b.newPage({ viewport: { width: 1280, height: 720 } }); let bad = 0; page.on('pageerror', (e) => { bad++; console.log('ERROR', e.message); });
await page.goto(`http://localhost:${s.address().port}/?test=1`); await page.waitForFunction(() => window.__ready, null, { timeout: 120000 });
for (const [name, o] of Object.entries(SHOTS)) {
  if (only && !name.includes(only)) continue;
  const cost = await page.evaluate(async (o) => {
    const g = __game; g.manual = true; if (o.classes) { g.save.data.classes = o.classes; } g.characters.refresh(); await g.flow.go(o.scene);
    g.cameras.rigs.forEach((r, i) => { r.yaw = o.yaw + i * 0.15; r.pitch = o.pitch; r.dist = o.dist; });
    if (o.fight) { const e = g.world.level.encounters[0]; g.players.forEach((p, i) => { p.pos.set(e.x + i * 3 - 1.5, g.world.heightAt(e.x, e.z + 6), e.z + 6); }); }
    if (o.raid) g.base.startRaid();
    for (let i = 0; i < (o.raid || 2) * 30; i++) g.step(1 / 30);
    const info = g.render.renderer.info; info.autoReset = false; g.render.frame(g.cameras.views(), 1 / 30); info.reset(); g.render.frame(g.cameras.views(), 1 / 30);
    const out = { calls: info.render.calls, tris: info.render.triangles, tex: info.memory.textures }; info.autoReset = true; return out;
  }, o);
  await page.screenshot({ path: `shots/beauty/${name}.png`, timeout: 180000 });
  const over = cost.calls > 500 || cost.tris > 700000; console.log(name.padEnd(14), `calls ${cost.calls}/500`, `triangles ${cost.tris}/700000`, `textures ${cost.tex}`, over ? 'OVER BUDGET' : 'ok');
}
await b.close(); s.close(); process.exit(bad ? 1 : 0);
