// The story (job 12): the opening, arrivals, memory stones, what the two say to each other, Vael's farewell and the journal. See docs/STORY.md.
//   game.story.pages() found journal pages, pages(true) all    .regions ten regions    .film(id) plays a cinematic
import * as THREE from 'three';
import { MAGIC } from '../core/art.js';
import { REGIONS, STONES, RETURNS, FIRST, HEART, TALK, TALK_LATE, LOADING, NEXT, REASONS, PLACE_NAMES, ENDING } from './data.js';
import { createShow } from './show.js';
import { createStones } from './stones.js';
import { createCinema } from './cinema.js';
import { createThreads } from './threads.js';
import { createEchoes } from './echoes.js';
import { createOrrun } from './orrun.js';
import { FILMS, arrival } from './films.js';
import { builder, stag, ghostMaterials } from './figures.js';
const cap = (s) => s[0].toUpperCase() + s.slice(1), fresh = () => ({ pages: [], seen: {}, talks: 0, step: 0 });
export function createStory(game) {
  const D = () => game.save.data, save = () => { const s = (D().story ||= fresh()); s.pages ||= []; s.seen ||= {}; s.talks ||= 0; s.step ||= 0; return s; };
  const free = () => (D().bossesDone || []).includes('r1-boss'), step = () => Math.min(3, (D().levelsDone || []).filter((id) => id !== 'r1-boss').length) + Math.min(3, D().raidsWon || 0) + (free() ? 1 : 0);
  // A new journey starts the story again.
  const reset = game.save.reset; game.save.reset = function () { reset.call(this); D().story = fresh(); this.write(); };
  const show = createShow(game), cinema = createCinema(game, show), stones = createStones(game, show, { save, step }), queue = []; const echoes = createEchoes(game, { show, stones, save, free }); let hill = null; let start = null, freed = 0, vael = null;
  const reading = () => !!document.querySelector('#stage .res:not(.off)'); // the results of the last level are still up
  const later = (wait, fn) => queue.push({ wait, fn }); // one after another
  function talk() { const s = save(), key = game.players.map((p) => p.classId).sort().join('+'), set = free() ? null : TALK[key]?.[s.talks], lines = set || (free() && !s.seen.late ? TALK_LATE : null); if (!lines) return; if (set) s.talks++; else s.seen.late = 1; game.save.write(); lines.forEach(([who, text], i) => later(i ? 3.4 : 3.9, () => show.tell({ who: who && cap(who), text, seconds: 3.3, color: who && '#' + MAGIC[who].edge.getHexString() }))); }
  function homecoming() { const s = save(), n = step(); if (n <= s.step) return; s.step = n; game.save.write(); const text = RETURNS[n]; if (text) later(2.4, () => show.tell({ who: HEART, text, seconds: 5.5 })); }
  const once = (id) => { const s = save(); if (s.seen[id]) return false; s.seen[id] = 1; game.save.write(); return true; };
  // Films are written around the players' first position, except the ending, which brings them to the edge of the pool.
  const film = (id) => {
    const f = id.startsWith('arrive-') ? arrival(id.slice(7)) : { ...FILMS[id] }; if (!f) return; const P = game.players;
    if (id === 'lower') { const w = game.world.water, y = game.world.waterLevel; w.position.y = y + 0.9; f.tick = (t) => { const k = Math.min(1, Math.max(0, (t - 0.9) / 5)); w.position.y = y + 0.9 * (1 - k * k * (3 - 2 * k)); const on = t > 11.6 && t < 25.4; if (hill) { hill.visible = on; const h = hill.material.uniforms; h.uT.value = t - 11.6; h.uShow.value = Math.min(1, Math.max(0, (t - 11.6) / 0.6)); } if (on && !f.dusk) { f.dusk = true; game.render.setMood?.('dusk', 0.01); } if (!on && f.dusk === true && t > 25) { f.dusk = 1; game.render.setMood?.('day', 0.01); } if (t > 21 && !f.named) { f.named = true; show.place(...NEXT); } if (t > 24.9 && f.named === true) { f.named = 1; show.unplace(); } }; f.done = () => { w.position.y = y; if (hill) hill.visible = false; if (f.dusk === true) game.render.setMood?.('day', 0.01); }; }
    if (id === 'ending') {
      P.forEach((p, i) => { const x = i ? 0.95 : -0.95, z = 8.2; p.pos.set(x, game.world.heightAt(x, z), z); p.yaw = Math.PI; p.vel.set(0, 0, 0); p.downed = false; p.alive = true; p.hp = p.maxHp; game.cameras.rigs[i].yaw = 0; game.cameras.rigs[i].pitch = 0.16; }); f.y = P[0].pos.y; vael.group.position.set(0, Math.max(game.world.heightAt(0, 2), game.world.waterLevel - 0.02), 0); vael.group.visible = true;
      f.tick = (t) => { const u = vael.mats.uniforms; u.uT.value = game.time; u.uK.value = Math.min(1, t / 2.2) * Math.min(1, Math.max(0, (24.6 - t) / 3)); const k = Math.min(1, t / 9); u.uWalk.value = k * k * (3 - 2 * k); }; f.done = () => { vael.group.visible = false; };
    }
    cinema.play(f);
  };
  game.events.on('scene:enter', ({ sceneId }) => {
    queue.length = 0; freed = 0; if (game.test) { if (sceneId === 'home') save().step = step(); return; } const old = (D().levelsDone || []).length > 0;
    if (sceneId === 'home') { if (once('opening') && !old) { start = 'opening'; FIRST.forEach((text, i) => later(i ? 5.2 : 1.6, () => show.tell({ who: HEART, text, seconds: 5 }))); } else if (free() && once('lower')) { start = 'lower'; game.world.water.position.y = game.world.waterLevel + 0.55; } homecoming(); } else if (once('arrive-' + sceneId)) start = 'arrive-' + sceneId;
  });
  game.events.on('scene:leave', () => { cinema.stop(true); stones.stop(); echoes.stop(); show.hush(); queue.length = 0; start = null; freed = 0; });
  game.events.on('raid:start', () => { stones.stop(); echoes.stop(); show.hush(); }); game.events.on('raid:won', homecoming); // the night has the screen; lines wait for dawn
  game.events.on('world:rest', talk); game.events.on('enemies:freed', () => { if (!game.test && once('ending')) freed = 0.01; });
  const threads = createThreads(game, { later, show, once, save, step }); // after our own listeners, so the Heart speaks first
  const api = {
    save, show, stones, echoes, cinema, film, get step() { return step(); },
    // One line for the loading screen of this place.
    loadingLine(id) { const L = LOADING[id]; return L ? L[Math.min(L.length - 1, step())] : ''; },
    pages(all = false) {
      const s = save(), out = [...new Set(D().classes || [])].map((id) => ({ id: 'who-' + id, title: cap(id), text: REASONS[id] || '', place: 'home', placeName: 'Travellers', found: true }));
      for (const q of STONES) { const found = s.pages.includes(q.id); if (found || all) out.push({ id: q.id, title: found ? q.title : '', text: found ? (q.lines || q.turns.map((t) => t[1])).join(' ') : '', place: q.place, placeName: PLACE_NAMES[q.place], found }); }
      out.push(...threads.pages());
      if (free()) out.push({ id: 'vael', title: 'The Stag Is Free', text: ENDING.slice(2).map((l) => l.text).join(' '), place: 'r1-boss', placeName: PLACE_NAMES['r1-boss'], found: true }); return out;
    },
    get regions() { const f = free(); return REGIONS.map((r, i) => ({ ...r, number: i + 1, state: i === 0 ? (f ? 'free' : 'here') : 'locked' })); },
    load(id) { stones.load(id); echoes.load(id); if (id === 'home' && !game.test && free() && !save().seen.lower) { hill ||= createOrrun(); hill.position.set(-300, game.world.waterLevel - 7, -400); hill.rotation.y = 0; game.scene.add(hill); } else if (hill) { game.scene.remove(hill); hill.geometry.dispose(); hill = null; } if (id === 'r1-boss' && !vael) { const B = builder(); stag(B, { drift: [0, 0, 2.6] }); const g = B.motes(40, 2.4).done(), mats = ghostMaterials(), group = new THREE.Group(); [mats.depth, mats.light].forEach((m, i) => { const o = new THREE.Mesh(g, m); o.name = 'fx-memory'; o.renderOrder = 6 + i; o.frustumCulled = false; group.add(o); }); group.visible = false; vael = { group, mats, g }; } if (vael) id === 'r1-boss' ? game.scene.add(vael.group) : game.scene.remove(vael.group); },
    unload() { stones.unload(); echoes.unload(); },
    update(dt) {
      if (start && !(start === 'lower' && reading())) { const id = start; start = null; film(id); } if (freed) { freed += dt; if (freed > 2.2 && !game.cameras.rigs.some((r) => r.override)) { freed = 0; film('ending'); } }
      cinema.update(dt); show.update(dt); stones.update(dt, cinema.on || !!echoes.playing); echoes.update(dt, cinema.on || queue.length > 0 || game.flow.state === 'home');
      if (queue.length && !cinema.on && !stones.playing && !game.base?.raidActive && !reading() && (queue[0].wait -= dt) <= 0) queue.shift().fn();
    },
  };
  return api;
}
export { createStory as create };
