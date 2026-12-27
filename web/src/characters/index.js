// The two travellers. build(classId) makes one character; update() keeps both in step with combat. See README.md.
import { MAGIC } from '../core/art.js';
import { createModel } from './model.js';
const color = (id) => MAGIC[id].edge.getHex();
export const CLASSES = {
  stormbinder: { name: 'Stormbinder', color: color('stormbinder'), blurb: 'Chains lightning from foe to foe' },
  bonesinger: { name: 'Bonesinger', color: color('bonesinger'), blurb: 'Sings spectral beasts out of the earth' },
  glasswright: { name: 'Glasswright', color: color('glasswright'), blurb: 'Bends and copies spells through living mirrors' },
  tidecaller: { name: 'Tidecaller', color: color('tidecaller'), blurb: 'Drowns the ground and rides the wave' },
};
export function create(game) {
  const models = [], timers = [0, 0];
  // Outfit tier 1 to 3, from the best upgrade path that player has bought into.
  const tierOf = (i) => { const best = Math.max(0, ...Object.values(game.save?.data.upgrades?.[i] || {}).map((n) => n | 0)); return best >= 6 ? 3 : best >= 3 ? 2 : 1; };
  function build(classId, tier) { const i = game.players.findIndex((p) => p.classId === classId); return createModel(game, classId, tier ?? tierOf(Math.max(0, i))); }
  function dress(i) { const p = game.players[i], old = models[i]; if (old) { game.scene.remove(old.group); old.dispose(); } models[i] = createModel(game, p.classId, tierOf(i)); models[i].player = p; models[i].group.position.copy(p.pos); models[i].group.rotation.y = p.yaw; game.scene.add(models[i].group); }
  function refresh() { game.players.forEach((p, i) => { p.classId = game.save.data.classes[i]; dress(i); }); }
  if (game.render) refresh(); // render starts last, so in the game the first bodies are made on the first load or update
  return {
    CLASSES, build, refresh, models, load() { if (!models.length) refresh(); models.forEach((m) => m.reset()); },
    update(dt) {
      if (!models.length) refresh();
      game.players.forEach((p, i) => {
        if (models[i].classId === p.classId && models[i].tier !== tierOf(i)) dress(i); // bought an upgrade: the outfit changes at once
        if ((timers[i] -= dt) <= 0) { timers[i] = 0.25; p.fighting = !!game.entities.nearest(p.pos, 13, 'enemy'); } // on guard when something is close
        const m = models[i], title = game.flow?.state === 'title' ? (i ? 1 : -1) : 0; m.group.position.copy(p.pos); m.group.position.x += title * 0.95; m.group.rotation.y = p.yaw - title * 0.35; // side by side on the title screen
        m.pose(p.state, p.stateTime, p);
      });
    },
  };
}
