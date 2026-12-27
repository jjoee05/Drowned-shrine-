// Until job 2's levels land, the stand-in ground and rocks get the real surfaces and the hollows fill with water.
// It only touches the untextured placeholder meshes, recognised by their colour, so it switches itself off when they are gone.
import * as THREE from 'three';
export function dressPlaceholders(game, render) {
  let ground = null; const swapped = [];
  game.world.root.traverse((o) => { const m = o.material; if (!o.isMesh || !m?.color || m.map || m.userData.shared) return; const h = m.color.getHex(); const kind = h === 0x6d8a45 ? 'ground' : h === 0x8d9488 && o.geometry.type === 'DodecahedronGeometry' ? 'stone' : null; if (!kind) return; if (kind === 'ground') ground = o; m.dispose(); o.material = render.material(kind); o.receiveShadow = true; swapped.push(o); });
  if (!ground) return null;
  const w = render.createWater({ size: 1400, level: -0.62, bedSize: 196, bed: (x, z) => (Math.max(Math.abs(x), Math.abs(z)) > 97 ? -3 : game.world.heightAt(x, z)) }); game.scene.add(w);
  return { dispose() { game.scene.remove(w); w.geometry.dispose(); w.material.dispose(); } };
}
