// Threads (job 13): ties the nights, the great creatures and Vael's fight to the story. Only listens to events other modules already send.
// Rules as in data.js: short, plain, and nothing here gives away the turn before Vael is free.
// Said by the Heart after its own line, the first time that step is reached. This is why there is a bell, and why anyone would ring it.
const WHY = { 1: ['Give me the essence you found. I can make you stronger.', 'The drowned have seen my light. They will come. Ring the bell when you are ready for them.'], 2: ['The next road is open. Vael is at the far end of it.'] };
// Whoever leads a night was somebody. Hold until dawn and they get their name back. Key: the name in base/raidplan.js.
const NAMES = {
  'The Toll-Keeper': ['Ansel', 'He rang the bell when the boats were due. He never stopped listening for them.'],
  'She Who Counts the Drowned': ['Maren', 'She was a teacher. She was still counting the children.'],
  'Old Gnaw': ['Button', 'He was guarding a door. The house went long ago. He was a good dog.'],
  'The Ferryman\u2019s Son': ['Tobin', 'His father rowed back for him. They missed each other by one wave.'],
};
// The great creatures nobody has to fight. Key: the name in enemies/roam.js.
const GREAT = {
  'The Lantern Mother': 'When the stag stopped coming, she lit the path herself. Every evening.',
  'The Stair Warden': 'It was told to let nobody up until the sea went down. It kept its promise.',
  'The Hall Hound': 'It smelled your hands before it went. Then it lay down, as if someone had come home.',
};
// What Vael says the first time he falls in each stage. He is harmless then, so nobody reads while dodging.
const FALLEN = { 1: 'Who is there? I hear so many of you.', 2: 'A child is calling. I cannot find her.', 3: 'Take it out. Please. I cannot put them down.' };
// Why waking old machines opens a road: said once, after the very first one. And one line when the two of you turn the sky (job 5's Sky Engine), once per level.
const MACHINE = ['The machine wakes', 'It was built to guide people to the moon. It still knows the way.'];
const SKY = {
  'r1-l1': 'You turned the evening on. The stag used to walk at this hour.',
  'r1-l2': 'They climbed by these stars. The last ones up were carrying children.',
  'r1-l3': 'For a moment, the hall thinks the moon is still up.',
};

export function createThreads(game, { later, show, once, save, step }) {
  const kept = () => (save().names ||= []), E = game.events; let lead = null, phase = 1, spoke = 0;
  const tell = (o, wait) => later(wait, () => show.tell(o)), keep = (name) => { if (kept().includes(name)) return false; kept().push(name); game.save.write(); return true; };
  E.on('scene:enter', ({ sceneId }) => { lead = null; phase = 1; spoke = 0; if (!game.test && sceneId === 'home') why(); });
  function why() { const L = WHY[step()]; if (L && once('why-' + step())) for (const text of L) tell({ who: 'The Heart', text, seconds: 5.5 }, 6.2); }
  E.on('raid:start', () => { lead = null; }); E.on('raid:lost', () => { lead = null; });
  E.on('death', ({ target }) => {
    if (game.test || target.team !== 'enemy') return;
    if (target.champion && NAMES[target.name]) lead = target.name;
    else if (target.roam && GREAT[target.name] && keep(target.name)) tell({ title: target.name, text: GREAT[target.name], seconds: 5.5 }, 3);
  });
  // Dawn: the Heart speaks first (index.js), then the name.
  E.on('raid:won', () => { if (game.test) return; if (lead && keep(lead)) { const [name, text] = NAMES[lead]; tell({ title: `${lead} was ${name}`, text, seconds: 6 }, step() < 7 ? 6.4 : 2.4); } lead = null; why(); });
  E.on('puzzle:solved', () => { if (!game.test && once('machine')) tell({ title: MACHINE[0], text: MACHINE[1], seconds: 5 }, 3.5); });
  E.on('engine:awake', () => { const id = game.flow.sceneId; if (!game.test && SKY[id] && once('sky-' + id)) tell({ text: SKY[id], seconds: 5.5 }, 2.5); });
  E.on('enemies:phase', (e) => { phase = e.phase; });
  E.on('enemies:fallen', () => { if (game.test || spoke >= phase || !FALLEN[phase]) return; spoke = phase; show.tell({ who: 'Vael', text: FALLEN[phase], seconds: 3.6 }); });
  return { pages: () => kept().map((k) => (NAMES[k] ? { id: 'name-' + k, title: NAMES[k][0], text: `${k}. ${NAMES[k][1]}`, place: 'home', placeName: 'Names given back', found: true } : { id: 'great-' + k, title: k, text: GREAT[k] || '', place: '', placeName: 'Those who stayed', found: true })) };
}
