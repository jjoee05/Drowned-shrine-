// Every picture in the interface, drawn in one hand: 64 x 64, round 4-wide strokes, small filled accents (class "f").
const svg = (body, cls = '') => `<svg class="ic ${cls}" viewBox="0 0 64 64" fill="none" stroke="currentColor" stroke-width="4" stroke-linecap="round" stroke-linejoin="round">${body}</svg>`;
const f = (d, o = '') => `<path d="${d}" fill="currentColor" stroke="none" ${o}/>`, p = (d, o = '') => `<path d="${d}" ${o}/>`;
const A = {
  // classes
  stormbinder: f('M39 3L15 36H29L23 61L50 26H35Z') + p('M9 14V34M55 30V50', 'opacity=".75"'),
  bonesinger: p('M32 58V34M32 34C20 34 14 26 13 10M32 34C44 34 50 26 51 10M16 24C10 24 7 20 6 15M48 24C54 24 57 20 58 15M22 31C20 24 22 18 24 14M42 31C44 24 42 18 40 14') + f('M32 42l6 8-6 9-6-9z'),
  glasswright: p('M32 5L52 24L44 56L20 56L12 24Z') + p('M12 24L32 32L52 24M32 32V56M32 5V32', 'opacity=".7"'),
  tidecaller: p('M6 40C16 40 16 14 34 14C48 14 52 26 46 32C42 36 34 34 35 28') + p('M6 52C14 46 20 46 28 52C36 58 44 58 58 48') + p('M50 40L58 36', 'opacity=".6"'),
  // spells
  Chain: p('M6 20L20 26L16 34L32 32L30 42L58 46') + f('M20 26m-6 0a6 6 0 1 0 12 0a6 6 0 1 0-12 0') + f('M32 32m-5 0a5 5 0 1 0 10 0a5 5 0 1 0-10 0') + f('M56 46m-6 0a6 6 0 1 0 12 0a6 6 0 1 0-12 0'),
  Anchor: p('M32 6V50M22 16H42') + p('M14 52C22 60 42 60 50 52') + p('M12 34L20 30M52 34L44 30M14 22L20 24M50 22L44 24', 'opacity=".7"'),
  'Sky Wound': p('M6 20C14 8 24 14 32 12C44 8 52 12 58 20C46 28 18 28 6 20Z') + p('M32 26L24 40H36L28 58') + p('M46 28L42 40M18 28L14 38', 'opacity=".7"'),
  Wolf: p('M8 12L20 20H40L54 10L52 32L34 56L24 50L10 34Z') + f('M22 32l8 3-7 3zM44 31l-8 3 7 3z'),
  Crow: p('M6 26C18 22 24 28 32 36C40 24 50 16 60 14C56 32 46 44 32 48L18 58L22 44C14 40 8 34 6 26Z') + f('M46 22m-3 0a3 3 0 1 0 6 0a3 3 0 1 0-6 0'),
  Requiem: p('M32 60V40M20 44L32 38L44 44M32 38C16 38 10 26 10 8M32 38C48 38 54 26 54 8M12 22L22 14M52 22L42 14M18 32L26 24M46 32L38 24'),
  Mirror: p('M20 6H46L52 32L42 58H16L12 30Z') + p('M22 44L42 18M20 32L32 18', 'opacity=".7"'),
  Echo: p('M30 14m-7 0a7 7 0 1 0 14 0a7 7 0 1 0-14 0M18 56C18 38 22 28 30 28C38 28 42 38 42 56') + p('M46 10C52 14 52 20 47 23M48 32C54 38 56 46 56 56', 'opacity=".6"'),
  Kaleidoscope: p('M32 6L54 19V45L32 58L10 45V19Z') + p('M32 6V58M10 19L54 45M54 19L10 45', 'opacity=".7"') + f('M32 24l7 4v8l-7 4-7-4v-8z'),
  Undertow: p('M52 14C30 4 8 16 10 36C12 54 36 58 46 44C54 30 38 18 28 26C20 34 28 44 36 38') + p('M58 26L52 14L42 18'),
  'Frozen Wave': p('M6 52C8 24 24 8 48 12C38 16 36 26 42 32C48 36 54 34 58 30C58 44 50 52 40 52Z') + p('M18 50L26 28M30 50L32 34', 'opacity=".7"'),
  Drown: p('M32 6C24 18 20 24 20 31C20 40 26 44 32 44C38 44 44 40 44 31C44 24 40 18 32 6Z') + p('M6 48C14 42 20 54 32 48C44 42 50 54 58 48M10 58C20 53 26 62 34 58C42 54 48 60 54 57'),
  // things
  essence: f('M32 4C35 22 42 29 60 32C42 35 35 42 32 60C29 42 22 35 4 32C22 29 29 22 32 4Z'),
  scrap: p('M32 20a12 12 0 1 0 .1 0') + p('M32 6V14M32 50V58M6 32H14M50 32H58M14 14L19 19M45 45L50 50M50 14L45 19M19 45L14 50'),
  heart: f('M32 8L50 28L32 56L14 28Z') + p('M32 2C50 6 60 18 60 32C60 46 50 58 32 62C14 58 4 46 4 32C4 18 14 6 32 2Z', 'opacity=".6"'),
  engine: p('M50 32a18 18 0 1 1-18-18M32 22a10 10 0 1 0 10 10M32 4V14M32 50V60M4 32H14M50 32H60M12 12L19 19M12 52L19 45M52 52L45 45') + f('M44 8a9 9 0 1 0 12 12a10 10 0 0 1-12-12Z'),
  bell: p('M14 46C20 40 18 32 19 24C20 14 26 10 32 10C38 10 44 14 45 24C46 32 44 40 50 46Z') + f('M32 54m-6 0a6 6 0 1 0 12 0a6 6 0 1 0-12 0') + p('M32 4V10'),
  drowned: p('M12 58C10 34 18 10 32 6C46 10 54 34 52 58L42 50L32 58L22 50Z') + f('M22 30l8 4-8 4zM42 30l-8 4 8 4z'),
  gate: p('M14 58V28C14 14 22 6 32 6C42 6 50 14 50 28V58M8 58H56') + p('M32 22V46M24 34H40', 'opacity=".7"'),
  relic: p('M32 6L54 24L32 58L10 24Z') + p('M10 24H54M22 24L32 58L42 24', 'opacity=".7"'),
  sword: p('M50 8L24 38M18 32L32 46M22 42L10 54') + f('M54 4l-3 12-7-7z'),
  guard: p('M32 6L54 14V32C54 46 44 54 32 58C20 54 10 46 10 32V14Z') + p('M22 32L30 40L44 24'),
  star: f('M32 6l7 18 19 1-15 12 5 19-16-11-16 11 5-19L6 25l19-1z'), hand: p('M20 34V16a4 4 0 0 1 8 0V30V10a4 4 0 0 1 8 0V30V14a4 4 0 0 1 8 0V34a4 4 0 0 1 8 0C52 50 46 58 34 58C24 58 20 50 12 40a4 4 0 0 1 8-4'),
  time: p('M32 6a26 26 0 1 0 .1 0') + p('M32 18V32L42 40'), link: p('M22 32a12 12 0 1 0 .1 0', 'transform="translate(0 -12)"') + p('M42 32a12 12 0 1 0 .1 0', 'transform="translate(0 -12)"'),
  up: p('M12 40L32 20L52 40'), warn: f('M32 6L58 36L44 34L32 22L20 34L6 36Z'), check: p('M12 34L26 48L52 18'), lock: p('M16 28H48V54H16ZM22 28V20C22 8 42 8 42 20V28'), close: p('M16 16L48 48M48 16L16 48'),
  // buildings, by id and by shape
  bolt: p('M20 58L26 26H38L44 58M22 46H42') + p('M36 4L28 16H37L30 26'), wall: p('M6 56V34L16 22L26 34V56M22 56V28L32 14L42 28V56M38 56V34L48 22L58 34V56'), frost: p('M32 6V58M10 19L54 45M54 19L10 45M24 10L32 18L40 10M24 54L32 46L40 54'),
  mirror: p('M20 6H46L52 32L42 58H16L12 30Z') + p('M22 44L42 18', 'opacity=".7"'), ember: p('M32 6C36 20 50 26 48 42C46 54 38 58 32 58C24 58 16 52 16 42C16 34 22 32 24 24C28 28 30 30 30 34C34 28 34 16 32 6Z'), ward: p('M14 44C20 38 18 30 19 22C20 12 26 8 32 8C38 8 44 12 45 22C46 30 44 38 50 44Z') + p('M10 54C22 48 42 48 54 54', 'opacity=".7"'),
  cannon: p('M10 46L42 18L52 28L22 54') + p('M46 12L58 24') + p('M8 58H44', 'opacity=".7"') + f('M20 48m-6 0a6 6 0 1 0 12 0a6 6 0 1 0-12 0'), kennel: p('M6 32L32 8L58 32M14 26V56H50V26') + f('M32 34c-7 0-8 8-8 22h16c0-14-1-22-8-22z'), lantern: p('M22 18H42L48 46H16ZM26 18C26 6 38 6 38 18M14 54H50') + f('M32 26l6 8-6 8-6-8z'), hammer: p('M14 22L30 8L42 20L28 34ZM34 28L56 52'),
};
export const icon = (name, cls) => svg(A[name] || A.relic, cls);
const HINTS = [[/cannon/i, 'cannon'], [/bolt|spire/i, 'bolt'], [/wall|root/i, 'wall'], [/frost|font/i, 'frost'], [/mirror|totem/i, 'mirror'], [/ember|trap/i, 'ember'], [/bell|ward/i, 'ward'], [/spirit|kennel/i, 'kennel'], [/mend|lantern/i, 'lantern']];
export const buildingIcon = (id, name = '') => icon(A[id] && id !== 'heart' ? id : HINTS.find(([r]) => r.test(id + ' ' + name))?.[1] || 'hammer');

