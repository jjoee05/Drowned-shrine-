// Times full fights with each level's great creature. Two stand-ins do what each fight asks: they seek the true light, part to split the hounds,
// and share the Warden's eye. They press real buttons, but move freely and avoid a set share of blows by chance, so the numbers are rough. node web/src/enemies/dev/roam.mjs [runs] [share avoided, 0.6]
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import { serve } from '../../../../tools/serve.mjs';
const need = createRequire(import.meta.url); let pw; try { pw = need('playwright'); } catch { pw = need(execSync('npm root -g').toString().trim() + '/playwright'); }
const runs = +(process.argv[2] || 3), avoid = +(process.argv[3] ?? 0.6), s = await serve(8163), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), page = await b.newPage(); page.on('pageerror', (e) => console.log('ERROR', e.stack.slice(0, 400)));
await page.goto('http://localhost:8163/?test=1'); await page.waitForFunction(() => window.__ready, null, { timeout: 120000 });
for (const id of ['r1-l1', 'r1-l2', 'r1-l3']) console.log(await page.evaluate(async ([id, runs, avoid]) => {
  const g = __game, out = [], C = [['stormbinder', 'tidecaller'], ['bonesinger', 'glasswright'], ['stormbinder', 'glasswright'], ['bonesinger', 'tidecaller'], ['stormbinder', 'bonesinger'], ['glasswright', 'tidecaller']]; g.manual = true; g.render.frame = () => {}; let name = '', turned = 0, k0 = 0; const pairName = () => `[${g.players.map((p) => p.classId.slice(0, 5)).join('+')}, second half at ${turned ? turned.toFixed(0) + ' s' : '-'}${e0?.alive ? `, hidden ${!!e0.hidden} invuln ${e0.invuln.toFixed(0)} listed ${g.entities.list.includes(e0)} awake ${e0.roam.awake}` : ''}] `; let e0 = null;
  for (let n = 0; n < runs; n++) {
    g.events.emit('level:complete', { sceneId: id }); g.save.data.classes = C[n % C.length]; g.characters.refresh(); await g.flow.go('home'); await g.flow.go(id); g.players.forEach((p) => { p.downed = false; p.hp = p.maxHp; p.ult = 0; }); for (let i = 0; i < 20; i++) g.step(1 / 30); const e = g.enemies.roaming; if (!e) { out.push('missing'); continue; } name = e.name; e0 = e; turned = 0; let downs = 0, hits = 0, t = 0; const off = [g.events.on('downed', () => downs++), g.events.on('hit', ({ target }) => { if (target.team === 'player') hits++; })];
    g.players.forEach((p, i) => { const x = e.pos.x + Math.sin(e.yaw) * 5 + i, z = e.pos.z + Math.cos(e.yaw) * 5; p.pos.set(x, g.world.heightAt(x, z), z); p.hp = p.maxHp; }); let foe = e.hp, last = [0, 0];
    const real = g.entities.damage, seek = [0, 0]; g.entities.damage = (q, h) => (q.kind === 'player' && Math.random() < avoid ? 'miss' : real(q, h));
    for (; t < 30 * 240 && e.alive && g.players.some((p) => !p.downed); t++) {
      const lights = e.hidden ? g.entities.list.filter((q) => q.kind === 'light') : null, o = e.roam.echo?.alive ? e.roam.echo : null; if (!e.hidden) seek[0] = seek[1] = 0;
      g.players.forEach((p, i) => {
        const mate = g.players[1 - i]; if (p.downed) return; if (mate.downed && t % 90 > 45 && !e.act) { mate.pos.distanceTo(p.pos) > 1.5 && p.pos.lerp(mate.pos, 0.05); g.input.players[i].script = { interact: true }; return; } g.input.players[i].script = {};
        let T = e, x = e.pos.x, z = e.pos.z, near = e.radius + 1.5; if (lights) { if ((seek[i] += 1 / 30) < 2.5 || !lights.length) return; const right = (Math.floor(e.age) + i) % 10 < 6; T = lights.find((l) => l.real === right) || lights[0]; x = T.pos.x; z = T.pos.z; near = 1.6; }
        else if (o) { T = e.prefer === p || !e.prefer ? e : o; x = T.pos.x; z = T.pos.z; if (e.roam.through < 1 && !mate.downed) { const dx = p.pos.x - mate.pos.x, dz = p.pos.z - mate.pos.z, d = Math.hypot(dx, dz) || 1; p.pos.x += dx / d * 0.13; p.pos.z += dz / d * 0.13; return; } }
        else if (e.sealed && e.prefer !== p) { x -= Math.sin(e.yaw) * 2.8; z -= Math.cos(e.yaw) * 2.8; near = 0.6; }
        const d = Math.hypot(p.pos.x - x, p.pos.z - z), y = Math.atan2(x - p.pos.x, z - p.pos.z); p.yaw = Math.atan2(T.pos.x - p.pos.x, T.pos.z - p.pos.z); if (d > near && p.state === 'idle') { p.pos.x += Math.sin(y) * 0.16; p.pos.z += Math.cos(y) * 0.16; }
        if (e.sealed && e.prefer === p) return; if (T.pos.distanceTo(p.pos) < T.radius + 2.6) { const b = Math.floor(t / 4 + i) % 2 === 0, S = g.input.players[i].script, q = Math.floor(t / 45 + i) % 5; if (p.ult >= 100) S.ultimate = b; else if (q === 1 && p.mana > 40) S.spell1 = b; else if (q === 3 && p.mana > 40) S.spell2 = b; else if (q === 4) S.heavy = t % 40 < 30; else S.attack = b; }
      }); g.step(1 / 30); if (!turned && e.roam.turned) turned = t / 30;
    } g.entities.damage = real; g.input.players.forEach((q) => (q.script = null));
    off.forEach((f) => typeof f === 'function' && f()); out.push(`${pairName()}${(t / 30).toFixed(0)} s ${e.alive ? 'LOST' : 'won'} (blows taken ${hits}, downs ${downs}, left ${Math.max(0, e.hp / foe * 100).toFixed(0)}%)`); }
  return `${name}: ${out.join('; ')}`; }, [id, runs, avoid]));
await b.close(); s.close();
