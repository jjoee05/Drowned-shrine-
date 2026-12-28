// Every word the story says, and where. Plain data. Rules: short, plain, true to docs/STORY.md. Nothing here may give away the turn before Vael is free.
export const REGIONS = [
  { id: 'mirefall', name: 'Mirefall', god: 'Vael, the Moon-Drowned Stag', line: 'He walked lost children home. Now he cannot find the way himself.' },
  { id: 'amber', name: 'Amber Steppe', god: 'Orrun, the Walking Hill', line: 'A village sleeps on his back. He has not dared to stop since.' },
  { id: 'reef', name: 'The Glass Reef', god: 'Sessary, the Thousand Panes', line: 'She kept a window for everyone she loved. She has run out of wall.' },
  { id: 'spires', name: 'Hollow Spires', god: 'The Bell Mother', line: 'She still rings for supper. Nobody has come for a hundred years.' },
  { id: 'orchard', name: 'Ashen Orchard', god: 'Cindergaunt', line: 'He lit one tree to keep the frost away. It worked too well.' },
  { id: 'still', name: 'The Still', god: 'Ithe, Who Stopped the Rain', line: 'One drop was going to hurt someone. She stopped them all.' },
  { id: 'rootdeep', name: 'Rootdeep', god: 'The Gardener Engine', line: 'It was told to make things grow. Nobody told it when to finish.' },
  { id: 'skerry', name: 'Skerry Lights', god: 'Morrow and Marrow, the twin eels', line: 'One guides the ships in. The other asks them to turn back.' },
  { id: 'upside', name: 'The Upside Lake', god: 'The Reflection of You Both', line: 'It remembers all that you forgot. It would like to talk.' },
  { id: 'first', name: 'The First Shrine', god: 'The One Who Drowned the World', line: 'Two names were carved here. Someone scratched them out.' },
];
export const OPENING = [
  { at: 1.0, sec: 4.2, text: 'There was a moon here once. People built it.' },
  { at: 6.0, sec: 4.0, text: 'Every night, it held back the sea.' },
  { at: 11.0, sec: 4.2, text: 'Then one night, it stopped.' },
  { at: 16.0, sec: 3.8, text: 'This is the last of its light.' },
  { at: 20.6, sec: 3.8, text: 'It was in your hands when you woke.' },
];
// Memory stones. x, z is a wish: stones.js finds clear ground beside it. after: how many steps of the journey (levels, raids, gods) must be done.
// pair: each half of the screen gets its own words, in turns. turns: [player, words]. scene: the light figures, see figures.js.
export const STONES = [
  { id: 'home-1', place: 'home', x: -4.6, z: 27, title: 'The First Night', scene: 'arrival', lines: ['Two people walked out of the water here.', 'They held hands until they had to hold the light.'] },
  { id: 'home-2', place: 'home', x: -22, z: 15, after: 1, title: 'A Place for Two', scene: 'table', pair: true, turns: [[0, 'One cup is mine.'], [1, 'One cup is yours.'], [0, 'If I forget which,'], [1, 'drink from both.']] },
  { id: 'home-3', place: 'home', x: -9, z: 33, after: 3, title: 'The Drowned', scene: 'names', lines: ['The drowned are not monsters. They lost their names.', 'They come at night because your light sounds like someone calling.'] },
  { id: 'home-4', place: 'home', x: 13, z: -16, after: 5, title: 'The Scratched Stone', scene: 'scratch', pair: true, turns: [[0, 'Take our names off the wall.'], [1, 'Then nobody can thank us.'], [0, 'And nobody can blame us.'], [1, 'Will we remember?']] },
  { id: 'home-5', place: 'home', x: 9, z: 33, after: 7, title: 'Under the Waterline', scene: 'arrival2', lines: ['The water has gone down. This stone was under it.', 'It shows two people. They have your walk.'] },

  { id: 'l1-1', place: 'r1-l1', x: 19, z: 131, title: 'The Evening Walk', scene: 'lanterns', lines: ['Every evening a stag walked this path.', 'Children hung lanterns on his horns, so nobody got lost.'] },
  { id: 'l1-2', place: 'r1-l1', x: 3, z: 91, title: 'What Sleeps in the West', scene: 'point', pair: true, turns: [[0, 'Follow the small path west.'], [1, 'A stone bud sleeps there.'], [0, 'One spell will not wake it.'], [1, 'Two at once will.']] },
  { id: 'l1-3', place: 'r1-l1', x: 1, z: -26, title: 'Supper', scene: 'supper', lines: ['She called her son in to eat.', 'Then she stood at the door, and could not find his name.'] },
  { id: 'l1-4', place: 'r1-l1', x: 6, z: -174, title: 'The Last Walk', scene: 'lastwalk', lines: ['A piece of the moon fell here, still full of voices.', 'The stag swallowed it, so that the sea could not.'] },

  { id: 'l2-1', place: 'r1-l2', x: 12, z: 101, title: 'The Builders', scene: 'builders', lines: ['They lived below the sea, so they built a moon.', 'They named it Lull, because it sang the water to sleep.'] },
  { id: 'l2-2', place: 'r1-l2', x: -30, z: -130, title: 'What It Burned', scene: 'sleepers', lines: ['A moon needs something to burn.', 'It took one small memory a night from everyone asleep.'] },
  { id: 'l2-3', place: 'r1-l2', x: 1, z: -76, title: 'Past the Slow Clock', scene: 'point', pair: true, turns: [[0, 'Past the slow clock'], [1, 'the path looks finished.'], [0, 'It is not. Go to the edge.'], [1, 'Cast as one.']] },
  { id: 'l2-4', place: 'r1-l2', x: 1, z: -153, title: 'The Carved Name', scene: 'father', lines: ['He carved his daughter\u2019s name so he could not lose it.', 'In the morning he asked who she was.'] },

  { id: 'l3-1', place: 'r1-l3', x: 9, z: 92, title: 'The Watch', scene: 'watch', lines: ['Two keepers watched the moon each night.', 'One could turn it. Only both could stop it.'] },
  { id: 'l3-2', place: 'r1-l3', x: -30, z: 74, title: 'The Long List', scene: 'list', lines: ['They read the list of everything it had taken.', 'It was longer than the stair.'] },
  { id: 'l3-3', place: 'r1-l3', x: 15, z: 14, title: 'Before the Lever', scene: 'lever', pair: true, turns: [[0, 'If we stop it,'], [1, 'the sea comes in.'], [0, 'If we do not,'], [1, 'we forget who we are saving.']] },
  { id: 'l3-4', place: 'r1-l3', x: 8.5, z: -114.5, title: 'Ten Gods', scene: 'gods', lines: ['When the pieces fell, ten gods swallowed them.', 'Not to steal them. To keep every name dry.'] },

  { id: 'boss-1', place: 'r1-boss', x: 5, z: 66, title: 'Before the Pool', scene: 'lanterns', pair: true, turns: [[0, 'He is not angry.'], [1, 'He is full.'], [0, 'Go in gently.'], [1, 'Go in together.']] },
];
// Vael is free. who: '' is nobody's voice. The last line is the turn.
export const ENDING = [
  { at: 2.0, sec: 3.4, who: 'Vael', text: 'Thank you. It was so loud in there.' },
  { at: 6.0, sec: 4.0, who: 'Vael', text: 'I kept every name in Mirefall. Now I can give them back.' },
  { at: 11.0, sec: 3.6, who: 'Vael', text: 'But the moon did not break.' },
  { at: 15.2, sec: 3.8, who: 'Vael', text: 'Two people stopped it. I saw their hands.' },
  { at: 20.2, sec: 4.2, who: 'Vael', text: 'They were yours.' },
];
export const LOWER = [{ at: 1.2, sec: 4, text: 'The sea has let go of a little of the land.' }, { at: 7.2, sec: 3.6, text: 'Nine pieces are still out there.' }, { at: 12.8, sec: 4, text: 'Past the water, a hill has begun to walk.' }, { at: 17.4, sec: 3.6, text: 'There are lights on its back.' }];
export const NEXT = ['Amber Steppe', 'Orrun, the Walking Hill']; // the promise of region 2
export const HEART = 'The Heart';
// One new line each time you come home or a night ends. Index: steps done.
export const FIRST = ['Ten old gods each hold a piece of the moon.', 'Vael is the nearest. Past the marsh. Help him let go.']; // said once, after the opening
export const RETURNS = [null,
  'You brought light back. I can feel my edges again.', 'They were not angry tonight. They were looking for their names.',
  'You climbed that stair so easily. Have you been there before?', 'One of the drowned waved at you. Did you see?',
  'The machine in the hall knew you both. It would not tell me how.', 'Vael is close now. He is not cruel. He is tired.',
  'I am brighter. So why do I want the other nine?'];
