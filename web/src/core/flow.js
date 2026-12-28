// The shape of a play session: title, home, levels, boss, and back. Home loop: level -> build -> night raid -> next level.
export const REGION = ['r1-l1', 'r1-l2', 'r1-l3', 'r1-boss'];
export function createFlow(game) {
  const flow = { state: 'title', sceneId: null, exitOpen: false, busy: false, restartIn: 0 };
  const s = () => game.save.data;
  flow.nextLevel = () => REGION.find((id) => !s().levelsDone.includes(id)) || null;
  flow.raidDue = () => s().raidsWon < Math.min(s().levelsDone.length, 3);
  flow.go = async (sceneId) => {
    if (flow.busy) return; flow.busy = true;
    game.events.emit('scene:leave', { from: flow.sceneId });
    for (const m of game.modules) try { m.unload?.(); } catch (e) { console.error('unload', e); }
    game.entities.clear((e) => e.team === 'player');
    flow.sceneId = sceneId; flow.exitOpen = false; flow.restartIn = 0;
    flow.state = sceneId === 'home' ? 'home' : sceneId.endsWith('boss') ? 'boss' : 'level';
    // One part that fails or never answers must not leave the brothers on the loading screen: say what it was and carry on without it.
    for (const m of game.modules) {
      if (!m.load) continue; const name = Object.keys(game).find((k) => game[k] === m) || 'part', limit = m === game.render ? 600000 : 40000; let timer; game.events.emit('loading', { part: name });
      try { await Promise.race([m.load(sceneId), new Promise((ok, no) => { timer = setTimeout(() => no(new Error('no answer')), limit); })]); }
      catch (e) { console.error('load', name, e); window.__faults = [...(window.__faults || []), `${sceneId} ${name}: ${e?.message || e}`].slice(-5); game.events.emit('loading', { part: name, fault: e?.message || String(e) }); }
      finally { clearTimeout(timer); }
    }
    // After a fall both wake on the last quiet spot before the fight, facing it. Won fights and solved puzzles stay won.
    const b = back?.scene === sceneId ? back : null, spawns = b ? [{ x: b.x - Math.cos(b.yaw) * 1.1, z: b.z + Math.sin(b.yaw) * 1.1 }, { x: b.x + Math.cos(b.yaw) * 1.1, z: b.z - Math.sin(b.yaw) * 1.1 }] : game.world.level.spawns; back = null; calm = null;
    game.players.forEach((p, i) => { p.pos.set(spawns[i].x, game.world.heightAt(spawns[i].x, spawns[i].z), spawns[i].z); p.vel.set(0, 0, 0); p.yaw = b ? b.yaw : Math.PI; const r = game.cameras.rigs[i]; r.yaw = p.yaw - Math.PI; r.pitch = 0.13; p.hp = p.maxHp; p.alive = true; p.downed = false; });
    game.cameras.snap(); flow.busy = false;
    game.events.emit('scene:enter', { sceneId, level: game.world.level });
  };
  let back = null, calm = null, wait = 0;
  // Remembers the last place where nothing was near: both on their feet, no enemy within 20 m, outside every unfinished fight.
  function quiet(dt) {
    if ((wait -= dt) > 0 || flow.state !== 'level') return; wait = 0.5; const [a, c] = game.players; if (a.downed || c.downed || !a.grounded || !c.grounded) return; const p = a, q = c;
    if (Math.hypot(p.pos.x - q.pos.x, p.pos.z - q.pos.z) > 25 || game.entities.gap(p.pos, 20, 'enemy') < 20 || game.entities.gap(q.pos, 20, 'enemy') < 20) return;
    const left = game.enemies.left?.() || []; if (left.some((e) => e.on || Math.hypot(p.pos.x - e.x, p.pos.z - e.z) < (e.r || 12) + 5)) return;
    let to = null, d = Infinity; for (const e of left) { const k = Math.hypot(p.pos.x - e.x, p.pos.z - e.z); if (k < d) { d = k; to = e; } } calm = { x: p.pos.x, z: p.pos.z, yaw: to ? Math.atan2(to.x - p.pos.x, to.z - p.pos.z) : p.yaw };
  }
  flow.start = () => flow.go('home');
  flow.update = (dt) => {
    if (flow.state === 'title' || flow.busy) return;
    if (flow.restartIn > 0) { flow.restartIn -= dt; if (flow.restartIn <= 0) flow.go(flow.sceneId); return; }
    if (game.players.every((p) => p.downed || !p.alive)) { flow.restartIn = 3; back = calm && flow.state === 'level' ? { ...calm, scene: flow.sceneId } : null; game.events.emit('wipe', {}); return; }
    quiet(dt); const L = game.world.level;
    const open = flow.state === 'home' ? !game.base.raidActive && !flow.raidDue() && !!flow.nextLevel() : game.puzzles.allSolved() && game.enemies.allClear();
    if (open !== flow.exitOpen) { flow.exitOpen = open; game.events.emit('exit', { open }); }
    if (!open || !L.exit) return;
    if (!game.players.every((p) => !p.downed && Math.hypot(p.pos.x - L.exit.x, p.pos.z - L.exit.z) < L.exit.r)) return;
    if (flow.state === 'home') return flow.go(flow.nextLevel());
    if (!s().levelsDone.includes(flow.sceneId)) s().levelsDone.push(flow.sceneId);
    if (flow.state === 'boss' && !s().bossesDone.includes(flow.sceneId)) s().bossesDone.push(flow.sceneId);
    game.events.emit('level:complete', { sceneId: flow.sceneId }); game.save.write(); flow.go('home');
  };
  return flow;
}
