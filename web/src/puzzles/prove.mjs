// node web/src/puzzles/prove.mjs [seeds]   Proves every random layout can be solved.
import { rng } from './rng.js';
const N = +process.argv[2] || 300; let bad = 0; const want = process.argv[3];
const run = async (name, fn) => { if (want && want !== name) return; const t = Date.now(); let fail = 0, note = ''; for (let s = 1; s <= N; s++) { const r = fn(rng(s * 7919), s); if (r !== true) { fail++; note ||= `seed ${s}: ${r}`; } } bad += fail; console.log(name.padEnd(10), `${N - fail}/${N} solved`, `${Date.now() - t}ms`, note); };
const S = await import('./logic/shadow.js'); await run('shadow', (r) => [0, 1, 2].every((st) => S.layout(r, st)) || 'no answer');
const U = await import('./logic/unwatched.js');
if (process.argv[3] === 'bake') { const { writeFileSync } = await import('node:fs'); const good = []; for (let s = 1; good.length < 160; s++) { const L = U.attempt(rng(s)); if (L && U.play(L)) good.push(s); } writeFileSync(new URL('./logic/unwatched.good.js', import.meta.url), `// Seeds proven solvable. Made by: node web/src/puzzles/prove.mjs 1 bake\nexport const GOOD = [${good}];\n`); console.log('baked', good.length, 'of', good.at(-1)); process.exit(0); } await run('unwatched', (r) => !!U.planFor(U.layout(r)) || 'no answer');
const B = await import('./logic/bells.js'); await run('bells', (r) => [0, 1, 2].every((st) => B.song(r, st)) || 'no answer');
const Mo = await import('./logic/moons.js'); await run('moons', (r) => [0, 1, 2].every((st) => Mo.solve(Mo.setup(r, st)) > 0) || 'does not settle');
process.exit(bad ? 1 : 0);
