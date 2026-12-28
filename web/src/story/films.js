// The camera work. Heights are metres above the ground where player 1 stands. Everything runs towards -z, under the broken moon.
import { OPENING, ENDING, LOWER, PLACES } from './data.js';
export const FILMS = {
  opening: { id: 'opening', len: 25.6, land: 3.2, arc: 0, lines: OPENING, shots: [
    { from: 0, to: 5.6, eye: [[34, 1.2, 40], [28, 1.6, 30]], look: [[8, 16, -90], [4, 17, -90]], fov: 44 },
    { from: 5.6, to: 10.6, eye: [[-46, 3.5, 6], [-40, 5.5, -8]], look: [[10, 7, -60], [6, 9, -70]], fov: 40 },
    { from: 10.6, to: 15.6, eye: [[13, 7.5, -21], [8, 9.5, -25]], look: [[0, 14, -90], [-3, 20, -90]], fov: 50 },
    { from: 15.6, to: 20.2, eye: [[4.6, 0.9, 6.4], [2.6, 1.2, 6.9]], look: [[0, 2.9, 0], [0, 3.0, 0]], fov: 46 },
    { from: 20.2, to: 25.6, eye: [[1.5, 7.5, 33], [0, 4, 24]], look: [[0, 2.5, 5], [0, 2.2, 5]], fov: 46 }] },
  lower: { id: 'lower', len: 28.6, land: 2.8, arc: 0, lines: LOWER, shots: [
    { from: 0, to: 6.4, eye: [[-28, 1.5, 38], [-25, 1.1, 37]], look: [[-14, 0.3, 26], [-12, 0.2, 24]], fov: 44 },
    { from: 6.4, to: 11.6, eye: [[2.5, 8.5, 36], [0, 7, 32]], look: [[0, 4, 0], [0, 4, 0]], fov: 46 },
    { from: 11.6, to: 25.2, eye: [[-9, 4.5, -30], [-5, 6, -31]], look: [[-262, 46, -400], [-232, 50, -400]], fov: 38, even: true },
    { from: 25.2, to: 28.6, eye: [[0.8, 5, 26], [0, 4, 23]], look: [[0, 2.6, 5], [0, 2.4, 5]], fov: 46 }] },
  ending: { id: 'ending', len: 29.5, land: 2.8, arc: 0, lines: ENDING, shots: [
    { from: 0, to: 10.6, eye: [[4.4, 1.6, 14.2], [3.4, 1.7, 13.4]], look: [[-0.4, 1.7, 0], [-0.3, 1.8, 0]], fov: 31 },
    { from: 10.6, to: 19.6, eye: [[-1.7, 1.5, 7.2], [-1.1, 1.6, 6.1]], look: [[0, 1.6, 2.4], [0, 1.75, 2.4]], fov: 36 },
    { from: 19.6, to: 25, eye: [[0.5, 1.3, 4.0], [0.2, 1.4, 4.7]], look: [[0, 1.25, 8.2], [0, 1.3, 8.2]], fov: 44 }, { from: 25, to: 30, eye: [[1.5, 5.5, 20], [0, 3.6, 15]], look: [[0, 3, 0], [0, 2.4, 0]], fov: 48 }] },
};
const ARRIVE = {
  'r1-l1': { eye: [[-1.4, 4.2, 171], [0.5, 3.4, 170]], look: [[6, 8, 60], [4, 7, 60]], fov: 46 },
  'r1-l2': { eye: [[1.8, 3.8, 141.4], [0.3, 3.2, 140.6]], look: [[4, 14, 60], [2, 10, 70]], fov: 46 },
  'r1-l3': { eye: [[-0.6, 5.2, 134], [0.2, 3.4, 132]], look: [[0, 4, 60], [0, 3, 60]], fov: 50 },
  'r1-boss': { eye: [[0.8, 5.6, 82], [0, 3.8, 78]], look: [[0, 5, 0], [0, 4, 0]], fov: 44 },
};
export const arrival = (id) => ARRIVE[id] && { id: 'arrive-' + id, len: 5.8, land: 1.9, arc: 0, title: PLACES[id], shots: [{ from: 0, to: 5, ...ARRIVE[id] }] };
