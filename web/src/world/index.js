// PLACEHOLDER, owned by job 2. Flat-ish ground and a few rocks. Level data below is the shape to keep.
import * as THREE from 'three';
const levels = {
  home: { name: 'The Drowned Shrine', kind: 'home', spawns: [{ x: -2, z: 8 }, { x: 2, z: 8 }], exit: { x: 0, z: -26, r: 4 }, puzzles: [], encounters: [], shrine: { x: 0, z: 0 }, bell: { x: 6, z: 4 }, buildNodes: [[-8, -6], [8, -6], [-8, 6], [9, 9], [-13, 0], [13, 0]].map(([x, z], i) => ({ id: 'n' + i, x, z })), raidPaths: [[{ x: -45, z: -30 }, { x: -20, z: -14 }, { x: 0, z: 0 }], [{ x: 45, z: -30 }, { x: 20, z: -14 }, { x: 0, z: 0 }]] },
};
['r1-l1', 'r1-l2', 'r1-l3'].forEach((id, i) => { levels[id] = { name: ['Lantern Marsh', 'The Sunken Stair', 'Hall of the Quiet Machine'][i], kind: 'level', spawns: [{ x: -2, z: 28 }, { x: 2, z: 28 }], exit: { x: 0, z: -34, r: 4 }, puzzles: [{ id: id + '-p1', type: 'plates', x: 0, z: 10, yaw: 0 }], encounters: [{ id: id + '-e1', x: 0, z: -14, r: 12, waves: [[{ type: 'husk', n: 3 + i }]] }] }; });
levels['r1-boss'] = { name: 'The Moon Pool', kind: 'boss', spawns: [{ x: -2, z: 20 }, { x: 2, z: 20 }], exit: { x: 0, z: -20, r: 4 }, puzzles: [], encounters: [{ id: 'r1-boss-e', x: 0, z: -4, r: 18, waves: [[{ type: 'boss-stag', n: 1 }]] }] };

export function create(game) {
  const root = new THREE.Group(); game.scene.add(root);
  const api = { level: levels.home, levels, colliders: [], waterLevel: -1, root };
  api.heightAt = (x, z) => Math.sin(x * 0.07) * 0.5 + Math.cos(z * 0.06) * 0.5;
  // Pushes a circle out of colliders ({x,z,r} or {x,z,hx,hz,yaw}); everything that walks calls this.
  api.collide = (pos, r) => {
    for (const c of api.colliders) {
      if (c.off) continue;
      const dx = pos.x - c.x, dz = pos.z - c.z;
      if (c.r) { const d = Math.hypot(dx, dz), m = c.r + r; if (d < m && d > 1e-4) { pos.x = c.x + dx / d * m; pos.z = c.z + dz / d * m; } continue; }
      const s = Math.sin(c.yaw || 0), k = Math.cos(c.yaw || 0), lx = dx * k - dz * s, lz = dx * s + dz * k, ox = c.hx + r - Math.abs(lx), oz = c.hz + r - Math.abs(lz);
      if (ox > 0 && oz > 0) { const px = ox < oz ? Math.sign(lx || 1) * ox : 0, pz = ox < oz ? 0 : Math.sign(lz || 1) * oz; pos.x += px * k + pz * s; pos.z += -px * s + pz * k; }
    }
    const lim = 60; pos.x = THREE.MathUtils.clamp(pos.x, -lim, lim); pos.z = THREE.MathUtils.clamp(pos.z, -lim, lim);
  };
  api.load = (id) => {
    api.unload(); api.level = levels[id];
    game.scene.background = new THREE.Color(0x8fc4e8); game.scene.fog = new THREE.Fog(0xb9d6de, 40, 160);
    const sun = new THREE.DirectionalLight(0xffe2b0, 2.6); sun.position.set(30, 40, 20); sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048);
    Object.assign(sun.shadow.camera, { left: -50, right: 50, top: 50, bottom: -50, far: 140 }); root.add(sun, new THREE.HemisphereLight(0xcfe8ff, 0x5c6b3a, 1.1));
    const g = new THREE.PlaneGeometry(200, 200, 80, 80).rotateX(-Math.PI / 2), p = g.attributes.position;
    for (let i = 0; i < p.count; i++) p.setY(i, api.heightAt(p.getX(i), p.getZ(i))); g.computeVertexNormals();
    const ground = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ color: 0x6d8a45, roughness: 1 })); ground.receiveShadow = true; root.add(ground);
    for (let i = 0; i < 26; i++) {
      const a = i * 2.4, d = 24 + (i * 7) % 26, x = Math.cos(a) * d, z = Math.sin(a) * d, r = 0.8 + (i % 4) * 0.5;
      if (api.level.exit && Math.hypot(x - api.level.exit.x, z - api.level.exit.z) < 7) continue;
      if (api.level.spawns.some((s) => Math.hypot(x - s.x, z - s.z) < 5)) continue;
      const m = new THREE.Mesh(new THREE.DodecahedronGeometry(r), new THREE.MeshStandardMaterial({ color: 0x8d9488, roughness: 0.9 })); m.position.set(x, api.heightAt(x, z) + r * 0.4, z); m.castShadow = true; root.add(m); api.colliders.push({ x, z, r });
    }
    const L = api.level, e = L.exit; api.gate = new THREE.Mesh(new THREE.TorusGeometry(2.6, 0.25, 12, 40), new THREE.MeshStandardMaterial({ color: 0x223, emissive: 0xff5533, emissiveIntensity: 1 })); api.gate.position.set(e.x, api.heightAt(e.x, e.z) + 2.4, e.z); root.add(api.gate);
  };
  api.unload = () => { root.traverse((o) => { o.geometry?.dispose(); o.material?.dispose?.(); }); root.clear(); api.colliders.length = 0; };
  api.update = () => { api.gate?.material.emissive.set(game.flow.exitOpen ? 0x55ffcc : 0xff5533); };
  return api;
}
