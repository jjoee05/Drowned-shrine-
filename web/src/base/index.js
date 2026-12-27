// Home: the Heart, what you build around it, the nights it must survive, and what you do with your days. Owned by job 7. See README.md for the interface data.
import * as THREE from 'three';
import { damp } from '../core/art.js';
import { BUILDINGS, ORDER, SHRINE, stageOf } from './data.js';
import { MERCY, PAY, REGIONS } from './economy.js';
import { lodReady } from '../core/lod.js';
import { createSurfaces } from './surfaces.js';
import { createBatch } from './batch.js';
import { createShapes } from './pools.js';
import { createBuildings } from './buildings.js';
import { createPowers } from './powers.js';
import { createCannons } from './cannon.js';
import { createHands } from './hands.js';
import { createCraft } from './craft.js';
import { createHomely } from './homely.js';
import { createFort } from './fort.js';
import { createWard } from './ward.js';
import { createHeart } from './heart.js';
import { createMemorial } from './memorial.js';
import { createRaid } from './raid.js';
import { createRelics } from './relics.js';
import { createRewards } from './rewards.js';
import { createCalm } from './calm.js';
import { createMenu } from './menu.js';
import { createPanel } from './panel.js';

export function create(game) {
  const root = new THREE.Group(); root.name = 'base'; game.scene.add(root); const base = { root, power: 1, surfaces: null, batch: null, shapes: null }; let home = false, boss = null;
  base.buildings = createBuildings(game, base); base.heart = createHeart(game, base); base.memorial = createMemorial(game, base); base.raid = createRaid(game, base); base.relics = createRelics(game, base); base.powers = createPowers(game, base); base.cannons = createCannons(game, base); base.hands = createHands(game, base); base.ward = createWard(game, base); base.fort = createFort(game, base); base.calm = createCalm(game, base); base.craft = createCraft(game, base); base.homely = createHomely(game, base);
  base.place = (node, type, free) => home && base.buildings.place(node, type, free); base.startRaid = () => base.raid.start();
  base.lift = (p, share) => { p.downed = false; p.reviving = 0; p.hp = p.maxHp * share; p.invuln = 1.5; game.combat.setState(p, 'idle'); game.combat.fx.burst('heal', p.pos, { count: 2 }); game.combat.fx.ring(p.pos, { color: 'safe', radius: 4, life: 0.6 }); game.events.emit('revived', { player: p }); };
  createRewards(game); const menu = (base.menu = createMenu(game, base));
  const api = {
    // Contract
    BUILDINGS, get built() { return base.buildings.built; }, get shrine() { return base.heart.e; }, get raidActive() { return base.raid.active; }, startRaid: () => base.startRaid(), place: base.place, choice: menu.choice,
    floorAt: (x, z) => (home ? base.craft.floorAt(x, z) : null), craft: base.craft, homely: base.homely,
    // For the interface (README.md)
    ORDER, menu: (i) => menu.get(i), choose: menu.choose, confirm: menu.confirm, upgradesFor: (i) => menu.heart(i), get wave() { return base.raid.wave; }, forecast: () => base.raid.forecast(), cannon: (i) => base.cannons.info(i), upgrade: base.buildings.upgrade, repair: base.buildings.repair, sell: base.buildings.sell, costs: { upgrade: base.buildings.upgradeCost, repair: base.buildings.repairCost, sell: base.buildings.sellValue }, relics: base.relics, REGIONS, get heart() { const e = base.heart.e; return { hp: e?.hp ?? 0, maxHp: e?.maxHp ?? 1, ward: base.ward.left, wardMax: base.ward.holds, pulse: base.ward.ready, stage: stageOf(game.save.data), name: SHRINE.names[stageOf(game.save.data) - 1] }; }, _: base,
  };
  Object.defineProperty(base, 'wave', { get: () => base.raid.wave }); const panel = createPanel(game, api);
  const E = game.events;
  E.on('wipe', () => base.raid.lose('fell')); E.on('boss:start', ({ name }) => { boss = { name, at: game.time }; });
  E.on('level:complete', ({ sceneId }) => { if (boss && game.flow.state === 'boss') base.calm.record(sceneId, boss.name || 'A god', game.time - boss.at); boss = null; });
  api.load = async () => {
    const L = game.world.level, d = game.save.data; home = L.kind === 'home'; if (!home) return; d.upgrades ||= [{}, {}]; d.buildings ||= []; d.scrap = Math.max(0, d.scrap | 0); if (game.flow.raidDue() && d.scrap < MERCY && d.buildings.length < 3) d.scrap = MERCY;
    // Secrets pay a little essence the first time you come home with them.
    const found = (d.secrets || []).length; if (found > (d.secretsPaid || 0)) { d.essence += (found - (d.secretsPaid || 0)) * PAY.secret; d.secretsPaid = found; game.save.write(); }
    await lodReady; base.surfaces = createSurfaces(game); base.batch = createBatch(game, root, base.surfaces); base.shapes = createShapes(); base.heart.load(L); if (d.boon) { base.heart.e.maxHp += d.boon; base.heart.e.hp = base.heart.e.maxHp; } base.ward.load(L); base.fort.load(L); base.memorial.load(); base.cannons.load(); base.craft.load(); base.homely.load(); base.buildings.load(L.buildNodes); base.craft.warm(); base.calm.load(L); base.power = 1; warm();
  };
  // One hidden scrap of everything that only appears later, so the renderer prepares its shaders while the place loads and not in the middle of a fight.
  function warm() { const n0 = game.world.level.buildNodes[0]; menu.prepare(n0); for (let i = 0; i < 2; i++) { base.buildings.ghost(i, n0, 'bolt'); base.buildings.ghost(i, null); } const g = new THREE.Group(), tri = new THREE.BufferGeometry(); g.visible = false; g.name = 'base-warm'; for (const n of ['position', 'normal', 'color']) tri.setAttribute(n, new THREE.BufferAttribute(new Float32Array(9), 3)); const ghost = new THREE.InstancedMesh(tri, base.surfaces.get('ghost'), 1); g.add(ghost); for (const k of ['stone', 'bark', 'wood', 'brass', 'bone', 'leaf', 'ice', 'glow']) g.add(new THREE.Mesh(tri, base.surfaces.get(k))); root.add(g); const z = new THREE.Matrix4().makeScale(0, 0, 0), one = {}; one.k = tri.clone(); one.k.setIndex([0, 1, 2]); for (const k of ['stone', 'bark', 'wood', 'brass', 'bone', 'leaf', 'ice', 'glow']) base.batch.add({ [k]: one.k }, z); }
  E.on('raid:start', () => { base.ward.nightfall(); if (game.save.data.boon) { game.save.data.boon = 0; game.save.write(); } });
  api.unload = () => { if (!home) return; home = false; base.craft.unload(); base.homely.unload(); base.cannons.unload(); base.ward.unload(); base.fort.unload(); base.raid.unload(); menu.unload(); base.powers.unload(); base.buildings.unload(); base.calm.unload(); base.memorial.unload(); base.heart.unload(); base.shapes.dispose(); base.batch.dispose(); base.surfaces.dispose(); root.clear(); };
  api.update = (dt) => {
    base.relics.update(dt); panel.update(dt); if (!home) return; const was = base.power; base.power = damp(base.power, base.raid.power, base.raid.power ? 6 : 3, dt); if (Math.abs(was - base.power) > 0.002) base.surfaces.power(0.06 + 0.94 * base.power);
    base.raid.update(dt); menu.update(dt); base.buildings.update(dt, base.power); base.powers.update(dt, base.power); base.cannons.update(dt, base.power); base.hands.update(dt, menu); base.ward.update(dt); base.fort.update(dt); base.craft.update(dt); base.homely.update(dt); base.heart.update(dt, base.power); base.memorial.update(dt); base.batch.update(); base.calm.update(dt);
  };
  return api;
}
