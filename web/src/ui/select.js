// Both players choose at once, each looking at the real character on their own half.
import { lettering } from './letters.js';
import { icon, button } from './icons.js';
import { classVars } from './style.js';
const WORDS = { Chain: 'Lightning leaps between foes', Anchor: 'Plant a rod, blink to it', 'Sky Wound': 'A storm hunts your target', Wolf: 'A spirit beast hunts for you', Crow: 'Marks a foe for your arrows', Requiem: 'A great elk charges the field', Mirror: 'A pane that throws spells back', Echo: 'A copy repeats your last moves', Kaleidoscope: 'Every nearby spell becomes three', Undertow: 'Drags foes together, soaked', 'Frozen Wave': 'A wall to climb and hide behind', Drown: 'Floods the field, slows all foes' };
const SHOW = [['idle', 2.4], ['attack1', 0.44], ['attack2', 0.42], ['attack3', 0.66], ['idle', 1.6], ['cast1', 0.7], ['idle', 1.4], ['heavy', 0.9]];
export function createSelect(S) {
  const { game, el, inp, sound } = S, root = el('div', 'layer off', S.stage), halves = [0, 1].map((i) => { const h = el('div', 'half ' + 'ab'[i], root); return { h, top: el('div', 'ptop sh1', h), box: el('div', 'pick', h) }; }), ids = Object.keys(game.characters.CLASSES), spots = [new game.THREE.Vector3(), new game.THREE.Vector3()], look = new game.THREE.Vector3();
  const views = [0, 1].map((i) => ({ camera: game.cameras.rigs[i].camera, player: i, rect: { x: i * 0.5, y: 0, w: 0.5, h: 1 } })), normal = game.cameras.views; let on = false, ready = [false, false], turn = [0, 0], act = [0, 3], leaving = 0; el('div', '', root).id = 'cut';
  game.cameras.views = () => (on ? views : normal());
  const cams = [0, 1].map((i) => (cam) => { const p = spots[i]; cam.position.set(p.x, p.y + 1.55, p.z + 4.5); cam.lookAt(look.set(p.x, p.y + 0.42, p.z)); });
  function draw(i) {
    const id = game.save.data.classes[i], C = game.characters.CLASSES[id], sp = game.combat.SPELLS?.[id] || {}, up = game.combat.UPGRADES?.[id] || {}, pad = inp.raw[i].pad, q = halves[i];
    q.h.style.cssText = classVars(id); q.top.innerHTML = `<span>Player ${i + 1}</span><span class="dots">${ids.map((k) => icon(k, k === id ? 'on' : k === game.save.data.classes[1 - i] ? 'no' : '')).join('')}</span>`;
    q.box.innerHTML = `<div class="swap"><div class="name drop">${lettering(C.name)}</div><div>${C.blurb}</div><div class="spells">${['spell1', 'spell2', 'ultimate'].map((k) => { const n = sp[k]?.name || ''; return `<div class="sp">${icon(n)}<span><b>${n}</b>${WORDS[n] || ''}</span></div>`; }).join('')}</div><div class="paths">${Object.values(up).map((p) => `<div><b>${p.name}</b><br>${p.about}</div>`).join('')}</div></div><div class="foot">${ready[i] ? `<span class="ready">${lettering('Ready')}</span><span class="dim">${ready[1 - i] ? '' : 'Waiting for your partner'}</span>` : `<span class="hint">${button('prev', i, pad)}${button('next', i, pad)} Change</span><span class="hint">${button('jump', i, pad)} Choose</span><span class="hint">${button('dodge', i, pad)} Back</span>`}</div>`;
  }
  function flash(i) { const p = game.players[i], fx = game.combat.fx; if (!fx) return; fx.burst('aura', p.pos, { color: p.classId, count: 5 }); fx.ring(p.pos, { kind: 'glyph', color: p.classId, radius: 2.4, life: 1.6 }); fx.light(p.pos, { color: p.classId, radius: 4, life: 1 }); }
  const api = {
    get on() { return on; },
    open() {
      on = true; ready = [false, false]; leaving = 0; S.title.show(false); root.classList.remove('off'); game.render?.setMood('dusk', 0.5); game.characters.refresh();
      const s = game.world.level.spawns; [0, 1].forEach((i) => { const x = s[i].x + (i ? 3 : -3), z = s[i].z; spots[i].set(x, game.world.heightAt(x, z), z); game.players[i].pos.copy(spots[i]); game.players[i].yaw = 0; turn[i] = 0; game.cameras.rigs[i].override = cams[i]; draw(i); });
    },
    close() { if (!on) return; on = false; root.classList.add('off'); game.cameras.rigs.forEach((r, i) => { if (r.override === cams[i]) r.override = null; }); for (const p of game.players) { p.state = 'idle'; p.stateTime = 0; } game.combat.fx?.clear?.(); },
    pads: '', update(dt) {
      const pads = inp.raw.map((r) => +r.pad).join(''); if (pads !== api.pads) { api.pads = pads; draw(0); draw(1); }
      for (let i = 0; i < 2; i++) {
        const r = inp.raw[i], p = game.players[i], c = game.save.data.classes; turn[i] += r.look.x * dt * 3; p.yaw = 0.25 * Math.sin(performance.now() / 1900 + i) + turn[i];
        p.stateTime += dt; const s = SHOW[act[i]]; if (p.stateTime > s[1]) { act[i] = (act[i] + 1) % SHOW.length; p.stateTime = 0; p.state = SHOW[act[i]][0]; }
        if (leaving) continue;
        if (r.back) { if (ready[i]) { ready[i] = false; sound('back'); draw(0); draw(1); } else { sound('back'); api.close(); game.render?.setMood('night', 0.5); S.title.show(true); return; } continue; }
        if (ready[i]) continue;
        const d = (r.right || r.hit.next) - (r.left || r.hit.prev); if (d) { let k = ids.indexOf(c[i]); do k = (k + d + ids.length) % ids.length; while (ids[k] === c[1 - i]); c[i] = ids[k]; game.characters.refresh(); flash(i); sound('move'); draw(0); draw(1); }
        if (r.ok) { ready[i] = true; sound('ready'); flash(i); act[i] = 7; p.state = 'heavy'; p.stateTime = 0; draw(0); draw(1); if (ready[1 - i]) leaving = 1.1; }
      }
      game.combat.fx?.update?.(dt); if (leaving && (leaving -= dt) <= 0) { leaving = 0; S.start(); }
    },
  };
  return api;
}
