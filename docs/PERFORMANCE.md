# Running well on the real machine

**The target is one thing only: an Xbox Series S in Developer Mode, two players in split screen, inside a web view, on a television.** Not a gaming PC, not one player. If it does not run well there, it does not count as done.

## What that machine gives us

- Set to type **Game**, Microsoft documents 5 GB of memory, 4 exclusive and 2 shared processor cores and full access to the graphics chip. Set to **App** it is 1 GB and a share of 45%. We ask for Game.
- We do not get all of that. The game runs in a web view, so every draw call passes through extra layers, and all game code runs on **one** core.
- **Split screen draws the world twice**, plus shadows and mirrors. One tree costs up to four trees.
- Memory is shared with the picture itself: keep our textures and geometry under 700 MB, and allocate nothing during play.

## The targets

| | Target | Never worse than |
|---|---|---|
| Frame rate in play | 60 | 45 |
| Worst 1% of frames | 45 | 30 |
| Boss and full raid | 60 | 40 |
| Game code per frame | 5 ms | 8 ms |
| Loading a place | 4 s | 8 s |

A steady 60 at lower resolution beats a sharp picture that stutters.

## Everyone's share

Both views, shadows and mirrors included, in the busiest moment. The total is 500 calls and 700k triangles. **Now: 629k at home by day with real characters, before a raid. We are nearly full.**

| Job | Draw calls | Triangles | Code per frame |
|---|---|---|---|
| 1 Graphics (sky, water, effects passes) | 60 | 40k | 0.5 ms |
| 2 World | 150 | 300k | 0.5 ms |
| 3 Characters, both players | 40 | 90k | 0.8 ms |
| 4 Combat effects | 50 | 40k | 1.0 ms |
| 5 Puzzle in view | 40 | 50k | 0.4 ms |
| 6 Enemies, twelve or one boss | 80 | 120k | 1.2 ms |
| 7 Base in a full raid | 60 | 50k | 0.4 ms |
| 8 Interface | 0 | 0 | 0.3 ms |
| 9 Sound | 0 | 0 | 0.3 ms |

Over your share? Fix it before adding anything. Need more? Trade with another job on the board.

## What costs most here, in order

1. **Pixels covered many times:** grass, particles, fog, glass, water. Keep see-through layers thin and small, never several across the whole screen. Test standing inside them.
2. **Full-screen passes:** each one costs both views. Job 1 merges them, nobody else adds one.
3. **Draw calls:** merge still things, instance repeated things, share materials.
4. **New shaders appearing in play:** they freeze the picture. Create and warm every material during `load`, including spells and late boss phases.
5. **Garbage:** no new objects, arrays, closures or strings each frame. The collector's pause is a visible stutter.
6. **Distance:** beyond 40 m use a simple version, beyond 90 m a flat one. Small things cast no shadow and appear in no mirror (`render.noReflect`).
7. **Page layout:** job 8 changes only transforms and opacity during play.

## How to check

- `node tools/beauty.mjs` prints calls and triangles. "OVER BUDGET" blocks a merge.
- `game.perf.parts` holds milliseconds for each module's code.
- The machines we build on have no graphics chip, so **no one here can measure frame rate**. Never claim one. The brothers run the benchmark on the console (hold View for 2 seconds) and the PM posts the table on the board. Those numbers decide.
