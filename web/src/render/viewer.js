// Test stage for the renderer: a small flooded shrine with every surface in it. Open /src/render/viewer.html
//   ?cam=shore|gate|kinds|water|forest|sun   &mood=day|dusk|night|cave|boss   &split   &still (no loop, for photographs)
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { rng, fbm, GLOW, PALETTE } from '../core/art.js';
import { create } from './index.js';

const Q = new URLSearchParams(location.search), scene = new THREE.Scene(), root = new THREE.Group(); scene.add(root);
const smooth = THREE.MathUtils.smoothstep, heightAt = (x, z) => { const d = Math.hypot(x * 0.8 + 4, z + 16); return -2.6 + smooth(d, 9, 30) * 3 + fbm(x * 0.05 + 9, z * 0.05 + 4, { seed: 3 }) * 2.4 * smooth(d, 14, 60) + smooth(d, 48, 95) * 9 * fbm(x * 0.03, z * 0.03, { seed: 8 }); };
const level = { name: 'viewer', kind: 'home', mood: Q.get('mood') || 'day' }, player = (x, z) => ({ pos: new THREE.Vector3(x, heightAt(x, z), z), radius: 0.5 });
const game = { THREE, scene, time: 0, paused: false, test: Q.has('still'), canvas: document.getElementById('view'), players: [player(-3, 9), player(2, 8)], entities: { list: [] }, world: { root, level, heightAt, wind: null } };
game.entities.list = game.players; const R = create(game), M = R.material, r = rng(7);
const add = (g, m, x, y, z, o = {}) => { const k = new THREE.Mesh(g, m); k.position.set(x, y, z); k.rotation.set(o.rx || 0, o.ry || 0, o.rz || 0); k.castShadow = k.receiveShadow = true; root.add(k); return k; };
const box = (x, y, z, b = 0.06) => new RoundedBoxGeometry(x, y, z, 3, b), Y = (x, z) => heightAt(x, z);
const rock = (s, seed) => { let g = new THREE.IcosahedronGeometry(s, 5); g.deleteAttribute('uv'); g.deleteAttribute('normal'); g = mergeVertices(g, 1e-4); const p = g.attributes.position, v = new THREE.Vector3(); for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i); const n = v.clone().normalize(), k = Math.floor((fbm(n.x * 2 + 5, n.y * 2 + n.z * 2 + 5, { seed }) * 6)) / 6; v.multiplyScalar(0.62 + 0.3 * fbm(n.x * 1.6 + 9, n.z * 1.6 + n.y + 9, { seed: seed + 1 }) + k * 0.4); v.y *= 0.72; p.setXYZ(i, v.x, v.y, v.z); } g.computeVertexNormals(); return g; };

