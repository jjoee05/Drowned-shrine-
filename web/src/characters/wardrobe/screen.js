// Getting dressed. Each player has a panel in their own half and sees their own hero beside it, so both can dress at once.
// Up and down: which place on the body. Left and right: which piece. LB and RB: dye. X: everything by chance. B: done.
import * as THREE from 'three';
import { button } from '../../ui/icons.js';
import { lettering } from '../../ui/letters.js';
import { classVars } from '../../ui/style.js';
const CSS = `<style>.wr{position:absolute;top:0;bottom:0;width:470px;padding:88px 34px 48px;display:flex;flex-direction:column;z-index:2;background:linear-gradient(90deg,color-mix(in srgb,var(--ink) 94%,transparent) 72%,transparent);transition:opacity .25s,visibility .25s}
.half.a .wr{left:0;padding-left:84px;width:520px} .half.b .wr{right:0;width:520px;padding-right:84px;padding-left:60px;background:linear-gradient(270deg,color-mix(in srgb,var(--ink) 94%,transparent) 72%,transparent)}
.wr .hd{font-size:62px;color:var(--core);margin-bottom:22px} .wr .sl{position:relative;padding:9px 16px;border-radius:4px;opacity:.62;transition:opacity .15s} .wr .sl small{display:block;font-size:22px;line-height:1.15;color:color-mix(in srgb,var(--foam) 74%,var(--water))} .wr .sl b{font-size:30px;font-weight:500;line-height:1.2;display:flex;justify-content:space-between;align-items:center}
.wr .sl.on{opacity:1;background:color-mix(in srgb,var(--foam) 14%,transparent);box-shadow:inset 4px 0 0 var(--edge)} .wr .sl i{font-style:normal;color:var(--core);font-size:34px;line-height:1} .wr .sl u{display:inline-block;width:20px;height:20px;border-radius:50%;margin-left:10px;box-shadow:0 0 0 2px color-mix(in srgb,var(--foam) 60%,transparent);text-decoration:none;vertical-align:-2px}
.wr .dy{margin-top:20px;border-top:1.5px solid color-mix(in srgb,var(--foam) 25%,transparent);padding-top:14px;font-size:26px} .wr .dy .r{display:flex;flex-wrap:wrap;gap:9px;margin-top:10px} .wr .dy u{width:29px;height:29px;border-radius:50%} .wr .dy u.none{background:none;box-shadow:inset 0 0 0 2px var(--foam)} .wr .dy u.at{outline:3px solid var(--foam);outline-offset:3px}
.wr .ft{margin-top:auto;display:grid;gap:9px;font-size:25px} .wr .ft .hint{display:flex;gap:12px;align-items:center}</style>`;
export function createWardrobe(S) {
  const { game, el, inp, sound } = S, ch = () => game.characters, css = document.createElement('div'); css.innerHTML = CSS; S.stage.append(css);
  const st = [0, 1].map((i) => ({ box: el('div', 'wr off', S.hud.halves[i].h), on: false, row: 0, key: '', wait: 0, spin: 0, was: null, eye: new THREE.Vector3(), aim: new THREE.Vector3(), at: new THREE.Vector3() }));
  const slots = () => ch().SLOTS, id = (i) => game.players[i].classId, all = (i) => ((game.save.data.wear ||= [{}, {}])[i] ||= {}), wear = (i) => (all(i)[id(i)] ||= {});
  const near = (p) => !!ch()?.mirror?.near(p), hex = (c) => '#' + c.getHexString();
  function open(i) {
    const s = st[i], rig = game.cameras.rigs[i], p = game.players[i]; Object.assign(s, { on: true, key: '', wait: 0, spin: 0.35 }); inp.take(i, 'wardrobe'); s.box.classList.remove('off'); sound('open', i);
    s.eye.copy(rig.camera.position); s.fov = rig.camera.fov; s.fresh = true;
    // Full figure, moved over so the panel never covers it. The right stick turns round the hero.
    rig.override = s.shot = (cam, dt) => { const k = 1 - Math.exp(-7 * dt), a = p.yaw + s.spin, head = slots()[s.row][0], close = head === 'head' ? 0.55 : head === 'legs' ? 0.8 : 1; s.zoom = (s.zoom ?? 1) + (close - (s.zoom ?? 1)) * k; const d = 4.6 * s.zoom, side = (i ? 1 : -1) * 0.62 * s.zoom, high = head === 'head' ? 1.52 : head === 'legs' ? 0.62 : 1.0; s.high = (s.high ?? 1) + (high - (s.high ?? 1)) * k; s.spin -= inp.raw[i].look.x * dt * 2.6;
      s.at.set(p.pos.x + Math.cos(a) * side, p.pos.y + s.high, p.pos.z - Math.sin(a) * side); s.aim.set(s.at.x + Math.sin(a) * d, s.at.y + 0.28 * s.zoom, s.at.z + Math.cos(a) * d); const floor = game.world.heightAt(s.aim.x, s.aim.z) + 0.3; if (s.aim.y < floor) s.aim.y = floor; if (s.fresh) { s.fresh = false; s.look = s.at.clone(); } s.eye.lerp(s.aim, k); s.look.lerp(s.at, k); cam.position.copy(s.eye); cam.lookAt(s.look); if (Math.abs(cam.fov - 42) > 0.05) { cam.fov += (42 - cam.fov) * k; cam.updateProjectionMatrix(); } };
    draw(i);
  }
  function close(i) { const s = st[i]; if (!s.on) return; s.on = false; s.box.classList.add('off'); if (s.wait > 0) { s.wait = 0; ch().dress(i); } const rig = game.cameras.rigs[i]; if (rig.override === s.shot) { rig.override = null; rig.yaw = game.players[i].yaw + Math.PI; } inp.give(i, 'wardrobe'); game.save.write(); }
  const change = (i) => { st[i].wait = 0.14; st[i].key = ''; };
  function piece(i, slot, d) { const L = ch().pieces(slot, id(i)), w = wear(i), n = Math.max(0, L.findIndex((q) => q.id === (w[slot] || id(i)))), q = L[(n + d + L.length) % L.length]; if (q.own) delete w[slot]; else w[slot] = q.id; change(i); }
  function dye(i, slot, d) { const D = [null, ...ch().DYES], w = (wear(i).dyes ||= {}), n = Math.max(0, D.findIndex((q) => q && q.id === w[slot])), q = D[(n + d + D.length) % D.length]; if (q) w[slot] = q.id; else delete w[slot]; change(i); }
  function chance(i) { const w = wear(i), any = (l) => l[Math.floor(Math.random() * l.length)], D = [null, ...ch().DYES], main = any(D), second = any(D); w.dyes = {}; for (const [slot] of slots()) { const q = any(ch().pieces(slot, id(i))); if (q.own) delete w[slot]; else w[slot] = q.id; const c = slot === 'shoulders' || slot === 'arms' ? second : main; if (c) w.dyes[slot] = c.id; } change(i); }
  function draw(i) {
    const s = st[i], w = wear(i), pad = inp.raw[i].pad, key = [s.row, pad, id(i), JSON.stringify(w)].join('|'); if (key === s.key) return; s.key = key; s.box.style.cssText = classVars(id(i)); const D = ch().DYES, slot = slots()[s.row][0], now = w.dyes?.[slot], dn = D.find((q) => q.id === now);
    s.box.innerHTML = `<div class="hd">${lettering('Wardrobe')}</div>` + slots().map(([k, name], j) => { const L = ch().pieces(k, id(i)), q = L.find((x) => x.id === (w[k] || id(i))) || L[0], c = D.find((x) => x.id === w.dyes?.[k]); return `<div class="sl${j === s.row ? ' on' : ''}"><small>${name}${c ? `<u style="background:${hex(c.color)}"></u>` : ''}</small><b>${j === s.row ? '<i>\u2039</i>' : ''}<span>${q.name}</span>${j === s.row ? '<i>\u203a</i>' : ''}</b></div>`; }).join('')
      + `<div class="dy">Dye: ${dn ? dn.name : 'Undyed'}<div class="r"><u class="none${dn ? '' : ' at'}"></u>${D.map((q) => `<u class="${q.id === now ? 'at' : ''}" style="background:${hex(q.color)}"></u>`).join('')}</div></div><div class="ft"><span class="hint">${button('parry', i, pad)}${button('spell1', i, pad)} Dye</span><span class="hint">${button('attack', i, pad)} Surprise me</span><span class="hint">${button('dodge', i, pad)} Done</span></div>`;
  }
  return { near, close, on: (i) => st[i].on,
    input(i) { if (st[i].on || inp.owner[i] || game.paused || game.players[i].manning || !inp.raw[i].hit.interact || !near(game.players[i])) return; inp.swallow(i, 'interact'); open(i); },
    update(dt) {
      let any = false; for (let i = 0; i < 2; i++) {
        const s = st[i], r = inp.raw[i]; if (!s.on) continue; any = true; if (r.back || !near(game.players[i])) { close(i); sound('back', i); continue; } const N = slots().length, slot = slots()[s.row][0], d = r.down - r.up;
        if (d) { s.row = (s.row + d + N) % N; sound('move', i); } else if (r.left || r.right) { piece(i, slot, r.right ? 1 : -1); sound('move', i); } else if (r.hit.spell1 || r.hit.parry) { dye(i, slot, r.hit.spell1 ? 1 : -1); sound('accept', i); } else if (r.hit.attack) { chance(i); sound('learn', i); }
        if (s.wait > 0 && (s.wait -= dt) <= 0) ch().dress(i); draw(i); // the shape is made once the choosing pauses, not for every press
      }
      ch()?.mirror?.update(any);
    } };
}
