// Boots the game and runs the loop. Every feature is a module folder with an index.js exporting create(game).
import * as THREE from 'three';
import { createEvents } from './events.js';
import { createInput } from './input.js';
import { createEntities } from './entities.js';
import { createSave } from './save.js';
import { createCameras } from './cameras.js';
import { createFlow } from './flow.js';
import { createPerf } from './perf.js';

const ORDER = ['world', 'characters', 'combat', 'enemies', 'puzzles', 'base', 'story', 'ui', 'audio', 'horizon', 'render'];
const params = new URLSearchParams(location.search);
const game = { THREE, scene: new THREE.Scene(), time: 0, dt: 0, paused: false, timeScale: 1, test: params.has('test'), modules: [], canvas: document.getElementById('view') };
game.events = createEvents(); game.input = createInput(); game.entities = createEntities(game); game.save = createSave();
game.players = [0, 1].map((i) => game.entities.add({ team: 'player', kind: 'player', index: i, classId: game.save.data.classes[i], vel: new THREE.Vector3(), grounded: true, downed: false, state: 'idle', stateTime: 0, hp: 100, maxHp: 100, mana: 100, maxMana: 100, stamina: 100, maxStamina: 100 }));
game.cameras = createCameras(game); game.flow = createFlow(game); game.perf = createPerf(game);

for (const name of ORDER) {
  window.__tell?.('step Loading ' + name);
  const mod = await import(`../${name}/index.js`);
  game[name] = mod.create(game); game[name].name = name; game.modules.push(game[name]);
}
window.__tell?.('step Building the world');
await game.world.load('home'); await game.horizon.load('home');

function timed(name, d) { const m = game[name]; if (!m?.update) return; const t = performance.now(); m.update(d); game.perf.part(name, performance.now() - t); }
function step(dt) {
  game.input.update();
  if (game.input.players.some((p) => p.pause.pressed) && game.flow.state !== 'title') { game.paused = !game.paused; game.events.emit('pause', { paused: game.paused }); }
  const d = game.paused || game.flow.busy ? 0 : dt * game.timeScale;
  game.dt = d; game.time += d;
  if (d > 0) {
    game.entities.update(d);
    if (game.flow.state !== 'title') for (const m of ['combat', 'enemies', 'puzzles', 'base', 'story']) timed(m, d);
    timed('characters', d); timed('world', d); game.flow.update(d); game.cameras.update(d);
  }
  timed('ui', dt); timed('audio', dt);
}
let last = performance.now(), told = false;
function frame(now) {
  const real = now - last, dt = Math.min(0.05, real / 1000); last = now;
  if (!game.manual) { const a = performance.now(); step(dt); const b = performance.now(); if (!game.flow.busy) game.render.frame(game.cameras.views(), dt); game.perf.frame(real, b - a, performance.now() - b); }
  if (!told && !game.manual) { told = true; window.__tell?.('ready'); } // the first picture is on the screen
  requestAnimationFrame(frame);
}
window.__game = game; game.step = step; window.__ready = true;
if (params.has('scene')) await game.flow.go(params.get('scene'));
requestAnimationFrame(frame);
