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
    for (const m of game.modules) m.unload?.();
    game.entities.clear((e) => e.team === 'player');
    flow.sceneId = sceneId; flow.exitOpen = false; flow.restartIn = 0;
    flow.state = sceneId === 'home' ? 'home' : sceneId.endsWith('boss') ? 'boss' : 'level';
    for (const m of game.modules) await m.load?.(sceneId);
    const spawns = game.world.level.spawns;
    game.players.forEach((p, i) => { p.pos.set(spawns[i].x, game.world.heightAt(spawns[i].x, spawns[i].z), spawns[i].z); p.vel.set(0, 0, 0); p.yaw = Math.PI; p.hp = p.maxHp; p.alive = true; p.downed = false; });
    game.cameras.snap(); flow.busy = false;
    game.events.emit('scene:enter', { sceneId, level: game.world.level });
  };
  flow.start = () => flow.go('home');
  flow.update = (dt) => {
    if (flow.state === 'title' || flow.busy) return;
    if (flow.restartIn > 0) { flow.restartIn -= dt; if (flow.restartIn <= 0) flow.go(flow.sceneId); return; }
    if (game.players.every((p) => p.downed || !p.alive)) { flow.restartIn = 3; game.events.emit('wipe', {}); return; }
    const L = game.world.level;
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