// What a level is called, and one short thing about it, on first arrival.
export const PLACES = {
  'r1-l1': ['Lantern Marsh', 'Somebody still lights them.'], 'r1-l2': ['The Sunken Stair', 'It was built by people who lived below the sea.'],
  'r1-l3': ['Hall of the Quiet Machine', 'It has been waiting for two.'], 'r1-boss': ['The Moon Pool', 'He can hear you coming.'],
};
// Why each of the four walks on. For the journal.
export const REASONS = {
  stormbinder: 'Counts between lightning and thunder. Someone taught that, long ago. The counting stayed and the someone did not.',
  tidecaller: 'Carries a key to a blue door. The door is under the sea, and somebody may still be waiting behind it.',
  bonesinger: 'Hums one song to the dead. It has no ending. It must have had one.',
  glasswright: 'Can make any face in glass except one. Wears the mask until that face comes back.',
};
const S = 'stormbinder', T = 'tidecaller', B = 'bonesinger', G = 'glasswright';
// Said when the two rest on a bench. First rest, second rest. Key: the two classes in alphabetical order.
export const TALK = {
  [B + '+' + G]: [[[B, 'Do you sleep in the mask?'], [G, 'I took it off once. I did not know who woke up.'], [B, 'I did. It was you.']], [[G, 'Sing me the part you know.'], [B, 'That is the part I know.'], [G, 'Then I will be quiet in the right place.']]],
  [B + '+' + S]: [[[B, 'You count in every storm.'], [S, 'You hum, and you always stop at the same place.'], [B, 'I do not have the end of it.']], [[S, 'Hum it again. I will count.'], [B, 'That is strange.'], [S, 'It fits.']]],
  [B + '+' + T]: [[[T, 'The water knows your song.'], [B, 'Does it know the ending?'], [T, 'It goes quiet there too.']], [[B, 'Who is behind your blue door?'], [T, 'Someone who is cross that I am late.'], [B, 'Then we should hurry.']]],
  [G + '+' + S]: [[[G, 'I can make any face in glass. Not mine.'], [S, 'You laugh with your shoulders. Start there.']], [[S, 'You jumped before the thunder.'], [G, 'You said three. I always listen for it.'], [S, 'We met yesterday.']]],
  [G + '+' + T]: [[[G, 'Your key is worn on one side.'], [T, 'So I came home often.'], [G, 'So someone kept the door.']], [[T, 'Can you see yourself in the water?'], [G, 'No. But I can see who is next to me.']]],
  [S + '+' + T]: [[[S, 'You talk to the water.'], [T, 'I ask it for a house with a blue door.'], [S, 'Then we go down until we find it.']], [[T, 'Why do you count after lightning?'], [S, 'Someone taught me to.'], [T, 'Someone was afraid you would be.']]],
};
export const TALK_LATE = [['', 'Neither of you says it.'], ['', 'You both look at your hands.']]; // after the turn
export const PLACE_NAMES = { home: 'The Drowned Shrine', 'r1-l1': 'Lantern Marsh', 'r1-l2': 'The Sunken Stair', 'r1-l3': 'Hall of the Quiet Machine', 'r1-boss': 'The Moon Pool' };
// One line for the loading screen. A list is read in order of progress: steps done 0, 1, 2 and so on; the last one stays.
export const LOADING = {
  home: ['Somebody kept a light here for you.', 'The door is open. It always was.', 'The water is quiet tonight.', 'Two cups on the table.', 'The bell remembers every night.', 'The Heart has been humming.', 'The Heart did not sleep.', 'The water is lower than you left it.'],
  'r1-l1': ['A stag walked here every evening.'], 'r1-l2': ['They carried a moon up these steps.'], 'r1-l3': ['Two chairs. One lever.'], 'r1-boss': ['He was never this big.'],
};
// Small things between the fights, so no long walk is empty. link: the path, t: how far along it. say: [which of the two speaks, words]. sight: figures of light, no words.
export const ECHOES = {
  'r1-l1': [
    { id: 'e1a', link: 'start-brook', t: 0.42, say: [[0, 'All the lanterns are lit.'], [1, 'Who lights them?']] }, { id: 'e1b', link: 'brook-meadow', t: 0.5, sight: 'runner' },
    { id: 'e1c', link: 'meadow-bells', t: 0.5, say: [[1, 'My feet know this path.'], [0, 'So do mine.']] }, { id: 'e1d', link: 'reeds-moons', t: 0.5, sight: 'leaving' },
    { id: 'e1e', link: 'moons-tree', t: 0.62, say: [[0, 'Did you dream last night?'], [1, 'No. I never have. You?'], [0, 'Never.']] }, { id: 'e1f', link: 'tree-shadow', t: 0.45, say: [[1, 'This fell out of the sky.'], [0, 'It is still warm.']] },
    { id: 'e1g', link: 'still-hollow', t: 0.42, sight: 'stagwalk' }, { id: 'e1h', link: 'hollow-end', t: 0.6, say: [[0, 'Do you hear him?'], [1, 'I hear everybody.']] }],
  'r1-l2': [
    { id: 'e2a', link: 'start-court', t: 0.35, say: [[1, 'Forty-one steps to the first landing.'], [0, 'How do you know?'], [1, 'I do not know.']] }, { id: 'e2b', link: 'court-water', t: 0.5, sight: 'climbers' },
    { id: 'e2c', link: 'water-falls', t: 0.5, say: [[0, 'Somebody cut a name here.'], [1, 'Read it to me.'], [0, 'It has been rubbed out.']] }, { id: 'e2d', link: 'view-loom', t: 0.5, sight: 'pairwalk' },
    { id: 'e2e', link: 'loom-ledge', t: 0.5, say: [[1, 'Look how low we started.'], [0, 'Look how low they lived.']] }, { id: 'e2f', link: 'ledge-clock', t: 0.6, sight: 'father' },
    { id: 'e2g', link: 'clock-rest', t: 0.45, say: [[0, 'What is the first thing you remember?'], [1, 'You. Waking up.'], [0, 'Me too. You.']] }, { id: 'e2h', link: 'crown-end', t: 0.45, say: [[1, 'The moon looks closer from here.'], [0, 'It looks like it is waiting.']] }],
  'r1-l3': [
    { id: 'e3a', link: 'start-nave', t: 0.4, say: [[0, 'The lights came on.'], [1, 'We did not touch anything.']] }, { id: 'e3b', link: 'nave-heart', t: 0.55, sight: 'pairwalk' }, { id: 'e3c', link: 'glyphs-heart', t: 0.5, say: [[1, 'I can read some of this.'], [0, 'What does it say?'], [1, 'Good evening.']] },
    { id: 'e3d', link: 'heart-duet', t: 0.5, say: [[0, 'Everything here has two handles.'], [1, 'It must have been lonely for one.']] }, { id: 'e3e', link: 'heart-rootwire', t: 0.5, sight: 'climbers' }, { id: 'e3f', link: 'unwatched-heart', t: 0.5, say: [[1, 'The statues have no names under them.'], [0, 'Two of them have no faces either.']] },
    { id: 'e3g', link: 'deep-vault', t: 0.5, sight: 'leaving' }, { id: 'e3h', link: 'vault-end', t: 0.45, say: [[1, 'What if he is angry?'], [0, 'Then we listen first.']] }],
  'r1-boss': [{ id: 'e4a', link: 'pool-south', t: 0.62, sight: 'children' }],
};
