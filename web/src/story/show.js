// The story's own words on screen: captions, the sentence two players read to each other, place names, letterbox and fades.
// Captions carry their own soft shade: over snow and bright sky plain words from ui.tell could not be read (seen 22:17). ui.tell is the way back if the stage is missing. Sizes are in the interface's 1080-high space, so 34 here is 34 px on a television.
import * as icons from '../ui/icons.js';
const CSS = `<style>
#story{position:absolute;inset:0;overflow:hidden;font-weight:400;color:var(--foam)}
#story .no{opacity:0;visibility:hidden}
#story .hf{position:absolute;top:0;bottom:0;width:50%} #story .hf.b{left:50%}
#story .stl{position:absolute;left:0;right:0;top:0;padding:150px 90px 130px;text-align:center;transition:opacity .45s ease-out,visibility .45s;background:radial-gradient(closest-side,color-mix(in srgb,var(--ink) 80%,transparent) 18%,color-mix(in srgb,var(--ink) 48%,transparent) 55%,transparent)}
#story .tt{font-size:28px;font-weight:600;color:var(--safe);margin-bottom:10px;text-shadow:0 1px 3px var(--ink),0 0 12px var(--ink)}
#story .tx{font-size:36px;font-weight:500;line-height:1.32;text-wrap:balance;text-shadow:0 1px 3px var(--ink),0 0 14px var(--ink)}
#story .rows{display:grid;gap:12px;justify-items:center;margin-top:16px;font-size:38px;font-weight:500;line-height:1.2;text-shadow:0 1px 3px var(--ink),0 0 14px var(--ink)}
#story .rows>*{transition:opacity .4s ease-out;opacity:0;min-height:46px} #story .rows>.on{opacity:1} #story .rows>.was{opacity:.62}
#story .rows .gap{display:grid;place-items:center;width:240px} #story .rows .gap:before{content:'';width:100%;height:3px;border-radius:2px;background:linear-gradient(90deg,transparent,var(--safe),transparent)}
#story .ask{position:absolute;left:0;right:0;bottom:216px;display:flex;justify-content:center;gap:14px;align-items:center;font-size:30px;font-weight:500;text-shadow:0 1px 3px var(--ink),0 0 12px var(--ink);transition:opacity .2s,visibility .2s}
#story .cap{position:absolute;left:220px;right:220px;bottom:58px;min-height:92px;display:grid;align-content:end;text-align:center;transition:opacity .5s ease-out,visibility .5s} #story .cap .tx{font-size:42px} #story .cap .tt{font-size:30px;margin-bottom:6px}
#story .bar{position:absolute;left:0;right:0;height:300px;opacity:0;transition:opacity .7s} #story .bar.t{top:0;height:200px;background:linear-gradient(color-mix(in srgb,var(--ink) 55%,transparent),transparent)} #story .bar.u{bottom:0;background:linear-gradient(transparent,color-mix(in srgb,var(--ink) 82%,transparent))} #story.film .bar{opacity:1}
#story .place{position:absolute;left:120px;bottom:150px;transition:opacity .8s ease-out,visibility .8s} #story .place .nm{font-size:92px;filter:drop-shadow(0 2px 3px var(--ink)) drop-shadow(0 0 14px var(--ink))} #story .place .nm .lt,#story .place .nm svg{height:92px;width:auto;display:block} #story .place .ln{font-size:36px;margin-top:26px;text-shadow:0 1px 3px var(--ink),0 0 14px var(--ink)}
#story .skip{position:absolute;right:84px;bottom:62px;display:flex;gap:12px;align-items:center;font-size:28px;transition:opacity .4s,visibility .4s;text-shadow:0 1px 3px var(--ink)}
#story .fade{position:absolute;inset:0;background:var(--ink);opacity:0;will-change:opacity}
</style>`;
export function createShow(game) {
  let root = null, $ = null; const halves = [], left = [0, 0], shut = [null, null]; let capLeft = 0, asked = ['', ''], fade = 0;
  // The interface is created after us, so its stage is found on first use.
  function ready() {
    if (root) return true; const stage = document.getElementById('stage'); if (!stage) return false; root = document.createElement('div'); root.id = 'story'; root.innerHTML = CSS + `<div class="bar t"></div><div class="bar u"></div>${['a', 'b'].map((c) => `<div class="hf ${c}"><div class="stl no"></div><div class="ask no"></div></div>`).join('')}<div class="fade"></div><div class="place no"></div><div class="cap no"></div><div class="skip no"></div>`;
    stage.append(root); $ = (s) => root.querySelector(s); for (const c of ['a', 'b']) halves.push({ tell: $(`.hf.${c} .stl`), ask: $(`.hf.${c} .ask`) }); return true;
  }
  const words = (node, title, text, color) => { node.innerHTML = '<div class="tt"></div><div class="tx"></div>'; node.children[0].textContent = title || ''; node.children[0].hidden = !title; node.children[1].textContent = text; if (color) node.children[0].style.color = color; };
  const key = (i, b) => { try { return icons.button?.(b, i, game.input.players[i].usingPad) || ''; } catch { return ''; } };
  return {
    get busy() { return left[0] > 0 || left[1] > 0; },
    // A caption in one half (player 0 or 1) or both. color: for the speaker's name.
    tell({ title, text, who, seconds = 4, player, color }) {
      game.events.emit('story:line', { title, text, who, player, seconds }); if (!ready()) { game.ui?.tell?.({ title, text, who, seconds, player }); return; }
      for (let i = 0; i < 2; i++) if (player === undefined || player === i) { words(halves[i].tell, who || title, text, color); halves[i].tell.classList.remove('no'); left[i] = seconds; }
    },
    // One sentence cut in two. Each half shows its own words, and a line of light where the other one speaks.
    duet(title, turns, seconds) { if (!ready()) return; for (let i = 0; i < 2; i++) { const n = halves[i].tell; words(n, title, ''); n.children[1].className = 'rows'; for (const [p, t] of turns) { const r = document.createElement('div'); if (p === i) r.textContent = t; else r.className = 'gap'; n.children[1].append(r); } n.classList.remove('no'); left[i] = seconds; } },
    turn(k) { for (const h of halves) { const R = h.tell.querySelector('.rows'); if (R) [...R.children].forEach((r, i) => { r.classList.toggle('on', i === k); r.classList.toggle('was', i < k); }); } },
    // The line that says a stone can be touched. '' hides it.
    ask(i, text, button) { const id = text && text + button; if (asked[i] === id) return; if (!ready()) return; asked[i] = id; const n = halves[i].ask; n.classList.toggle('no', !text); if (text) { n.innerHTML = `${button ? key(i, 'interact') : ''}<span></span>`; n.lastChild.textContent = text; } },
    film(on) { if (!ready()) return; root.classList.toggle('film', on); if (!on) { $('.cap').classList.add('no'); $('.place').classList.add('no'); $('.skip').classList.add('no'); capLeft = 0; } },
    caption(text, who, seconds) { if (!ready()) return; words($('.cap'), who, text); $('.cap').classList.remove('no'); capLeft = seconds; game.events.emit('story:line', { text, who, seconds }); },
    place(name, line) { if (!ready()) return; const n = $('.place'); n.innerHTML = '<div class="nm"></div><div class="ln"></div>'; const L = game.ui?.lettering?.(name); if (L) n.children[0].innerHTML = L; else n.children[0].textContent = name; n.children[1].textContent = line || ''; n.classList.remove('no'); }, unplace() { root && $('.place').classList.add('no'); },
    skippable() { if (!ready()) return; const n = $('.skip'); n.innerHTML = `${key(0, 'jump')}<span>Skip</span>`; n.classList.remove('no'); },
    fade(v) { if (Math.abs(v - fade) < 0.004 && v !== 0 && v !== 1 || v === fade) return; if (!ready()) return; fade = v; $('.fade').style.opacity = v.toFixed(3); },
    hush() { if (!root) return; for (let i = 0; i < 2; i++) { halves[i].tell.classList.add('no'); left[i] = 0; this.ask(i, ''); } },
    update(dt) { for (let i = 0; i < 2; i++) if (left[i] > 0 && (left[i] -= dt) <= 0) halves[i].tell.classList.add('no'); if (capLeft > 0 && (capLeft -= dt) <= 0) $('.cap').classList.add('no'); },
  };
}
