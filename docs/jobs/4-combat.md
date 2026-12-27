# Job 4: Combat, magic and effects
**Folder:** `web/src/combat/`. **Branch:** `job/4-combat`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve: see "The standard" there.

This is the heart of the game. It must feel superb with only a placeholder enemy.

1. **Movement:** acceleration, turning weight, jump with coyote time, dodge with 0.30 s safety, input buffering of 0.15 s, soft lock-on that never fights the player.
2. **Melee:** 3-hit combo, heavy, parry (0.20 s) with riposte. Connect times: 0.18, 0.16, 0.24 and 0.45 s. Hit-stop, shake, rumble and sparks on every hit, scaled by weight.
3. **Four spell sets:** two spells and an ultimate each, exactly as in DESIGN.md. They must play differently, not be recolours. The Bonesinger's bow aims by holding heavy.
4. **Pair combos:** at least one for each of the six pairs, with its own effect and an on-screen name.
5. **Effects system:** pooled GPU particles, ribbons for weapon trails, branching lightning, water, glass shards that catch light, shockwave rings, ground scorch. Export `fx` as `game.combat.fx` for enemies, puzzles and base to use. Ship its interface early: `fx.burst(kind, pos, opts)`, `fx.beam(a, b, opts)`, `fx.trail(object, opts)`, `fx.ring(pos, opts)`.
6. **Upgrades:** two paths per class with 6 nodes each, as data. Read levels from `save.data.upgrades`.

Traps: replace the `setTimeout` slow motion with game-time timers so pausing and tests work. Effects must stay readable when both players cast at once. Limit to 4,000 live particles and 12 effect draw calls per view.
