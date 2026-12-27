// node tools/speed.mjs [webRoot]   How heavy is the game? Both players run, attack and cast in every place; the last rows are a raid and Vael.
// This machine has no graphics card, so frames per second here mean nothing. Compare the columns between two versions instead:
// calls and tris (what we hand over), code and draw (milliseconds of our own processor time, middle value), slow (1 in 100), late (shaders built during play: must be 0).
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process'; import http from 'node:http'; import { readFile } from 'node:fs/promises'; import path from 'node:path';
const root = path.resolve(process.argv[2] || 'web'), T = { '.html': 'text/html', '.js': 'text/javascript', '.json': 'application/json', '.png': 'image/png', '.jpg': 'image/jpeg', '.webp': 'image/webp', '.wasm': 'application/wasm' };
const s = http.createServer(async (q, r) => { const p = decodeURIComponent(new URL(q.url, 'http://x').pathname); try { const b = await readFile(path.join(root, p === '/' ? 'index.html' : path.normalize(p))); r.writeHead(200, { 'content-type': T[path.extname(p)] || (p === '/' ? 'text/html' : 'application/octet-stream') }).end(b); } catch { r.writeHead(404).end(); } }); await new Promise((ok) => s.listen(0, ok));
const pw = createRequire(import.meta.url)(execSync('npm root -g').toString().trim() + '/playwright'), b = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await b.newPage({ viewport: { width: 64, height: 36 } }); p.setDefaultTimeout(240000); p.on('pageerror', (e) => console.log('ERR', e.message));
await p.goto(`http://localhost:${s.address().port}/?test=1&hq=1`); await p.waitForFunction(() => window.__ready, null, { timeout: 120000 });
console.log('place      calls   tris   code   draw   slow  late');
for (const place of ['home', 'raid', 'r1-l1', 'r1-l2', 'r1-l3', 'r1-boss']) {
  const row = await p.evaluate(async (place) => {
    const g = __game, id = place === 'raid' ? 'home' : place; g.manual = true; await g.flow.go(id); if (g.render.quality) { g.render.quality.auto = false; g.render.quality.level = 4; }
    const E = g.world.level.encounters?.[0]; if (E) g.players.forEach((q, k) => { q.pos.set(E.x + (k ? 3 : -3), 0, E.z + 7); q.pos.y = g.world.heightAt(q.pos.x, q.pos.z); }); if (place === 'raid') { g.save.data.raidsWon = 2; try { (g.base.raid?.start || g.base.startRaid)?.call(g.base.raid || g.base); } catch {} }
    const U = [], D = [], C = [], R = [], gl = g.render.renderer.getContext(), px = new Uint8Array(4); let late = 0, p0 = 0;
    for (let i = 0; i < (place === 'raid' ? 900 : 300); i++) {
      g.players.forEach((q) => { q.hp = q.maxHp; q.mana = q.maxMana; q.stamina = q.maxStamina; }); g.input.players.forEach((q, k) => { const a = i * 0.03 + k; q.script = { move: { x: Math.sin(a), y: Math.cos(a) }, attack: i % 30 === k * 9, spell1: i % 140 === 60 + k, spell2: i % 140 === 110 + k }; });
      let t = performance.now(); g.step(1 / 60); const u = performance.now() - t; if (place === 'raid' && i < 600) continue; t = performance.now(); g.render.frame(g.cameras.views(), 1 / 60); const d = performance.now() - t; gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); const n = g.render.renderer.info.programs.length; if (i < 40 || (place === 'raid' && i < 640)) { p0 = n; continue; } U.push(u); D.push(d); const st = g.render.stats(); C.push(st.calls); R.push(st.triangles); late = Math.max(late, n - p0);
    }
    const q = (A, f) => [...A].sort((x, y) => x - y)[Math.floor(A.length * f)], sum = U.map((u, i) => u + D[i]);
    return `${place.padEnd(9)} ${String(q(C, 0.95)).padStart(5)} ${(q(R, 0.95) / 1000).toFixed(0).padStart(5)}k ${q(U, 0.5).toFixed(2).padStart(6)} ${q(D, 0.5).toFixed(2).padStart(6)} ${q(sum, 0.99).toFixed(1).padStart(6)} ${String(late).padStart(5)}`;
  }, place); console.log(row);
}
await b.close(); s.close();
