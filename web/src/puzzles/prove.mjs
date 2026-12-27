// node web/src/puzzles/prove.mjs [seeds]   Proves every random layout can be solved.
import { rng } from './rng.js';
const N = +process.argv[2] || 300; let bad = 0; const want = process.argv[3];
const run = async (name, fn) => { if (want && want !== name) return; const t = Date.now(); let fail = 0, note = ''; for (let s = 1; s <= N; s++) { const r = fn(rng(s * 7919), s); if (r !== true) { fail++; note ||= `seed ${s}: ${r}`; } } bad += fail; console.log(name.padEnd(10), `${N - fail}/${N} solved`, `${Date.now() - t}ms`, note); };
const S = await import('./logic/shadow.js'); await run('shadow', (r) => [0, 1, 2].every((st) => S.layout(r, st)) || 'no answer');
process.exit(bad ? 1 : 0);
