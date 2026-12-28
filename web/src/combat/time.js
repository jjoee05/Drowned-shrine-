// Slow motion and delayed actions, all in game time so pausing and the automated check behave.
export function createTime(game) {
  const timers = []; let slowLeft = 0, slowScale = 1;
  return {
    pace: () => (slowLeft > 0 ? Math.min(slowScale, game.timeScale || 1) : 1),
    // Runs fn after a number of game seconds.
    after(sec, fn) { timers.push({ left: sec, fn }); },
    // Slow motion for the whole screen. Both players feel it, so keep it for parries and big moments. sec is real seconds.
    slow(scale, sec) { if (slowLeft <= 0 || scale <= slowScale) { slowScale = scale; slowLeft = sec; } },
    update(dt) {
      const real = dt / Math.max(0.05, game.timeScale);
      if (slowLeft > 0) { slowLeft -= real; game.timeScale = slowLeft > 0 ? (slowLeft < 0.08 ? slowScale + (1 - slowScale) * (1 - slowLeft / 0.08) : slowScale) : 1; }
      for (let i = timers.length - 1; i >= 0; i--) { const t = timers[i]; t.left -= dt; if (t.left <= 0) { timers.splice(i, 1); t.fn(); } }
    },
    clear() { timers.length = 0; if (slowLeft > 0) game.timeScale = 1; slowLeft = 0; },
  };
}
