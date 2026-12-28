// The interface (job 8). Everything on screen that is not the world. See README.md for what other modules can use.
import { moon } from './mist.js';
import { css } from './style.js'; import { createUiInput } from './input.js'; import { createSettings } from './settings.js';
import { createTitle } from './title.js'; import { createSelect } from './select.js'; import { createShot } from './shot.js'; import { createBook } from './book.js'; import { createHud } from './hud.js'; import { createShared } from './shared.js';
import { createRadial } from './radial.js'; import { createTree } from './tree.js'; import { createWardrobe } from '../characters/wardrobe/screen.js'; import { createMenus } from './menus.js'; import { createResults } from './results.js'; import { createTeach } from './teach.js';
import { lettering } from './letters.js'; import { icon } from './icons.js';
export function create(game) {
  const host = document.getElementById('ui'); host.innerHTML = css(); for (const w of [400, 600]) document.fonts?.load(`${w} 30px Shrine`); const stage = document.createElement('div'); stage.id = 'stage'; host.append(stage);
  const el = (tag, cls, parent) => { const n = document.createElement(tag); if (cls) n.className = cls; parent?.append(n); return n; };
  const S = { toBuild: () => game.base.built.length < 2 && game.save.data.scrap >= 25, busyFight: (p) => game.enemies.live.some((e) => e.alive && e.pos.distanceToSquared(p.pos) < 225), game, el, stage, w: 1920, hidden: false, sound: (name, player) => game.events.emit('ui:sound', { name, player }) };
  const fit = () => { const k = innerHeight / 1080; S.w = innerWidth / k; stage.style.width = S.w + 'px'; stage.style.transform = `scale(${k})`; }; fit(); addEventListener('resize', fit);
  S.settings = createSettings(game, host); S.inp = createUiInput(game, S.settings.get); S.hud = createHud(S); S.shared = createShared(S); S.radial = createRadial(S); S.tree = createTree(S); S.wardrobe = createWardrobe(S); S.results = createResults(S); S.teach = createTeach(S);
  S.shot = createShot(S); S.still = (on) => play(!on && begun && !S.hidden); S.title = createTitle(S); S.select = createSelect(S); S.menus = createMenus(S); S.book = createBook(S);
  const veil = el('div', 'layer off', stage); veil.id = 'veil'; veil.innerHTML = `<div class="moonb">${moon()}</div>` + '<svg viewBox="0 0 150 150" fill="none" stroke="var(--safe)" stroke-width="5" stroke-linecap="round"><path d="M75 12A63 63 0 0 1 138 75"/><path d="M75 126A51 51 0 0 1 24 75" opacity=".6"/><circle cx="75" cy="75" r="24"/></svg><div class="to drop"></div><div class="pr"></div>';
  // Proof that it is working: the number climbs, and a fault is written out instead of a silent wait.
  let since = 0, clock = 0; const pr = () => veil.querySelector('.pr'); game.events.on('loading', ({ done, of, fault }) => { if (fault) { pr().dataset.f = fault; } if (of) pr().dataset.n = Math.round(done / of * 100); });
  const tellTime = () => { const s = Math.round((performance.now() - since) / 1000), n = pr().dataset.n; pr().textContent = pr().dataset.f ? 'Problem: ' + pr().dataset.f : n ? `Preparing ${n}%` + (s > 12 ? `  ·  ${s} s  ·  the first visit takes longest` : '') : 'Building the land'; };
  let begun = false, mode = ''; const play = (on) => { S.hud.root.classList.toggle('off', !on); S.shared.root.classList.toggle('off', !on); };
  // The loading screen must be on the glass before the work starts, or it looks like a freeze. flow.busy holds the game still meanwhile.
  const travel = game.flow.go, frame = () => new Promise((r) => requestAnimationFrame(r)); let coming = false;
  game.flow.go = async (id) => { if (game.test) return travel(id); if (coming || game.flow.busy) return; coming = true; game.flow.busy = true; curtain(id); const t = performance.now(); while (performance.now() - t < 280) await frame(); game.flow.busy = false; try { await travel(id); } finally { coming = false; } };
  function curtain(id) { const L = game.world.levels?.[id]; const line = game.story?.loadingLine?.(id) || ''; veil.querySelector('.to').innerHTML = L ? lettering(L.name) + (line ? `<p>${line}</p>` : '') : ''; veil.className = 'layer fadein'; since = performance.now(); delete pr().dataset.n; delete pr().dataset.f; clearInterval(clock); tellTime(); clock = setInterval(tellTime, 500); }
  S.start = () => { game.save.data.started = true; game.save.write(); game.flow.start(); };
  const quiet = () => { for (let i = 0; i < 2; i++) { S.radial.close(i); S.tree.close(i); S.wardrobe.close(i); } S.menus.close(); S.teach.reset(); };
  game.events.on('scene:leave', () => { quiet(); S.results.then = null; S.results.hide(); S.book.keep(); S.book.close(); S.shot.clear(); });
  game.events.on('scene:enter', ({ sceneId, level }) => { begun = true; S.settled = 0; S.select.close(); S.title.show(false); S.shot.clear(); play(true); veil.className = 'layer off'; clearInterval(clock); const n = ['r1-l1', 'r1-l2', 'r1-l3', 'r1-boss'].indexOf(sceneId); const name = () => S.shared.banner(level.name, n < 0 ? '' : n === 3 ? 'Where Vael sleeps' : 'Mirefall', 3.2); if (S.results.on) S.results.then = name; else name(); });
  game.events.on('raid:start', quiet); play(false); S.title.show(true); S.settings.apply();
  S.inp.onInput(() => { if (game.flow.state === 'title' || game.flow.busy) return; for (let i = 0; i < 2; i++) { S.results.input(i); S.wardrobe.input(i); S.tree.input(i); S.radial.input(i); } });
  return {
    drawsBase: true, showsCombos: true, // jobs 7 and 4 keep their stand-ins quiet
    say: S.shared.say, tell: S.shared.tell, banner: S.shared.banner, lettering, icon,
    // True while this player is in a menu.
    busy: (i) => !!S.inp.owner[i],
    // Hides everything for a cutscene. Call with false to bring it back.
    cinema(on) { S.hidden = on; play(!on && begun); },
    load() {}, unload() {},
    update(dt) {
      dt = Math.max(0, dt); // the first frame after a long load can arrive with a negative step
      if (game.render && mode === '' ) { mode = 'ready'; S.settings.apply(); if (game.flow.state === 'title' && !game.flow.busy) { game.render.setMood('dusk', true); S.shot.set('title'); } }
      if (S.shot.mode && !game.flow.busy) S.shot.update(dt);
      if (S.book.on) { S.book.update(dt); return; }
      if (S.menus.on) { S.menus.update(dt); return; }
      if (game.flow.state === 'title') { if (game.flow.busy) return; if (S.select.on) S.select.update(dt); else S.title.update(dt); return; }
      if (game.flow.busy || game.paused) return;
      if (!S.hidden) S.settled = (S.settled || 0) + dt; game.save.data.played = (game.save.data.played || 0) + dt; S.book.walk(dt); S.hud.update(dt); S.shared.update(dt); S.radial.update(dt); S.tree.update(dt); S.wardrobe.update(dt); S.results.update(dt); if (!S.hidden) S.teach.update(dt);
    },
  };
}
