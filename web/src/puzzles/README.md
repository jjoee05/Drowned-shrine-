# Puzzles (job 5)
One file per puzzle in `types/`, its rules with no graphics in `logic/`. `kit.js` holds what they share: puzzle coordinates, floors, bumping, hints, sounds, the solve moment.
- `node web/src/puzzles/prove.mjs 300` proves every random layout can be solved.
- `node web/src/puzzles/feet.mjs [type] [--say]` solves them in the real levels with two bots that only use the stick and buttons. **Run this after changing any height, distance or timing.** It found an unfair climb, a missing stair and a beat with no forgiveness.
- `node web/src/puzzles/test.mjs shadow --runs=6 --shots` solves one in the real game, turned to different angles, and photographs it.

`test.mjs --real` plays every puzzle in the real levels with its real id, twice. Run it with the newest world merged: a puzzle sleeps until a player is within 75 m, which once hid a bug.

Sounds are events for the PM: `puzzles:sound { name, pitch, pos, id }`. `pitch` counts scale steps from 0. Names: `stage stone take drop shadow spirit lost chime solved`, and those listed at the top of each type.
Players stand on puzzle surfaces through `game.puzzles.floorAt(x, z)` (world height or null), which combat already uses.

`game.puzzles.action(i)` says what a button does for player `i` at a puzzle now: `{ b, t, s?, plain? }` or null, in the same shape as the interface uses.

Events: `puzzle:progress { id, stage, of }` each time a stage is finished, `puzzle:solved { id }`, then about 5 s later `puzzles:seal { id, index, of, pos }` when the spark reaches the gate. `index` counts from 0 and `of` is how many seals the gate has. **Job 2:** light seal number `index` on that event. The spark aims 4.2 m above the ground at `level.exit`.

## The Sky Engine (`types/engine.js`)

One great machine per level, beside the route: marsh 24,-36, stair 52,3, hall 0,-7. It is not in `live`, lights no seal and never blocks the gate; reach it with `game.puzzles.engine`.
Both players take an arm (Interact) and push the same way; the view swings with the arm, so left is always left. Stop on the bright mark, three times. The third mark walks away. One person alone cannot move it.
The sky starts to turn as soon as the arms move: marsh day, dusk, night, then the great moon; stair dusk, night, then dusk again; hall moonlight, sunset, then full golden day in a place that has been dark for an age. Solved engines survive both players falling.
Events: `engine:turn {k}` on each click of the dial, `engine:lock {n, x, z}` as mark n (0 to 2) locks, `engine:awake {x, z}` at the end. Sounds (`puzzles:sound`): take, drop, stuck, ratchet, lit, solved.

## First meetings (`meet.js`)

Walking up to a machine for the first time shows its name and one line on that player's half (`game.ui.tell`), never how it works. Not during a fight, not when solved, once per visit. Event: `puzzle:meet {id, type, player}`.

## Halfway saves

Solved puzzles and engines of an unfinished level live in `game.save.data.progress[levelId].puzzles` (ids). Written on every solve, restored on load, removed by `level:complete`. Other jobs may add their own field beside `puzzles`.
