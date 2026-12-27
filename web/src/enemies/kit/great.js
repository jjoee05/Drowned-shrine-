// The attack only great creatures use: a rear, a stamp, and a ring of ember that runs out along the ground. Jump it, or be far away.
export function stamp(back, down) {
  return function* (e, k) {
    const T = e.target; e.anim.to(back, 0.7); k.warn(e, T); let t = 0; while (t < 0.45) { const dt = yield; t += dt; if (T) k.face(e, Math.atan2(T.pos.x - e.pos.x, T.pos.z - e.pos.z), 3, dt); } const x = e.pos.x, z = e.pos.z, r = 3.2; e.markId = k.marks.mark('disc', x, z, r, 0.7); yield* k.wait(0.58); e.anim.to(down, 0.12); yield* k.wait(0.12); e.markId = null;
    k.sweep(e, { x, z, reach: r, parry: false, dmg: e.def.dmg * 1.5, knock: 7, tall: 1.2 }); k.fx.burst('dust', e.pos, { scale: 2.6, count: 2 }); k.fx.burst('ember', e.pos, { scale: 1.6 }); for (const p of k.game.players) { const d = Math.hypot(p.pos.x - x, p.pos.z - z); if (d < 16) k.game.cameras.shake(p.index, 0.6 * (1 - d / 16)); }
    k.marks.mark('wave', x, z, 13, 1.25); const seen = new Set(), y = k.game.world.heightAt(x, z); k.run(function* () { let q = 0; while (q < 1.25) { q += yield; const at = 13 * q / 1.25; if (at > 3 && e.alive) k.sweep(e, { x, z, reach: at, inner: at - 0.5, tall: 0.5, seen, parry: false, dmg: e.def.dmg, knock: 4 }); } }); yield* k.wait(0.9); e.anim.to(null, 0.6); yield* k.wait(0.5);
  };
}
