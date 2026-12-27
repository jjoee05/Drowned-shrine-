// Two Moons rules with no graphics. Each picture has three pieces, each on a ring; angle 0 means in place.
// Stage 0: one looks, the other walks the rings round. Stage 1: each sees one picture and turns the pieces of the other. Stage 2: every turn also drags a piece of your own.
export const TOL = 0.05, SPAN = 0.9, HOLD = 1.1;
export function setup(rnd, stage) {
  const far = () => (rnd() < 0.5 ? -1 : 1) * (0.38 + rnd() * (SPAN - 0.42)), ang = [[far(), far(), far()], [far(), far(), far()]], drag = [0, 1].map(() => { const p = [0, 1, 2].sort(() => rnd() - 0.5); return p.map((k) => ({ k, by: (rnd() < 0.5 ? -1 : 1) * 0.45 })); }); return { ang, drag: stage === 2 ? drag : null };
}
// Player `who` turns piece k of the other picture by d.
export function turn(S, who, k, d) { const o = 1 - who, c = (v) => Math.max(-SPAN, Math.min(SPAN, v)); const was = S.ang[o][k]; S.ang[o][k] = c(was + d); const real = S.ang[o][k] - was; if (S.drag && real) { const g = S.drag[who][k]; S.ang[who][g.k] = c(S.ang[who][g.k] + real * g.by); } }
export const aligned = (a) => a.every((v) => Math.abs(v) < TOL);
// Two people taking turns to fix the worst piece they can reach. Returns how many turns it took, or 0.
export function solve(S) { const T = { ang: S.ang.map((a) => [...a]), drag: S.drag }; for (let i = 1; i < 60; i++) { if (T.ang.every(aligned)) return i; const w = i % 2; let k = 0; T.ang[1 - w].forEach((v, j) => { if (Math.abs(v) > Math.abs(T.ang[1 - w][k])) k = j; }); turn(T, w, k, -T.ang[1 - w][k]); } return 0; }
