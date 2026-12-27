# Job 6: Enemies and bosses
**Folder:** `web/src/enemies/`. **Branch:** `job/6-enemies`. You have push access: push, open and merge your own pull requests as described in `CLAUDE.md`, rule 3. Aim to overachieve: see "The standard" there.

1. **Vael, the Moon-Drowned Stag first.** Three phases as in DESIGN.md, with a full skeleton, fur shells or cards, glowing antlers and brass beneath. At least 9 attacks, each with a distinct silhouette in its wind-up. A 10 s entrance and a proper death.
2. **Fairness rules:** white flash 0.35 s before a parryable hit, ember ground marks for attacks to dodge, no hits from off screen without a sound event and an edge warning (`enemies:warn{player, dir}`). Never more than two attackers striking one player at once.
3. **Six normal enemies**, each teaching one skill: `husk` (basics), `lanternfox` (feints, so do not parry early), `bogknight` (shield, so flank it together), `mirecaller` (heals others, so prioritise), `wisp` (ranged, reflect it), `brasshound` (fast pair hunters).
4. **AI:** a small state machine with circling, spacing and turn-taking. Raiders with `opts.path` follow it, attack buildings in the way and target the shrine.
5. **Two-player design:** the boss reads which player is close, far or reviving, and answers. Health scales only slightly.
6. Boss framework as data (phases, attack list, weights, cooldowns), so gods 2 to 10 reuse it.

Traps: replace `setTimeout` with game-time timers. Keep `enemies.live` correct, because raids and exits depend on it. Budget 12 enemies on screen, instanced or under 4 draw calls each.