const gg = new THREE.PlaneGeometry(260, 260, 220, 220).rotateX(-Math.PI / 2), gp = gg.attributes.position; for (let i = 0; i < gp.count; i++) gp.setY(i, heightAt(gp.getX(i), gp.getZ(i))); gg.computeVertexNormals(); const ground = add(gg, M('ground'), 0, 0, 0); ground.castShadow = false;
root.add(R.createWater({ size: 900, level: -0.7, bedSize: 240 }));
// gate, steps, columns
for (const s of [-1, 1]) { const x = s * 2.5, z = -9; add(new THREE.CylinderGeometry(0.42, 0.55, 6.2, 20, 12), M('stone', { glyph: 1 }), x, Y(x, z) + 3, z, { rz: s * 0.03 }); add(box(1.5, 0.7, 1.5, 0.09), M('stone', { moss: 0.9 }), x, Y(x, z) + 0.35, z); }
add(box(8, 0.62, 0.9, 0.08), M('stone'), 0, Y(2.5, -9) + 6.1, -9, { rz: 0.02 }); add(box(6.4, 0.42, 0.6, 0.06), M('wood', { grain: 'x' }), 0, Y(2.5, -9) + 5.1, -9);
for (let i = 0; i < 7; i++) add(box(4 - i * 0.12, 0.35, 1.1, 0.07), M('stone', { moss: 0.7 }), (r() - 0.5) * 0.2, 0.1 - i * 0.21, 2.6 - i * 1.0, { ry: (r() - 0.5) * 0.06 });
for (let i = 0; i < 6; i++) { const a = i * 1.05 + 0.5, x = Math.cos(a) * 11 - 2, z = Math.sin(a) * 9 - 15, h = 2 + r() * 4; add(new THREE.CylinderGeometry(0.5, 0.6, h, 18, 8), M('stone'), x, Y(x, z) + h * 0.42, z, { rz: (r() - 0.5) * 0.2, rx: (r() - 0.5) * 0.2 }); }
for (let i = 0; i < 26; i++) { const a = r() * 6.28, d = 12 + r() * 26, x = Math.cos(a) * d, z = Math.sin(a) * d - 10, s = 0.4 + r() * r() * 2.6; if (Math.hypot(x, z - 9) < 6) continue; add(rock(s, i), M('stone'), x, Y(x, z) + s * 0.12, z, { ry: r() * 6 }); }
// half-buried machine ring
add(new THREE.TorusGeometry(4.6, 0.55, 14, 90), M('ceramic', { space: 'world', glyph: 1, moss: 0.55 }), -10, -0.2, -17, { rx: 0.25, ry: 0.6 }); add(new THREE.TorusGeometry(3.7, 0.16, 10, 90), M('brass'), -10, -0.2, -17, { rx: 0.25, ry: 0.6 });
// trees
const lg = new THREE.BufferGeometry(); lg.setAttribute('position', new THREE.Float32BufferAttribute([0, 0, 0, 0.13, 0.2, 0.03, 0, 0.46, 0, -0.13, 0.2, 0.03], 3)); lg.setIndex([0, 1, 2, 0, 2, 3]); lg.computeVertexNormals();
for (let t = 0; t < 13; t++) { const a = t * 0.52 + 0.2, d = 17 + r() * 12, x = Math.cos(a) * d * 1.2, z = Math.sin(a) * d - 12 - 6 * (t % 2), h = 8 + r() * 6; if (Math.hypot(x, z - 9) < 7 || (Math.abs(x) < 6 && z > -20)) continue; const g = new THREE.CylinderGeometry(0.16, 0.5, h, 12, 10); const p = g.attributes.position; for (let i = 0; i < p.count; i++) { const y = p.getY(i) / h + 0.5; p.setX(i, p.getX(i) * (1 + (1 - y) ** 6) + Math.sin(y * 3 + t) * 0.5); p.setZ(i, p.getZ(i) * (1 + (1 - y) ** 6)); } g.computeVertexNormals(); add(g, M('bark'), x, Y(x, z) + h / 2 - 0.2, z);
  const n = 2600, im = new THREE.InstancedMesh(lg, M('leaf', { sway: 0.4, color: t % 4 === 1 ? PALETTE.gold.getHex() : undefined }), n), o = new THREE.Object3D(); for (let i = 0; i < n; i++) { const c = i % 9, ca = c * 2.4 + t, cr = 0.6 + (c % 3) * 0.8, u = r() * 6.28, w = Math.acos(r() * 2 - 1), q = 1.5 * Math.cbrt(r()); o.position.set(x + Math.cos(ca) * cr + Math.sin(w) * Math.cos(u) * q * 1.25 + Math.sin(3 + t) * 0.5, Y(x, z) + h * (0.72 + (c % 4) * 0.09) + Math.cos(w) * q * 0.75, z + Math.sin(ca) * cr + Math.sin(w) * Math.sin(u) * q * 1.25); o.rotation.set(r() * 3, r() * 6, r() * 3); o.scale.setScalar(0.8 + r() * 0.7); o.updateMatrix(); im.setMatrixAt(i, o.matrix); } im.castShadow = im.receiveShadow = true; root.add(im); }
