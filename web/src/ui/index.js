// PLACEHOLDER, owned by the project manager. Title, bars, prompts and messages.
export function create(game) {
  const el = document.getElementById('ui');
  el.innerHTML = `<style>#ui .half{position:absolute;top:0;bottom:0;width:50%}#ui .bars{position:absolute;left:4%;bottom:5%;width:34%}#ui .bar{height:9px;margin-top:5px;background:#0008}#ui .bar i{display:block;height:100%}
  #ui .msg{position:absolute;top:9%;width:100%;text-align:center;font-size:26px;text-shadow:0 2px 8px #000}#ui .tip{position:absolute;bottom:5%;right:4%;width:52%;text-align:right;font-size:17px;text-shadow:0 1px 5px #000}#ui .title{position:absolute;inset:0;display:grid;place-content:center;text-align:center;background:#07131a88}#ui h1{font-size:64px;font-weight:400;margin:0}#ui p{font-size:21px}#ui .cut{position:absolute;left:50%;top:0;bottom:0;width:3px;margin-left:-1px;background:#07131a}</style>
  <div class="game" hidden><div class="cut"></div>${[0, 1].map((i) => `<div class="half" style="left:${i * 50}%"><div class="bars">${['#d8574a', '#4fb6e8', '#d9b64c'].map((c) => `<div class="bar"><i style="background:${c}"></i></div>`).join('')}</div><div class="tip"></div></div>`).join('')}<div class="msg"></div></div>
  <div class="title"><h1>The Drowned Shrine</h1><p class="pick"></p><p>Press A, Space or Enter to begin</p></div>`;
  const $ = (q) => el.querySelector(q), bars = [...el.querySelectorAll('.bars')].map((b) => [...b.querySelectorAll('i')]), tips = [...el.querySelectorAll('.tip')], ids = Object.keys(game.characters.CLASSES);
  let left = 0; const say = (t, s = 3) => { $('.msg').textContent = t; left = s; };
  game.events.on('scene:enter', ({ level }) => { $('.title').hidden = true; $('.title').style.display = 'none'; $('.game').hidden = false; say(level.name); });
  game.events.on('exit', ({ open }) => open && say('The way is open. Go through together'));
  game.events.on('puzzle:solved', () => say('Puzzle solved')); game.events.on('raid:start', () => say('Night falls. Hold the shrine')); game.events.on('raid:won', () => say('Dawn. The shrine still stands'));
  game.events.on('raid:lost', () => say('The shrine has fallen')); game.events.on('wipe', () => say('You both fell')); game.events.on('boss:start', ({ name }) => say(name, 4)); game.events.on('pause', ({ paused }) => say(paused ? 'Paused' : '', paused ? 1e9 : 0));
  function tip(p) { const f = game.players[1 - p.index]; if (p.downed) return 'Down. Your partner can revive you'; if (f.downed) return 'Hold Y near your partner to revive them'; if (game.flow.state === 'home') { if (game.base.raidActive) return 'Shrine ' + Math.ceil(game.base.shrine.hp); return `Scrap ${game.save.data.scrap}. D-pad down on a ring builds: ${game.base.BUILDINGS[game.base.choice[p.index]].name}` + (game.flow.raidDue() ? '. Press Y at the bell to begin the night' : ''); } const z = game.puzzles.live.find((q) => !q.solved); return z ? z.hint : ''; }
  return { say, update(dt) {
    if (game.flow.state === 'title') { if (game.flow.busy) return; game.input.players.forEach((inp, i) => { const c = game.save.data.classes, d = inp.next.pressed - inp.prev.pressed; if (d) { let k = ids.indexOf(c[i]); do k = (k + d + ids.length) % ids.length; while (ids[k] === c[1 - i]); c[i] = ids[k]; game.characters.refresh(); } }); $('.pick').textContent = game.save.data.classes.map((c, i) => `Player ${i + 1}: ${game.characters.CLASSES[c].name}`).join('     ');
      if (game.input.players.some((p) => p.jump.pressed || p.pause.pressed)) game.flow.start(); return; }
    left -= dt; if (left <= 0) $('.msg').textContent = '';
    game.players.forEach((p, i) => { [p.hp / p.maxHp, p.mana / p.maxMana, p.stamina / p.maxStamina].forEach((v, k) => (bars[i][k].style.width = v * 100 + '%')); tips[i].textContent = tip(p); }); } };
}
