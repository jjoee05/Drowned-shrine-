// The ward: a skin of light around the Heart that takes the first blows each night, and one great pulse that either player can set off.
// Strengthened with scrap at the ward stone, which stands beside the Heart and shows its level.
import * as THREE from 'three';
import { damp, PALETTE, GLOW } from '../core/art.js';
import { block, gem, move, sweep, taper, rock, bake } from './kit.js';
export const WARD = [{ cost: 0, holds: 0 }, { cost: 40, holds: 70 }, { cost: 80, holds: 130 }, { cost: 140, holds: 220 }];
const REACH = 19, V = new THREE.Vector3(), P = (kind, geo) => ({ kind, geo });
export function createWard(game, base) {
  let shell = null, at = null, left = 0, used = false, show = 0, flash = 0, tick = 0, gems = []; const D = () => game.save.data, level = () => Math.min(3, D().ward | 0), fx = () => game.combat.fx, near = (p, o, r) => o && Math.hypot(p.pos.x - o.x, p.pos.z - o.z) < r;
  const lightGems = () => gems.forEach((o, i) => (i < level() ? base.batch.set(o, I) : base.batch.hide(o))), I = new THREE.Matrix4();
  const api = {
    get left() { return left; }, get holds() { return WARD[level()].holds; }, get ready() { return base.raid.active && level() > 0 && !used; }, level,
    load(L) {
      const c = base.heart.e.pos, x = c.x - 5.4, z = c.z + 3.4, y = game.world.heightAt(x, z), yaw = Math.atan2(-1.2, 1), M = new THREE.Matrix4().makeRotationY(yaw).setPosition(x, y, z); at = { x, z };
      const stone = bake([P('stone', block(0.72, 1.35, 0.5, { taper: 0.66, seed: 91, bevel: 0.07, worn: 0.05 })), P('dark', move(block(0.86, 0.2, 0.64, { seed: 92, bevel: 0.05 }), 0, 1.28, 0)), P('dark', move(rock(0.36, 93, 0.6), 0.4, 0.02, 0.2)), P('brass', sweep([[-0.33, 1.45, 0], [-0.36, 1.85, 0], [0, 2.12, 0], [0.36, 1.85, 0], [0.33, 1.45, 0]], 0.04, { sides: 5, seg: 12 })), P('bark', sweep([[0.42, -0.1, 0.3], [0.36, 0.5, 0.32], [0.1, 0.95, 0.3], [-0.22, 1.25, 0.28]], taper(0.08, 0.02), { sides: 6, seg: 9 }))]); base.batch.add(stone, M); for (const k in stone) stone[k].dispose(); game.world.colliders.push({ x, z, r: 0.5 });
      gems = [-0.2, 0, 0.2].map((dx, i) => { const g = bake([P('heart', move(gem(0.34 + (i === 1 ? 0.1 : 0), 0.075, 94 + i), dx, 1.5, 0))], { shade: 0 }), o = base.batch.owner(); base.batch.add(g, M, o); for (const k in g) g[k].dispose(); return o; }); lightGems();
      shell = new THREE.Mesh(new THREE.IcosahedronGeometry(1, 4), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { c: { value: PALETTE.safe.clone().multiplyScalar(GLOW.seam) }, k: { value: 0 }, f: { value: 0 }, t: { value: 0 } }, vertexShader: 'varying vec3 vN,vV,vP;void main(){vP=position;vec4 v=modelViewMatrix*vec4(position,1.);vV=-v.xyz;vN=normalMatrix*normal;gl_Position=projectionMatrix*v;}',
        fragmentShader: 'uniform vec3 c;uniform float k,f,t;varying vec3 vN,vV,vP;void main(){float r=pow(1.-abs(dot(normalize(vN),normalize(vV))),2.6);vec3 q=vP*5.;float s=abs(sin(q.x*1.7+t*.7)+sin(q.y*2.3-t*.9)+sin(q.z*1.9+t*.5));float w=smoothstep(.16,.0,s)*.5;float a=(r*.75+w*.35+f*(.25+r))*k;if(a<.004)discard;gl_FragColor=vec4(c*(.7+r+f*1.5),a);\n#include <tonemapping_fragment>\n#include <colorspace_fragment>\n}' }));
      shell.position.copy(base.heart.point).y -= 0.35; shell.scale.setScalar(0.001); shell.renderOrder = 7; game.render.noReflect?.(shell); base.root.add(shell); left = 0; used = false; show = 0;
    },
    unload() { shell?.geometry.dispose(); shell?.material.dispose(); shell = null; at = null; gems = []; },
    nightfall() { left = WARD[level()].holds; used = false; },
    // Takes what it can of a blow and returns the rest.
    absorb(amount) { if (left <= 0) return amount; const k = Math.min(left, amount); left -= k; flash = 1; if (left <= 0) { fx().burst('glass', base.heart.point, { color: 'safe', count: 2.4, scale: 1.6, spread: 2 }); fx().ring(base.heart.e.pos, { color: 'safe', radius: 9, life: 0.6 }); game.players.forEach((p) => game.cameras.shake(p.index, 0.35)); game.events.emit('base:ward', { broken: true }); } return amount - k; },
    spot(i) {
      const p = game.players[i]; if (base.raid.active) return api.ready && near(p, base.heart.e.pos, 6) ? { kind: 'pulse', key: 'pulse', title: 'The Heart', button: 'interact', text: 'Once a night. Throws everything back', items: [{ id: 'pulse', name: 'Let the light go', text: 'Once a night. Throws everything back', cost: 0, currency: null, ok: true, why: '' }] } : null;
      if (!near(p, at, 2)) return null; const n = level(), W = WARD[n + 1]; if (!W) return { kind: 'ward', key: 'ward3', title: 'The Ward Stone', button: 'interact', text: 'As strong as it can be', items: [] };
      const ok = D().scrap >= W.cost; return { kind: 'ward', key: 'ward' + n + ok, title: 'The Ward Stone', button: 'interact', text: 'Takes the first blows', items: [{ id: 'ward', name: `${n ? 'Strengthen' : 'Wake'} the ward: ${W.cost} scrap`, text: ok ? `Takes the first ${W.holds} damage each night` : `Needs ${W.cost - D().scrap} more scrap`, cost: W.cost, currency: 'scrap', ok, why: ok ? '' : `Needs ${W.cost - D().scrap} more scrap` }] };
    },
    act(i, id) {
      if (id === 'ward') { const W = WARD[level() + 1]; if (!W || D().scrap < W.cost) return false; D().scrap -= W.cost; D().ward = level() + 1; game.save.write(); lightGems(); left = W.holds; flash = 1; V.set(at.x, game.world.heightAt(at.x, at.z) + 1.7, at.z); fx().burst('heal', V, { count: 1.6 }); fx().beam(V, base.heart.point, { color: 'safe', width: 0.2, life: 0.8, sag: 1 }); base.heart.beat(0.8); game.events.emit('base:fortified', { player: game.players[i], level: level() }); return true; }
      if (id !== 'pulse' || !api.ready) return false; used = true; const c = base.heart.e.pos; flash = 1.6; base.heart.beat(1.5); for (let k = 0; k < 3; k++) fx().ring(c, { color: 'safe', radius: REACH * (0.55 + k * 0.25), life: 0.55 + k * 0.2, delay: k * 0.09, gain: 1.5 }); fx().burst('parry', base.heart.point, { color: 'safe', count: 2, scale: 2 }); fx().light(c, { color: 'safe', radius: REACH, life: 0.9 }); game.render.ripple?.(c.x, c.z, 2); game.combat.time?.slow(0.3, 0.25);
      for (const e of [...game.enemies.live]) { const dx = e.pos.x - c.x, dz = e.pos.z - c.z, d = Math.hypot(dx, dz) || 1; if (!e.alive || d > REACH) continue; const k = (e.champion || e.kind === 'siege' ? 0.35 : 1) * (1.15 - d / REACH); if (!e.isBoss) { e.stagger = Math.max(e.stagger || 0, 1.5 * Math.min(1, k + 0.3)); if (e.kx !== undefined) { e.kx += dx / d * 24 * k; e.kz += dz / d * 24 * k; } else game.combat.status.shove(e, dx / d * 5 * k, dz / d * 5 * k); } game.entities.damage(e, { amount: 26, source: base.heart.e, type: 'tide', knock: 0, weight: 2, parryable: false }); }
      game.players.forEach((p) => { game.cameras.shake(p.index, 0.7); game.input.rumble(p.index, 1, 260); }); game.events.emit('base:pulse', { player: game.players[i], pos: c }); return true;
    },
    update(dt) {
      if (!shell) return; const full = api.holds || 1, want = left > 0 && (base.raid.active || flash > 0.05) ? 0.35 + 0.65 * left / full : 0; show = damp(show, want, 5, dt); flash = damp(flash, 0, 4.5, dt); const u = shell.material.uniforms; u.k.value = show; u.f.value = Math.min(1.2, flash); u.t.value = game.time; shell.visible = show > 0.01; shell.scale.setScalar(3.35 + flash * 0.25 + Math.sin(game.time * 1.3) * 0.03);
      if (api.ready && (tick -= dt) < 0) { tick = 1.1; fx().ring(base.heart.e.pos, { kind: 'glyph', color: 'safe', radius: 5.6, life: 1.6, gain: 0.35 }); }
    },
  };
  return api;
}