// grass
const bl = new THREE.PlaneGeometry(0.06, 0.62, 1, 4).translate(0, 0.31, 0), bp = bl.attributes.position; for (let i = 0; i < bp.count; i++) { const y = bp.getY(i) / 0.62; bp.setX(i, bp.getX(i) * (1 - y * 0.8)); bp.setZ(i, y * y * 0.16); } const bn = bl.attributes.normal; for (let i = 0; i < bn.count; i++) bn.setXYZ(i, 0, 1, 0.35);
const G = 34000, grass = new THREE.InstancedMesh(bl, M('leaf', { sway: 0.9, vertexColors: false }), G), o = new THREE.Object3D(); let gi = 0; for (let i = 0; i < G * 3 && gi < G; i++) { const a = r() * 6.28, d = Math.sqrt(r()) * 34, x = Math.cos(a) * d, z = Math.sin(a) * d + 2, y = Y(x, z); if (y < -0.72 || fbm(x * 0.35 + 50, z * 0.35 + 50, { octaves: 3 }) < 0.42 || (Math.abs(x) < 2.3 && z < 3.5 && z > -5)) continue; o.position.set(x, y - 0.03, z); o.rotation.set(0, r() * 6.28, 0); o.scale.set(1, (0.55 + r() * 0.9) * (0.6 + fbm(x * 0.2 + 5, z * 0.2 + 5) * 0.9), 1); o.updateMatrix(); grass.setMatrixAt(gi++, o.matrix); } grass.count = gi; grass.receiveShadow = true; root.add(grass);
// kinds row, lanterns, stand-in travellers
const kinds = ['stone', 'moss', 'wood', 'brass', 'bark', 'cloth', 'bone', 'ground', 'glass', 'ceramic', 'earth', 'leaf']; kinds.forEach((k, i) => { const x = -20 + (i % 6) * 1.7, z = 21 + Math.floor(i / 6) * 2.4, y = Y(x, z); add(new THREE.SphereGeometry(0.62, 48, 32), M(k, { space: 'local', sway: 0, glyph: k === 'ceramic' ? 1 : 0 }), x, y + 0.75, z); });
for (const [x, z] of [[-3.8, -2], [3.6, -1.4], [5.5, -14]]) { add(new THREE.CylinderGeometry(0.09, 0.13, 1.5, 10), M('stone'), x, Y(x, z) + 0.7, z); add(new THREE.SphereGeometry(0.2, 20, 14), R.glow(PALETTE.safe, GLOW.magic), x, Y(x, z) + 1.62, z); const l = new THREE.PointLight(PALETTE.safe, 5, 9, 1.8); l.position.set(x, Y(x, z) + 1.7, z); root.add(l); }
game.players.forEach((p, i) => { add(new THREE.CapsuleGeometry(0.34, 1.05, 8, 20), M('cloth', { space: 'local', color: i ? PALETTE.water.getHex() : undefined }), p.pos.x, p.pos.y + 0.9, p.pos.z); });

const CAMS = { shore: [[-5.5, 2.6, 15], [0.5, 1.6, -8]], gate: [[1.5, 1.1, 4.6], [-0.6, 2.6, -9]], kinds: [[-16, 2.6, 28.5], [-15.8, 1.3, 21.5]], water: [[4, 0.4, -3], [-7, 0.2, -20]], forest: [[13, 2, 4], [18, 3.6, -16]], sun: [[-7, 1.6, -22], [6, 3.2, -2]], city: [[2, 1.6, -7.4], [-9, -0.6, -30]], close: [[-1.2, 1.5, -6.2], [2.5, 1.4, -9]] };
const c = CAMS[Q.get('cam')] || CAMS.shore, cams = [0, 1].map(() => new THREE.PerspectiveCamera(58, 1, 0.1, 900)); cams.forEach((k, i) => { k.position.set(...c[0]); k.position.x += i * 1.5; k.position.y = Math.max(k.position.y, Y(k.position.x, k.position.z) + 0.4); k.lookAt(...c[1]); });
const views = Q.has('split') ? cams.map((camera, i) => ({ camera, player: i, rect: { x: i / 2, y: 0, w: 0.5, h: 1 } })) : [{ camera: cams[0], player: 0, rect: { x: 0, y: 0, w: 1, h: 1 } }];
R.load('viewer'); window.__game = game; window.__R = R; window.__views = views; window.shoot = (n = 3) => { for (let i = 0; i < n; i++) { game.time += 1 / 30; R.frame(views, 1 / 30); } return R.stats(); };
let last = performance.now(); const loop = (t) => { const dt = Math.min(0.05, (t - last) / 1000); last = t; game.time += dt; R.frame(views, dt); requestAnimationFrame(loop); };
if (Q.has('still')) { R.ripple(-4, -12, 0.8); game.time = 1; } else requestAnimationFrame(loop); window.__ready = true;
