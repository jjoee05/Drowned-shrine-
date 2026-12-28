# Handover: crafting rules, branch wandshop-craft-design
## Done
- `Items.patterns` (18; 10 with art), `Items.holds/weakest/patternState/patternProgress/patternEarned/costOf/wandModel`, `WandMath` by pattern, `Balance.fan/wish`, prices 750/1700/3600, `server/Patterns` (learn, restore), `Crafting` checks, `CaseGen.wish`. Contract: top of docs/PAYLOADS.md.
- Old saves: no version bump. Wands without `pattern` are left as they are; patterns are worked out again from sales, catches, night jobs and stage.
- Tests: `core_patterns`, `away_craftdraft`, `away_craftmoney`; `core_bots` uses patterns.
## Adding the art of a shape
Models `wand_k` Penny Wand, `wand_l` Left-Hander, `wand_m` Balance, `wand_n` Barrow Bell, `wand_o` Cat's Tail, `wand_p` Songbird, `wand_q` Wilhelmina, `wand_r` Inside Job, each with `_fine`. Then set `art = true` in Items and run `core_patterns` (it says which are ready). Also `node tools/forge_grip.mjs`.
## Not built
The usual, the lamp holder, wrong hands per wand (docs/drafts/CRAFTING.md section 5: agree with the anomaly agent first), chalk line from the shape, pattern wall, a voice for learning a pattern.
## Debts
Never run in Roblox. Sound and scene for learning are only a Toast. The three wish lines in CaseGen need the writer.
