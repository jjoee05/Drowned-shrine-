// Times a fight with each level's great creature. Two simple players: they close in, swing, and dodge or block most of what they see coming.
// node web/src/enemies/dev/roam.mjs [runs]
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import { serve } from '../../../../tools/serve.mjs';
const need = createRequire(import.meta.url); let pw; try { pw = need('playwright'); } catch { pw = need(execSync('npm root -g').toString().trim() + '/playwright'); }
const runs = +(process.argv[2] || 3), s = await serve(8163), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), page = await b.newPage(); page.on('pageerror', (e) => console.log('ERROR', e.stack.slice(0, 400)));
await page.goto('http://localhost:8163/?test=1'); await page.waitForFunction(() => window.__ready, null, { timeout: 120000 });
for (const id of ['r1-l1', 'r1-l2', 'r1-l3']) console.log(await page.evaluate(async ([id, runs]) => {
  const g = __game, out = []; g.manual = true; g.render.frame = () => {}; let name = '';
  for (let n = 0; n < runs; n++) {
    g.events.emit('level:complete', { sceneId: id }); await g.flow.go(id); for (let i = 0; i < 20; i++) g.step(1 / 30); const e = g.enemies.roaming; if (!e) { out.push('missing'); continue; } name = e.name; let downs = 0, hits = 0, t = 0; const off = [g.events.on('downed', () => downs++), g.events.on('hit', ({ target }) => { if (target.team === 'player') hits++; })];
    g.players.forEach((p, i) => { const x = e.pos.x + Math.sin(e.yaw) * 5 + i, z = e.pos.z + Math.cos(e.yaw) * 5; p.pos.set(x, g.world.heightAt(x, z), z); p.hp = p.maxHp; }); let foe = e.hp, last = [0, 0];
    for (; t < 30 * 180 && e.alive && g.players.some((p) => !p.downed); t++) { g.players.forEach((p, i) => { if (p.downed) return; const d = Math.hypot(p.pos.x - e.pos.x, p.pos.z - e.pos.z); p.yaw = Math.atan2(e.pos.x - p.pos.x, e.pos.z - p.pos.z); if (d > e.radius + 1.5 && p.state === 'idle') { const k = Math.min(0.16, d); p.pos.x += Math.sin(p.yaw) * k; p.pos.z += Math.cos(p.yaw) * k; } if (d < e.radius + 2.6 && t - last[i] > 18) { last[i] = t; g.entities.damage(e, { amount: 15, source: p, type: 'physical', weight: t % 4 ? 1 : 2, melee: true }); } }); g.step(1 / 30); }
    off.forEach((f) => typeof f === 'function' && f()); out.push(`${(t / 30).toFixed(0)} s ${e.alive ? 'LOST' : 'won'} (blows taken ${hits}, downs ${downs}, left ${Math.max(0, e.hp / foe * 100).toFixed(0)}%)`); }
  return `${name}: ${out.join('; ')}`; }, [id, runs]));
await b.close(); s.close();
