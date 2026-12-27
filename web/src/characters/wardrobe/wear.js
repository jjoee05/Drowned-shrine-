// The wardrobe: every garment, who wears what, and the dyes. See README.md in this folder.
// wear = { head, chest, shoulders, back, arms, legs, dyes: { slot: dyeId } }. Anything missing means the hero's own piece.
import * as THREE from 'three';
import { MAGIC, PALETTE as C } from '../../core/art.js';
import { shade } from '../tint.js';
import * as upper from './upper.js'; import * as lower from './lower.js';
export const SLOTS = [['head', 'Head'], ['chest', 'Body'], ['shoulders', 'Shoulders'], ['back', 'Back'], ['arms', 'Arms'], ['legs', 'Legs']];
const PIECES = { head: upper.head, shoulders: upper.shoulders, back: upper.back, chest: lower.chest, arms: lower.arms, legs: lower.legs };
// What each hero's own piece is called when anyone may wear it.
const OWN = {
  stormbinder: { head: 'Storm blindfold', chest: 'Storm coat', shoulders: 'Iron pauldrons', back: 'Rod halo', arms: 'Rod gloves', legs: 'Strapped boots' },
  bonesinger: { head: 'Stag skull', chest: 'Bone tunic', shoulders: 'Wolf mantle', back: 'Moss cloak', arms: 'Bone bracers', legs: 'Fur wraps' },
  glasswright: { head: 'Glass mask', chest: 'Plum tailcoat', shoulders: 'Glass cape', back: 'Broken pane', arms: 'Shard sleeves', legs: 'High boots' },
  tidecaller: { head: 'Coral crown', chest: 'Tide robes', shoulders: 'Shell collar', back: 'Bubbles', arms: 'Brass bangles', legs: 'Soft shoes' },
};
export const DYES = Object.entries({ Crimson: shade(C.danger, { l: -0.34, s: -0.34, h: -0.015 }), Ember: shade(C.danger, { l: -0.17, s: -0.34, wash: C.gold, by: 0.4 }), Gold: shade(C.gold, { l: -0.14, s: -0.12 }), Moss: shade(C.moss, { l: -0.12, s: -0.1 }), Pine: shade(C.leaf, { l: -0.12, s: -0.08 }), Teal: shade(C.water, { l: -0.1 }), Deep: shade(C.waterDeep, { l: 0.04 }), Storm: shade(MAGIC.stormbinder.dark, { l: 0.02 }), Plum: shade(MAGIC.glasswright.dark, { l: 0.02 }), Rose: shade(MAGIC.glasswright.edge, { l: -0.27, s: -0.5 }), Bone: shade(C.bone, { l: -0.12 }), Ash: shade(C.stone, { l: -0.12, s: -0.1 }), Ink: shade(C.stoneDark, { l: -0.16 }) }).map(([name, color]) => ({ id: name.toLowerCase(), name, color }));

export const list = (slot, classId) => [classId, ...Object.keys(OWN).filter((c) => c !== classId)].map((id) => ({ id, name: OWN[id][slot], own: id === classId })).concat(Object.entries(PIECES[slot]).map(([id, p]) => ({ id, name: p.name })));
export const wearKey = (w) => (w ? SLOTS.map(([s]) => (w[s] || '') + '.' + (w.dyes?.[s] || '')).join('|') : '') .replace(/^[.|]*$/, '');

// A dye takes over the hue and keeps light, dark and trim apart, so folds, linings and stitched bands still read.
const paint = (color) => { const D = {}, c0 = {}, seen = new Map(); color.getHSL(D, THREE.SRGBColorSpace); return (c, kind) => {
  const k = kind === 0 ? 1 : kind === 7 ? 0.7 : kind === 1 ? 0.62 : 0; if (!k) return c; const key = c.getHex() * 8 + kind, old = seen.get(key); if (old) return old;
  c.getHSL(c0, THREE.SRGBColorSpace); const o = new THREE.Color().setHSL(D.h, Math.min(1, D.s * (c0.l > 0.5 ? 0.55 : 1)), Math.min(0.86, Math.max(0.09, D.l + (c0.l - 0.3) * 0.75)), THREE.SRGBColorSpace), r = c.clone().lerp(o, k); seen.set(key, r); return r; }; };

// Cloth for a mixed outfit. Whatever hangs from the shoulders or the neck keeps outside every skirt worn (cover in cloth.js).
export const sew = (S, specs, make) => (spec) => {
  if (S.off) return { start: 0, spec, weights: () => [[0, 1]] };
  if (S.mixed && /chest|neck/.test(spec.frame || '')) { const more = spec.frame === 'neck' ? 0.065 : 0.058; spec.above = true; delete spec.over; spec.hits = (spec.hits || []).map((h) => (/hips|chest|neck/.test(h[0]) ? [h[0], h[1], h[2] + more, (h[3] ?? h[2]) + more, ...h.slice(4)] : h)); } // room for thicker clothes, a pack or a mantle beneath
  specs.push(spec); return make(spec);
};
const FREE = { stormbinder: 'L', bonesinger: 'L', tidecaller: 'R' }; // the hand that is not on the weapon

export function dressUp(ctx, OUTFITS, host, wear, cast) {
  const { S, K } = ctx, pick = (slot) => { const id = wear?.[slot]; return id && (OUTFITS[id] || PIECES[slot][id]) ? id : host; }, hand = K.hand;
  K.hand = (n, o) => hand(n, { ...o, loose: FREE[host] === n });
  S.dyes = {}; for (const [slot] of SLOTS) { const d = DYES.find((q) => q.id === wear?.dyes?.[slot]); if (d) S.dyes[slot] = paint(d.color); }
  S.mixed = SLOTS.some(([slot]) => pick(slot) !== host);
  const run = (id) => { const from = (S.props || []).length; S.wear = (slot) => (slot === 'base' ? id === host : pick(slot) === id); S.at('legs'); const made = OUTFITS[id].build(ctx); cast.push({ from, to: (S.props || []).length, animator: OUTFITS[id].animator }); return made; };
  const made = run(host); for (const id in OUTFITS) if (id !== host && SLOTS.some(([slot]) => pick(slot) === id)) run(id);
  S.wear = null; for (const [slot] of SLOTS) { const p = PIECES[slot][pick(slot)]; if (p) { S.at(slot); p.build({ ...ctx, k: K.k, up: K.up, T: upper.tones(host), r: S.rand, bulk: host === 'bonesinger' && pick('chest') === host ? 1.18 : 1 }); } }
  S.dye = null; S.off = false; return made;
}
