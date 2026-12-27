// Surface pictures, painted once by dev/paint.js and saved, so starting the game only loads files and compiles nothing large.
//   A: colour (square-rooted, so darks keep their detail) + height      B: slope x, slope y, roughness, ambient occlusion
import * as THREE from 'three';
// metres: size of one tile. bump: strength of relief. metal: 1 for metals (patina turns it off again). axis: 1 when the grain runs up the object.
export const KIND = {
  stone: { metres: 2.4, bump: 1.15 }, moss: { metres: 1.6, bump: 1.3 }, wood: { metres: 1.6, bump: 0.8 }, brass: { metres: 1.4, bump: 0.55, metal: 1 }, bark: { metres: 1.8, bump: 1.7 }, cloth: { metres: 0.7, bump: 0.5 },
  bone: { metres: 1.2, bump: 0.5 }, ground: { metres: 3.6, bump: 1.25 }, glass: { metres: 2, bump: 0.18 }, leaf: { metres: 0.8, bump: 0.5 }, ceramic: { metres: 1.6, bump: 0.45 }, earth: { metres: 3.2, bump: 1.2 },
};
export async function picture(name, { repeat = false, mip = false, anisotropy = 1, keep = false } = {}) {
  const r = await fetch(new URL(`./baked/${name}.webp`, import.meta.url)); if (!r.ok) throw new Error('missing picture ' + name);
  const image = await createImageBitmap(await r.blob(), { premultiplyAlpha: 'none', colorSpaceConversion: 'none' }), t = new THREE.Texture(image);
  t.flipY = false; t.wrapS = THREE.RepeatWrapping; t.wrapT = repeat ? THREE.RepeatWrapping : THREE.ClampToEdgeWrapping; t.generateMipmaps = mip; t.minFilter = mip ? THREE.LinearMipmapLinearFilter : THREE.LinearFilter; t.anisotropy = anisotropy; t.needsUpdate = true;
  if (!keep) t.onUpdate = () => { t.onUpdate = null; image.close(); }; return t; // the graphics card has its copy now
}
const flat = new THREE.DataTexture(new Uint8Array([128, 128, 128, 128]), 1, 1); flat.needsUpdate = true;
const made = {}, soft = { repeat: true, mip: true, anisotropy: 8 };
await Promise.all(Object.keys(KIND).map(async (k) => { try { const [a, b] = await Promise.all([picture(k + '-a', soft), picture(k + '-b', soft)]); made[k] = { a: { value: a }, b: { value: b }, metres: KIND[k].metres }; } catch (e) { console.warn(e.message); made[k] = { a: { value: flat }, b: { value: flat }, metres: 1 }; } }));
export const textures = (name) => made[name];
const sky = { repeat: false }, one = async (n, o) => { try { return await picture(n, o); } catch (e) { console.warn(e.message); return flat; } };
const names = ['moon', 'moon-whole', 'moon-pieces', 'cloud-day', 'cloud-dusk', 'cloud-night', 'cloud-boss', 'air-day', 'air-dusk', 'light-day', 'light-dusk', 'light-night', 'light-cave', 'light-boss', 'light-raid'], got = await Promise.all(names.map((n) => one(n, n.startsWith('light') ? { keep: true } : n === 'moon-whole' ? { mip: true } : sky)));
names.forEach((n, i) => { if (n.startsWith('light')) got[i].mapping = THREE.CubeUVReflectionMapping; }); // three passes it straight to every standard material; atmosphere.js reads it
export const skyPictures = Object.fromEntries(names.map((n, i) => [n, got[i]]));
