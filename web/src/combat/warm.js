// Draws one of everything for the first few frames of a place, too small to see, so no spell ever freezes the picture while its shader is made.
import * as THREE from 'three';
import { crystal, shard } from './materials.js';
import { paneMaterial } from './spells/panes.js';
import { makeGhost } from './spells/ghost.js';
export function createWarm(S) {
  const { game } = S; let root = null, frames = 0, extras = null;
  function make() {
    root = new THREE.Group(); root.name = 'combat-warm'; const tiny = shard(1, 1, 1), ball = new THREE.IcosahedronGeometry(1, 0), add = (m) => { const o = new THREE.Mesh(m.defines?.FACETS ? tiny : ball, m); o.frustumCulled = false; root.add(o); return o; };
    if (!ball.attributes.color) ball.setAttribute('color', new THREE.BufferAttribute(new Float32Array(ball.attributes.position.count * 3).fill(1), 3));
    add(crystal({ facets: true, part: 'edge' })); add(crystal({ facets: false, part: 'edge' })); add(crystal({ flat: false })); add(crystal({ vertexColors: true, color: 'parry' }));
    const inst = new THREE.InstancedMesh(tiny, crystal({ facets: true, part: 'edge' }), 1); inst.frustumCulled = false; root.add(inst); add(S.waters()); add(S.tears()); add(paneMaterial()); root.scale.setScalar(0.0005);
    // Echo and Stolen Shadow wear crystal on a jointed body, faceted and smooth: two shaders of their own.
    const n = ball.attributes.position.count, jointed = ball.clone(); jointed.setAttribute('skinIndex', new THREE.BufferAttribute(new Uint16Array(n * 4), 4)); jointed.setAttribute('skinWeight', new THREE.BufferAttribute(new Float32Array(n * 4).map((_, i) => (i % 4 ? 0 : 1)), 4)); for (const flat of [true, false]) { const bone = new THREE.Bone(), body = new THREE.SkinnedMesh(jointed, crystal({ part: 'dark', color: flat ? 'glasswright' : 'bonesinger', opacity: flat ? 0.4 : 0.85, flat })); body.add(bone); body.bind(new THREE.Skeleton([bone])); body.frustumCulled = false; body.receiveShadow = body.castShadow = true; root.add(body); }
    extras = [['wolf'], ['crow', 2], ['moth', 2], ['elk'], ['elk', 2], ['leviathan'], ['bell']].map(([k, herd]) => { const g = makeGhost(game, k, 'bonesinger', 0.0005, herd); g.fade(1); return g; });
  }
  return {
    start() { if (!root) make(); frames = 5; game.scene.add(root); for (const g of extras) game.scene.add(g.mesh); S.waveMesh?.(); const c = game.players[0].pos, a = new THREE.Vector3(c.x, c.y + 1, c.z); S.fx.shape('dome', a, { radius: 0.001, height: 0.001, life: 0.2 }); S.fx.horn(a, a.clone().setY(a.y + 0.002), { life: 0.2 }); },
    wrap: (fn) => (dt) => { if (frames > 0) { const c = game.players[0].pos; root.position.set(c.x, c.y + 1, c.z); for (const g of extras) g.mesh.position.copy(root.position); if (--frames <= 0) { game.scene.remove(root); for (const g of extras) game.scene.remove(g.mesh); } } fn(dt); },
  };
}