// Buttons. Controller faces are drawn; the keyboard shows the key.
const KEY = [{ jump: 'Space', dodge: 'V', attack: 'F', heavy: 'G', interact: 'T', parry: 'R', spell1: '1', spell2: '2', ultimate: '3', build: 'B', prev: 'Z', next: 'X', pause: 'Esc', move: 'W A S D', look: 'Q E', view: 'C' },
  { jump: 'Num 0', dodge: 'Num .', attack: 'Num 1', heavy: 'Num 2', interact: 'Num 5', parry: 'Num 3', spell1: 'Num 4', spell2: 'Num 6', ultimate: 'Num 8', build: 'Num 9', prev: 'Num 7', next: 'Num +', pause: 'Enter', move: 'Arrows', look: ', .', view: '/' }];
const FACE = { jump: ['A', 'leaf'], dodge: ['B', 'danger'], attack: ['X', 'cloth'], interact: ['Y', 'gold'] }, SHOULDER = { parry: 'LB', spell1: 'RB', spell2: 'LT', heavy: 'RT' }, PADDIR = { ultimate: 0, next: 90, build: 180, prev: 270 };
export function button(name, player, pad) {
  if (!pad) return `<b class="btn key">${KEY[player][name]}</b>`;
  if (FACE[name]) return `<b class="btn face" style="--c:var(--${FACE[name][1]})">${FACE[name][0]}</b>`;
  if (SHOULDER[name]) return `<b class="btn sh ${name === 'spell2' || name === 'heavy' ? 'tr' : ''}">${SHOULDER[name]}</b>`;
  if (name in PADDIR) return `<b class="btn dp"><svg viewBox="0 0 40 40"><path d="M14 3H26V14H37V26H26V37H14V26H3V14H14Z" fill="var(--ceramic)" stroke="var(--stone)" stroke-width="2"/><path d="M14 3H26V14L20 20L14 14Z" fill="var(--bone)" transform="rotate(${PADDIR[name]} 20 20)"/></svg></b>`;
  if (name === 'pause') return '<b class="btn sh"><svg viewBox="0 0 40 40" width="26" height="26"><path d="M8 12H32M8 20H32M8 28H32" stroke="var(--bone)" stroke-width="4" stroke-linecap="round"/></svg></b>';
  return `<b class="btn stick">${name === 'move' ? 'L' : name === 'view' ? 'R↓' : 'R'}</b>`;
}
