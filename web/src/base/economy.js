// Money for ten hours, with no grinding. Everything here is per region of about 45 minutes, and node web/src/base/sim.mjs --economy prints the table.
//
// The idea: two currencies, two questions.
//   Scrap asks "what do we defend?"  It pays for buildings. Shared by both players.
//   Essence asks "who are we?"       It pays for class upgrades. Shared as well, spent by either.
//
// Rules the numbers follow
//   1. Playing each level once pays for everything the next raid needs. Nothing is ever worth repeating for money: a level only pays in full the first time.
//   2. The base falls behind if income is hoarded. Income in a region is about 1.15 times what a thoughtful base costs in it, so there is room for two or three mistakes.
//   3. By day, taking a building down returns its full price, so trying another layout is free. A lost raid damages buildings: repairs cost at most 35% of their price and never more than a third of a level's scrap.
//   4. Region 1 gives each player three or four upgrades. After that one path is finished near region 5 and both near region 10, so there is a new choice after almost every level for the whole game.
//   5. Calm activities pay about a tenth of a level. They are a rest, not a job, and they pay once per visit home.
const COST = [40, 60, 100, 140, 190, 280]; // one class path (job 4's upgrade nodes)
export const PATH_COST = COST.reduce((a, b) => a + b, 0), ALL_UPGRADES = PATH_COST * 4; // two players, two paths each
// What a region pays when explored normally: three levels, one old god, three raids.
export const REGIONS = Array.from({ length: 10 }, (_, i) => {
  const r = i + 1, grow = 1 + i * 0.14;
  const scrap = { enemies: Math.round(108 * grow), boss: Math.round(100 * grow), raids: Math.round(150 + i * 75), calm: Math.round(24 * grow) };
  // Region 1 is generous on purpose: three or four upgrades each, so both players feel their class change in the first evening. Then it settles.
  const essence = i ? { enemies: Math.round(105 * (1 + i * 0.03)), boss: 100, raids: Math.round(66 + i * 6), secrets: 36, calm: 14 } : { enemies: 175, boss: 130, raids: 165, secrets: 72, calm: 14 };
  const sum = (o) => Object.values(o).reduce((a, b) => a + b, 0);
  return { region: r, scrap, essence, scrapIn: sum(scrap), essenceIn: sum(essence), scrapOut: Math.round(sum(scrap) / 1.15) };
});
export const START_SCRAP = 60;
// Paid by this module. 
// Enemies carry a listed worth (job 6). It is scaled here so a region pays what the table says: about 60 foes in region 1, and raiders are worth little because there are so many.
export const FOE = { essence: 0.36, scrap: 0.36, raider: 0.13, elite: 4, boss: { essence: 0.65, scrap: 1 }, later: 0.6 }; // later: from region 2 on, essence pays this share
export const PAY = {
  raid: (n) => 30 + n * 10, essenceRaid: (n) => 6 + n * 2, perfect: 15, // perfect: the shrine was never touched
  secret: 12, fish: 4, harvest: 5, champion: 12,
};
// Raids must be possible after bad luck. If a pair is broke when a raid is due, the shrine gives enough for one spire and two walls.
export const MERCY = 40;
