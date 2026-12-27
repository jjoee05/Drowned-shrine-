// Boots the game and runs the loop. Every feature is a module folder with an index.js exporting create(game).
import * as THREE from 'three';
import { createEvents } from './events.js';
import { createInput } from './input.js';
import { createEntities } from './entities.js';
import { createSave } from './save.js';
import { createCameras } from './cameras.js';
import { createFlow } from './flow.js';

const ORDER = ['world', 'characters', 'combat', 'enemies', 'puzzles', 'base', 'ui', 'audio', 'render'];
const params = new URLSearchParams(location.search);
const game = { THREE, scene: new THREE.Scene(), time: 0, dt: 0, paused: false, timeScale: 1, test: params.has('test'), modules: [], canvas: document.getElementById('view') };
game.events = createEvents(); game.input = createInput(); game.entities = createEntities(game); game.save = createSave();
game.players = [0, 1].map((i) => game.entities.add({ team: 'player', kind: 'player', index: i, classId: game.save.data.classes[i], vel: new THREE.Vector3(), grounded: true, downed: false, state: 'idle', stateTime: 0, hp: 100, maxHp: 100, mana: 100, maxMana: 100, stamina: 100, maxStamina: 100 }));
game.cameras = createCameras(game); game.flow = createFlow(game);

for (const name of ORDER) {
  const mod = await import(`../${name}/index.js`);
  game[name] = mod.create(game); game[name].name = name; game.modules.push(game[name]);
}
await game.world.load('home');

function step(dt) {
  game.input.update();
  if (game.input.players.some((p) => p.pause.pressed) && game.flow.state !== 'title') { game.paused = !game.paused; game.events.emit('pause', { paused: game.paused }); }
  const d = game.paused || game.flow.busy ? 0 : dt * game.timeScale;
  game.dt = d; game.time += d;
  if (d > 0) {
    game.entities.update(d);
    if (game.flow.state !== 'title') for (const m of ['combat', 'enemies', 'puzzles', 'base']) game[m].update?.(d);
    game.characters.update?.(d); game.world.update?.(d); game.flow.update(d); game.cameras.update(d);
  }
  game.ui.update?.(dt); game.audio?.update?.(dt);
}
let last = performance.now();
function frame(now) {
  const dt = Math.min(0.05, (now - last) / 1000); last = now;
  if (!game.manual) { step(dt); if (!game.flow.busy) game.render.frame(game.cameras.views(), dt); }
  requestAnimationFrame(frame);
}
window.__game = game; game.step = step; window.__ready = true;
if (params.has('scene')) await game.flow.go(params.get('scene'));
requestAnimationFrame(frame);
