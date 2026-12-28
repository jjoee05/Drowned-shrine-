// The two travellers. build(classId) makes one character; update() keeps both in step with combat. See README.md.
import { MAGIC, damp } from '../core/art.js';
import { createModel, prepare } from './model.js';
import { DYES, SLOTS, list } from './wardrobe/wear.js';
import { createMirror } from './wardrobe/mirror.js';
const color = (id) => MAGIC[id].edge.getHex();
export const CLASSES = {
  stormbinder: { name: 'Stormbinder', color: color('stormbinder'), blurb: 'Chains lightning from foe to foe' },
  bonesinger: { name: 'Bonesinger', color: color('bonesinger'), blurb: 'Sings spectral beasts out of the earth' },
  glasswright: { name: 'Glasswright', color: color('glasswright'), blurb: 'Bends and copies spells through living mirrors' },
  tidecaller: { name: 'Tidecaller', color: color('tidecaller'), blurb: 'Drowns the ground and rides the wave' },
};
export function create(game) {
  const models = [], timers = [0, 0]; let mirror = null;
  // Four looks: plain, then richer at levels 1, 3 and 6 of the best upgrade path.
  const tierOf = (i) => { const best = Math.max(0, ...Object.values(game.save?.data.upgrades?.[i] || {}).map((n) => n | 0)); return best >= 6 ? 4 : best >= 3 ? 3 : best >= 1 ? 2 : 1; };
  // Clothes are kept for each player and each class, so changing class never mixes up two outfits. See wardrobe/.
  const wearOf = (i, id = game.players[i]?.classId) => game.save?.data.wear?.[i]?.[id] || null;
  function build(classId, tier, wear) { const i = game.players.findIndex((p) => p.classId === classId); return createModel(game, classId, tier ?? tierOf(Math.max(0, i)), wear === undefined ? (i < 0 ? null : wearOf(i, classId)) : wear); }
  function dress(i) { const p = game.players[i], old = models[i]; if (old) { game.scene.remove(old.group); old.dispose(); } const cheering = old?.cheer || 0; models[i] = createModel(game, p.classId, tierOf(i), wearOf(i, p.classId)); models[i].cheer = cheering; models[i].player = p; models[i].group.position.copy(p.pos); models[i].group.rotation.y = p.yaw; game.scene.add(models[i].group); }
  // Steps under the feet are real. The body glides over them; the feet find each one by themselves.
  function climb(m, p, dt) { const y = p.pos.y; if (m.y === undefined || !p.grounded || Math.abs(m.y - y) > 0.6) return (m.y = p.grounded || m.y === undefined || y > m.y ? y : Math.max(y, m.y - 14 * dt)); return (m.y = damp(m.y, y, 17, dt)); }
  // A pair: how close they stand, and what they have just done together.
  const cheer = () => { for (const m of models) m.cheer = 2.4; };
  for (const e of ['puzzle:solved', 'raid:won', 'level:complete']) game.events.on(e, cheer);
  game.events.on('base:learned', ({ player } = {}) => { const i = player?.index ?? player; if (models[i]) models[i].cheer = 2.4; });
  for (const e of ['block', 'parry']) game.events.on(e, ({ target } = {}) => { const i = game.players.indexOf(target); if (models[i]) models[i].jolt = 1; }); // the blow is felt through the weapon
  function bond() {
    const a = game.players[0], b = game.players[1], dx = b.pos.x - a.pos.x, dy = b.pos.y - a.pos.y, dz = b.pos.z - a.pos.z, d2 = dx * dx + dy * dy + dz * dz, near = d2 < 10.24 && !a.downed && !b.downed, there = Math.atan2(dx, dz);
    for (let i = 0; i < 2; i++) { const m = models[i], turn = there + i * Math.PI - game.players[i].yaw; m.bondTo = near ? 1 : 0; m.apart = near || d2 > 484 ? 0 : 1; m.look = Math.atan2(Math.sin(turn), Math.cos(turn)); }
  }
  function refresh() { game.players.forEach((p, i) => { p.classId = game.save.data.classes[i]; dress(i); }); }
  if (game.render) refresh(); // render starts last, so in the game the first bodies are made on the first load or update
  return {
    CLASSES, build, refresh, models, dress, wearOf, SLOTS, DYES, pieces: list, get mirror() { return mirror; }, load() { if (!models.length) refresh(); if (game.flow) { mirror ||= createMirror(game); mirror.place(); } models.forEach((m) => m.reset()); if (game.world?.level?.kind === 'home') models.forEach((m) => prepare(m.classId, Math.min(4, m.tier + 1), wearOf(models.indexOf(m)))); },
    update(dt) {
      if (!models.length) refresh();
      bond();
      game.players.forEach((p, i) => {
        if ((timers[i] -= dt) <= 0) { timers[i] = 0.25; p.fighting = !!game.entities.nearest(p.pos, 13, 'enemy'); if (models[i].classId === p.classId && models[i].tier !== tierOf(i)) dress(i); } // on guard when something is close; and an upgrade just bought changes the outfit
        const m = models[i], title = game.flow?.state === 'title' ? (i ? 1 : -1) : 0; m.group.position.copy(p.pos); m.group.position.x += title * 0.95; m.group.position.y = climb(m, p, dt); m.group.rotation.y = p.yaw - title * 0.35; // side by side on the title screen
        m.pose(p.state, p.stateTime, p);
      });
    },
  };
}
