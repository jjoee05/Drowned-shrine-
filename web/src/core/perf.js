// The truth meter. Hold View (the two-squares button) for 1.5 s to run the benchmark, which also shows this; tap View to hide it. F3 on a keyboard. A tap of View with the meter hidden opens the map (event map:toggle).
// Measures real frames: rate, worst 1%, and how long our own code takes in update and in render.
export function createPerf(game) {
  const N = 600, times = new Float32Array(N); let lastU = 0, lastD = 0, n = 0, i = 0, cpu = 0, gpu = 0, el = null, held = 0, was = false, tick = 0, bench = null, who = 0, parts = {}, worst = 0;
  const sorted = new Float32Array(N);
  function numbers() { const k = Math.min(n, N); if (!k) return { fps: 0, low: 0 }; let s = 0; for (let q = 0; q < k; q++) { s += times[q]; sorted[q] = times[q]; } const v = sorted.subarray(0, k).sort(), slow = Math.max(1, Math.ceil(k * 0.01)); let w = 0; for (let q = k - slow; q < k; q++) w += v[q]; return { fps: Math.round(1000 * k / s), low: Math.round(1000 * slow / w) }; }
  function text() {
    const f = numbers(), r = game.render?.stats?.() || {}, top = Object.entries(parts).sort((a, b) => b[1] - a[1]).slice(0, 4).map(([k, v]) => `${k} ${v.toFixed(1)}`).join('  ');
    return `${f.fps} fps   worst 1%: ${f.low}   place: ${game.flow.sceneId || 'title'}\nupdate ${cpu.toFixed(1)} ms   draw calls ${gpu.toFixed(1)} ms   (${top})\nquality ${r.level ?? '-'}   resolution ${Math.round((r.scale ?? 1) * 100)}%   ${game.canvas.width}x${game.canvas.height}\ncalls ${r.calls ?? '-'}   triangles ${Math.round((r.triangles ?? 0) / 1000)}k   textures ${r.textures ?? '-'}   programs ${r.programs ?? '-'}   late ${r.late ?? '-'}   one pass ${(r.paired ?? game.render?.multi) ? 'yes' : 'no'}` + (bench ? `\n${bench}` : '');
  }
  let chip = ''; const gpuName = () => { if (!chip) try { const gl = game.render.renderer.getContext(), x = gl.getExtension('WEBGL_debug_renderer_info'); chip = String(gl.getParameter(x ? x.UNMASKED_RENDERER_WEBGL : gl.RENDERER)).slice(0, 90); } catch { chip = 'unknown'; } return chip; };
  function show(on) { if (on && !el) { el = document.createElement('pre'); el.style.cssText = 'position:fixed;left:50%;top:5%;transform:translateX(-50%);margin:0;padding:12px 18px;background:#000c;color:#fff;font:24px/1.35 monospace;z-index:99;pointer-events:none;white-space:pre'; document.body.append(el); } if (el) el.hidden = !on; }
  // Visits every place, then changes one thing at a time at home to find what the console is waiting for. Leaves one table to photograph.
  const wait = (ms) => new Promise((ok) => setTimeout(ok, ms));
  async function measure(sec) { await wait(1300); n = i = 0; let u = 0, d = 0, c = 0; const t0 = performance.now(); while (performance.now() - t0 < sec * 1000) { for (const g of game.cameras.rigs) g.yaw += 0.012; await new Promise((ok) => requestAnimationFrame(ok)); u += lastU; d += lastD; c++; } const f = numbers(); return `${String(f.fps).padStart(3)} fps  worst ${String(f.low).padStart(3)}  code ${(u / c).toFixed(1)}  draw ${(d / c).toFixed(1)}`; }
  async function run() {
    if (bench !== null) return; const rows = [], q = game.render.quality, auto = q?.auto; show(true);
    for (const id of ['home', 'r1-l1', 'r1-l2', 'r1-l3', 'r1-boss']) { bench = `benchmark: ${id}`; await game.flow.go(id); await wait(2000); const m = await measure(6); rows.push(`${id.padEnd(8)} ${m}  q${q?.level ?? '-'} ${game.render.stats?.().calls ?? '-'} calls`); }
    await game.flow.go('home'); await wait(2000); if (q) q.auto = false; const was = q?.level, views = game.cameras.views;
    const T = [['q0 full', () => { q.level = 0; }, () => {}], ['q4', () => { q.level = 4; }, () => {}], ['q7 low', () => { q.level = 7; }, () => {}],
      ...(game.render.multi === undefined ? [] : [['two pass', () => { game.render.multi = !game.render.multi; }, () => { game.render.multi = !game.render.multi; }]]), ['1 player', () => { game.cameras.views = () => views().slice(0, 1); }, () => { game.cameras.views = views; }], ['no world', () => { game.world.root.visible = false; }, () => { game.world.root.visible = true; }]];
    for (const [name, on, off] of T) { bench = `test: ${name}`; try { on(); rows.push(`${name.padEnd(8)} ${await measure(4)}`); } catch (e) { rows.push(name + ' ' + e.message); } finally { off(); } }
    if (q) { q.level = was; q.auto = auto; }
    bench = 'DONE. Please photograph this:\n' + rows.join('\n') + '\n' + gpuName().replace(/Direct3D.*/, '') + '\nslowest to build: ' + (window.__shaders || []).slice(0, 3).map((e) => e.name + ' ' + (e.ms / 1000).toFixed(1) + 's').join(', '); game.events.emit('perf:done', { rows });
  }
  addEventListener('keydown', (e) => { if (e.code === 'F3') { e.preventDefault(); show(!el || el.hidden); } if (e.code === 'F4') run(); });
  return {
    run, numbers, parts,
    part(name, ms) { parts[name] = (parts[name] || 0) * 0.95 + ms * 0.05; },
    frame(ms, updateMs, renderMs) {
      if (ms > 0 && ms < 1000) { times[i] = ms; i = (i + 1) % N; n++; } lastU = updateMs; lastD = renderMs; cpu += (updateMs - cpu) * 0.05; gpu += (renderMs - gpu) * 0.05;
      const pads = navigator.getGamepads?.() || []; let down = false; for (let k = 0; k < pads.length; k++) if (pads[k]?.buttons[8]?.pressed) { down = true; who = Math.min(1, k); }
      if (down) { held += ms; if (held > 1500 && was) { was = false; run(); } else if (held <= 1500) was = true; } else { if (was && held > 0 && held <= 1500) { if (el && !el.hidden) show(false); else game.events.emit('map:toggle', { player: who }); } held = 0; was = false; }
      if (el && !el.hidden && (tick += ms) > 250) { tick = 0; el.textContent = text(); }
    },
  };
}
