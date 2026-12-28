// Keeps moving lights cheap. The graphics card must rebuild every surface shader when the number of lights changes, which would
// freeze the game each time a spell lights up. So the renderer owns four lights that always exist, and lends them to whichever
// point lights made by other modules matter most to each view. Others are simply not drawn. Nobody else needs to do anything.
import * as THREE from 'three';
import { PALETTE } from '../core/art.js';
const SLOTS = 4, HIDDEN = 30;
export function createLights(game) {
  const slots = Array.from({ length: SLOTS }, () => { const l = new THREE.PointLight(0x000000, 0, 1, 2); l.userData.keep = l.userData.slot = true; game.scene.add(l); return l; });
  // The Heart warms the ground around it, so home is always readable at night.
  const heart = new THREE.PointLight(PALETTE.safe, 0, 17, 1.5); game.scene.add(heart);
  const found = [], score = [], where = [], v = new THREE.Vector3(); let n = 0;
  const visit = (o) => { if (!o.visible) return; if (o.isPointLight && !o.userData.slot) { if (o.layers.mask !== 1 << HIDDEN) { o.layers.set(HIDDEN); o.castShadow = false; } if (o.intensity > 0.001) { found[n] = o; where[n] ||= new THREE.Vector3(); where[n].setFromMatrixPosition(o.matrixWorld); n++; } } const c = o.children; for (let i = 0; i < c.length; i++) visit(c[i]); };
  return {
    gather(dark) { const s = game.base?.shrine; heart.intensity = s?.alive ? 5 + 13 * dark : 0; if (s) { heart.position.copy(s.pos); heart.position.y += 2.6; heart.updateMatrixWorld(); } n = 0; visit(game.scene); found.length = n; },
    lend(centre, other) {
      for (let i = 0; i < n; i++) { const l = found[i], d = other ? Math.min(where[i].distanceTo(centre), where[i].distanceTo(other)) : where[i].distanceTo(centre), reach = l.distance || 14; score[i] = d > reach + 45 ? 0 : l.intensity * Math.max(l.color.r, l.color.g, l.color.b) * (reach / 8) / (1 + d * d * 0.02); }
      for (let s = 0; s < SLOTS; s++) { let b = -1; for (let i = 0; i < n; i++) if (score[i] > 0 && (b < 0 || score[i] > score[b])) b = i; const k = slots[s]; if (b < 0) { k.intensity = 0; continue; } score[b] = 0; const l = found[b]; k.position.copy(where[b]); k.color.copy(l.color); k.intensity = l.intensity; k.distance = l.distance; k.decay = l.decay; k.updateMatrixWorld(); }
    },
    get count() { return n; },
  };
}
