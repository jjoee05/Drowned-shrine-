// PLACEHOLDER, owned by job 3. One capsule per player. build(classId) must return an object with group + pose().
import * as THREE from 'three';
export const CLASSES = {
  stormbinder: { name: 'Stormbinder', color: 0x7db4ff, blurb: 'Chains lightning from foe to foe' },
  bonesinger: { name: 'Bonesinger', color: 0xd9f2b8, blurb: 'Sings spectral beasts out of the earth' },
  glasswright: { name: 'Glasswright', color: 0xffb7e6, blurb: 'Bends and copies spells through living mirrors' },
  tidecaller: { name: 'Tidecaller', color: 0x3fe0c8, blurb: 'Drowns the ground and rides the wave' },
};
export function create(game) {
  const models = [];
  function build(classId) {
    const group = new THREE.Group(), mat = new THREE.MeshStandardMaterial({ color: CLASSES[classId].color, roughness: 0.6 });
    const body = new THREE.Mesh(new THREE.CapsuleGeometry(0.4, 0.9, 6, 14), mat), nose = new THREE.Mesh(new THREE.BoxGeometry(0.15, 0.15, 0.5), mat);
    body.position.y = 0.95; nose.position.set(0, 1.3, 0.4); body.castShadow = true; group.add(body, nose);
    // pose(state, t, player): state is the player's animation state, t is seconds spent in it.
    return { group, pose(state, t, p) { group.rotation.x = state === 'dodge' ? 0.8 : state === 'attack' ? Math.sin(Math.min(1, t * 5) * Math.PI) * 0.4 : 0; group.rotation.z = p.downed ? 1.5 : 0; mat.emissive.setHex(p.parrying > 0 ? 0xffffff : 0); mat.emissiveIntensity = 0.6; } };
  }
  function refresh() { game.players.forEach((p, i) => { if (models[i]) game.scene.remove(models[i].group); p.classId = game.save.data.classes[i]; models[i] = build(p.classId); game.scene.add(models[i].group); }); }
  refresh();
  return { CLASSES, build, refresh, models, update() { game.players.forEach((p, i) => { const m = models[i]; m.group.position.copy(p.pos); m.group.rotation.y = p.yaw; m.pose(p.state, p.stateTime, p); }); } };
}
