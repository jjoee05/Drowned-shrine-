// Every number for the eight buildings. Plain data with no imports, so the game and the balance simulation (sim.mjs) read the same table.
// Ids 'bolt' and 'wall' come from the first save format and must never change.
// tiers[n]: cost (scrap, for that tier alone), hp, then whatever the building does. rate is seconds between actions, range is metres.
export const BUILDINGS = {
  bolt: { name: 'Bolt Spire', role: 'Strikes one raider at a time', hint: 'Best behind a wall, where raiders stand still', radius: 1, height: 4.2, tiers: [
    { cost: 20, hp: 90, range: 12, dmg: 13, rate: 0.95, gives: 'Lightning strikes the nearest raider' },
    { cost: 35, hp: 140, range: 13, dmg: 20, rate: 0.85, gives: 'Hits harder and jumps to a second raider', chain: 1 },
    { cost: 60, hp: 210, range: 14.5, dmg: 28, rate: 0.75, gives: 'Jumps twice, and twice as far to soaked raiders', chain: 2 }] },
  wall: { name: 'Root Wall', role: 'Holds raiders in place', hint: 'Raiders stop to break it', radius: 1.5, height: 2, tiers: [
    { cost: 10, hp: 220, thorns: 0, gives: 'Living roots that raiders must break' },
    { cost: 22, hp: 400, thorns: 6, gives: 'Thorns wound whoever strikes it' },
    { cost: 40, hp: 640, thorns: 12, regen: 7, gives: 'Regrows by itself through the night' }] },
  frost: { name: 'Frost Font', role: 'Soaks and slows a wide circle', hint: 'Soaked raiders take double chain lightning', radius: 1, height: 3, tiers: [
    { cost: 25, hp: 100, range: 8, dmg: 4, rate: 1.6, slow: 0.68, gives: 'Cold spray slows and soaks' },
    { cost: 38, hp: 150, range: 9, dmg: 7, rate: 1.4, slow: 0.55, gives: 'Colder and wider' },
    { cost: 65, hp: 220, range: 10.5, dmg: 11, rate: 1.2, slow: 0.42, freeze: 5, gives: 'Every fifth breath freezes them solid' }] },
  mirror: { name: 'Mirror Totem', role: 'A beam that passes through', hint: 'Turns back anything thrown at the shrine', radius: 0.9, height: 4, tiers: [
    { cost: 30, hp: 90, range: 13, dmg: 15, rate: 1.9, pierce: 3, gives: 'A beam through three raiders. Reflects shots nearby' },
    { cost: 45, hp: 140, range: 14, dmg: 24, rate: 1.75, pierce: 4, gives: 'Wider beam, wider shield' },
    { cost: 75, hp: 200, range: 16, dmg: 32, rate: 1.6, pierce: 6, split: true, gives: 'Totems within sight fire together' }] },
  ember: { name: 'Ember Trap', role: 'Bursts under a crowd', hint: 'Raiders walk over it, so put it early on a path', radius: 0.4, height: 0.4, low: true, tiers: [
    { cost: 18, hp: 120, range: 3.2, dmg: 40, rate: 6.5, gives: 'Bursts when raiders step close' },
    { cost: 30, hp: 180, range: 3.8, dmg: 62, rate: 5.8, burn: 6, gives: 'Leaves them burning' },
    { cost: 55, hp: 260, range: 4.4, dmg: 90, rate: 5, burn: 10, gives: 'A bigger burst, sooner ready' }] },
  bell: { name: 'Bell Ward', role: 'Each toll slows and staggers', hint: 'Good beside a wall or a trap', radius: 1, height: 3.4, tiers: [
    { cost: 28, hp: 120, range: 9, dmg: 0, rate: 5.5, slow: 0.5, hold: 2.4, gives: 'A toll slows everything near' },
    { cost: 40, hp: 180, range: 11, dmg: 6, rate: 5, slow: 0.42, hold: 2.8, stagger: 0.5, gives: 'The toll staggers raiders too' },
    { cost: 70, hp: 260, range: 13, dmg: 12, rate: 4.4, slow: 0.35, hold: 3.2, stagger: 0.8, gives: 'A deep toll that breaks an attack' }] },
  kennel: { name: 'Spirit Kennel', role: 'Hounds that hunt by themselves', hint: 'Hounds run to whichever path needs them', radius: 1.2, height: 2.6, tiers: [
    { cost: 35, hp: 130, range: 22, dmg: 11, rate: 1.1, hounds: 1, gives: 'One spirit hound' },
    { cost: 50, hp: 190, range: 26, dmg: 14, rate: 1, hounds: 2, gives: 'Two hounds' },
    { cost: 80, hp: 270, range: 32, dmg: 18, rate: 0.9, hounds: 3, gives: 'A pack of three' }] },
  lantern: { name: 'Mending Lantern', role: 'Heals buildings and both of you', hint: 'Stand in its light to recover', radius: 0.7, height: 3.6, tiers: [
    { cost: 25, hp: 90, range: 8, heal: 4, rate: 1, gives: 'Mends what its light touches' },
    { cost: 40, hp: 140, range: 10, heal: 7, rate: 1, gives: 'Stronger, wider light' },
    { cost: 65, hp: 200, range: 12, heal: 11, rate: 1, revive: true, gives: 'A fallen player in its light rises alone' }] },
};
export const ORDER = Object.keys(BUILDINGS);
// The first interface reads cost and hp straight off the building, so keep tier 1 there too.
for (const id of ORDER) { const B = BUILDINGS[id]; B.id = id; B.cost = B.tiers[0].cost; B.hp = B.tiers[0].hp; }
export const spent = (type, tier) => BUILDINGS[type].tiers.slice(0, tier).reduce((s, t) => s + t.cost, 0);
export const sellValue = (type, tier, hpShare = 1) => Math.floor(spent(type, tier) * 0.7 * (0.5 + 0.5 * hpShare)); // moving a building should cost a little, never sting
export const repairCost = (type, tier, hpShare) => (hpShare >= 0.995 ? 0 : Math.max(1, Math.ceil(spent(type, tier) * 0.35 * (1 - hpShare))));
// The shrine. Region clears set the stage; see stageOf.
export const SHRINE = { hp: [240, 300, 370, 450, 540], regions: [0, 1, 3, 6, 9], names: ['The Broken Ring', 'The Ring Remembers', 'The Ring Turns', 'The Standing Court', 'The Shrine in Flower'] };
export const stageOf = (save) => { const n = (save.bossesDone || []).length; let s = 0; for (let i = 0; i < 5; i++) if (n >= SHRINE.regions[i]) s = i; return s + 1; };
