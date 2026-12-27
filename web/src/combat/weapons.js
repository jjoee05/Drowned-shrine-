// Numbers for the basic attacks. Connect times are agreed with job 3 (animation): 0.18, 0.16, 0.24 and heavy 0.45 s.
// reach in metres, arc in radians either side of straight ahead, lunge is how far the hit carries you, weight drives hit-stop, shake and rumble.
const combo = (a, b, c, heavy) => ({ attack1: { at: 0.18, end: 0.44, cost: 8, weight: 1, ...a }, attack2: { at: 0.16, end: 0.42, cost: 8, weight: 1, ...b }, attack3: { at: 0.24, end: 0.66, cost: 10, weight: 1.7, ...c }, heavy: { at: 0.45, end: 0.9, cost: 22, weight: 2.6, ...heavy } });
export const WEAPONS = {
  stormbinder: { type: 'storm', color: 'stormbinder', burst: 'storm', moves: combo( // rod-spear: long and precise
    { dmg: 12, reach: 3.1, arc: 0.6, lunge: 0.9, fx: 'thrust' }, { dmg: 12, reach: 2.8, arc: 1.2, lunge: 0.5, tilt: 0.35, flip: true }, { dmg: 20, reach: 3.6, arc: 0.6, lunge: 1.7, knock: 6, fx: 'thrust' }, { dmg: 42, reach: 3.4, arc: 1.7, lunge: 1.4, knock: 9, tilt: 1.2, ground: true }) },
  bonesinger: { type: 'spirit', color: 'bonesinger', burst: 'spirit', moves: combo( // staff: wide, slow, heavy
    { dmg: 14, reach: 2.6, arc: 1.4, lunge: 0.6, tilt: 0.2 }, { dmg: 14, reach: 2.6, arc: 1.4, lunge: 0.6, tilt: -0.25, flip: true }, { dmg: 24, reach: 2.9, arc: 3.1, lunge: 0.5, knock: 7 }, { dmg: 46, reach: 3, arc: 1.3, lunge: 1.2, knock: 10, tilt: 1.35, ground: true }) },
  glasswright: { type: 'glass', color: 'glasswright', burst: 'glass', moves: combo( // twin blades: close, two cuts per swing
    { dmg: 7, twin: true, reach: 2.2, arc: 1.2, lunge: 1.2, tilt: 0.6 }, { dmg: 7, twin: true, reach: 2.2, arc: 1.2, lunge: 1.2, tilt: -0.6, flip: true }, { dmg: 12, twin: true, reach: 2.5, arc: 1.9, lunge: 1.8, tilt: 0.1, knock: 4 }, { dmg: 21, twin: true, reach: 2.6, arc: 1.4, lunge: 3.2, tilt: 0.8, knock: 6 }) },
  tidecaller: { type: 'tide', color: 'tidecaller', burst: 'tide', soaks: true, moves: combo( // water whip: longest reach, light hits, soaks
    { dmg: 10, reach: 4.3, arc: 0.9, lunge: 0.2, whip: 1 }, { dmg: 10, reach: 4.3, arc: 0.9, lunge: 0.2, whip: -1 }, { dmg: 17, reach: 4.8, arc: 1.5, lunge: 0.2, whip: 1, knock: -4 }, { dmg: 36, reach: 5.2, arc: 0.8, lunge: 0.4, whip: 0, knock: 8, ground: true }) },
};
