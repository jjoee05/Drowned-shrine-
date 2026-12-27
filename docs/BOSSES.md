# Boss rules

Bosses are the reason people play this. Each must be **hard, fair, different from every other boss, and beatable by any two classes.** Job 6 owns this, job 4 supports it.

## Any pair can win

- **No fight may need a certain class.** Everything required uses what all four share: move, jump, dodge, parry, light, heavy, interact, revive.
- **Every class gets a moment to shine**, at least once per phase:
  | Class | What the boss offers it |
  |---|---|
  | Stormbinder | Something wet or metal to chain through, and a high or distant spot worth blinking to |
  | Bonesinger | A target best hit from range, and a time when a beast can hold attention |
  | Glasswright | A projectile or beam worth reflecting, and a repeated pattern to use an Echo on |
  | Tidecaller | Small things worth dragging together, and an attack a wave can block |
- **Every pair combo does something visible** to a boss: extra guard damage, a stumble or a broken part.
- **Two close fighters, two ranged fighters and one of each** must all have a way to win. A boss answers far players with a leap or charge, and close players with sweeps, so no position is safe for ever.
- **Bosses resist, never ignore:** slows and pulls work at a quarter strength. Nothing locks a boss in place.

## Proof, before a boss counts as finished

`node web/src/enemies/dev/fight.mjs` must run **all six pairs**, several times each, with bots that make human mistakes (0.25 s reaction, some missed parries). Post this table on the board:

| Pair | Win rate | Typical time | Times downed | Health left |
|---|---|---|---|---|

- No pair more than 25% faster or slower than the average.
- Skilled bots win about 70%. Clumsy bots (0.4 s reaction, half the parries missed) win under 15%.
- People: about 8 minutes for a good winning attempt, and 5 to 10 tries for a first win. The real numbers come from the brothers, and theirs decide.

## Hard but fair

- Difficulty comes from reading, timing and teamwork. Not from huge health, instant kills or crowded screens.
- One hit never kills from full health. Two mistakes in a row may.
- Every loss teaches: players can say what hit them and what they should have done.
- Retry takes under 10 seconds, with no walk back and no repeated entrance.
- After five losses offer quiet help in the menu. Never switch it on without asking.

## Interesting

- Each phase asks a **new question**, never the same attacks with more health.
- At least one mechanic needs both players doing **different** things, and roles swap so both do each.
- The arena changes. The music changes. The boss reacts to how you play.
- One moment people will retell. Vael has the duet strike.
- **Skipping a mechanic by raw damage must not be the best plan.** In Vael's second phase the shield halves damage and the phase ends at 50% health, so a strong pair may ignore the seals. Cut damage much further until the seals are lit.
