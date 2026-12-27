// The first meeting. When someone walks up to a machine for the first time, its name and one line of what it is, on their half only.
// Never how it works: DESIGN.md asks for a wordless introduction, and the hints after three minutes do the explaining.
const LINES = {
  bells: ['Drowned Bells', 'The bells remember a song. The water remembers the tune.'],
  moons: ['Two Moons', 'It is broken from everywhere but one place.'],
  shadow: ['Shadow Bridge', 'Carry the light. Your partner walks on the dark it leaves.'],
  water: ['Weight of Water', 'Here you weigh as much as each other needs.'],
  loom: ['Light Loom', 'A thread of old light, and a heart that has gone cold.'],
  clock: ['The Slow Clock', 'Time is not the same on both sides of it.'],
  glyphs: ['Glyph Tongue', 'Nobody living speaks this. It is still listening.'],
  unwatched: ['The Unwatched', 'They are quite still. They were not there before.'],
  rootwire: ['Root and Wire', 'Two lines want to go home, and they are in each other\'s way.'],
  duet: ['Echo Duet', 'Five stones to sing, and only four feet.'],
  engine: ['The Sky Engine', 'It turned the heavens once. It takes two.'],
};
const NEAR = 12.5, CALM = 16, LONG = 5;
export function createMeet(game) {
  const met = [new Set(), new Set()], rest = [0, 0]; let place = null;
  return {
    // A new place starts afresh; coming back after both fell does not repeat anything. The place name has the first nine seconds to itself.
    enter(id) { if (id !== place) { place = id; met.forEach((m) => m.clear()); } rest.fill(9); },
    update(dt, list) {
      for (let i = 0; i < 2; i++) {
        if ((rest[i] -= dt) > 0) continue; const p = game.players[i]; if (p.downed || !game.ui?.tell) continue;
        for (const q of list) {
          if (met[i].has(q.spec.id) || (p.pos.x - q.spec.x) ** 2 + (p.pos.z - q.spec.z) ** 2 > NEAR * NEAR) continue;
          if (q.solved) { met[i].add(q.spec.id); continue; }
          if (game.entities.nearest(p.pos, CALM, 'enemy')) break; // not in the middle of a fight; it will keep
          met[i].add(q.spec.id); rest[i] = LONG + 1; const L = LINES[q.spec.type]; if (L) game.ui.tell({ title: L[0], text: L[1], seconds: LONG, player: i }); game.events.emit('puzzle:meet', { id: q.spec.id, type: q.spec.type, player: i }); break;
        }
      }
    },
  };
}
