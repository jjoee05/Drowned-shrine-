# Home builders: read this, then only what your job names
- Base: this workspace, branch `wandshop-home` = the current demo. The lead commits; you never run git writes. Two teams work on this game: edit only files your job names.
- The heart is the ANOMALY game (docs/drafts/ANOMALY.md rules in §1): people and rooms with something wrong; see, doubt, check, decide. Your part must feed it: a clue, a doubt, dread, or relief after it.
- Quality bar (Jamie): realistic surfaces and light on whimsical shapes; nothing flat, plain, floating or toy-like; motion has weight; below 9/10 do another loop. No Harry Potter anything. British wit. No placeholder text.
- LEAN, hard rule: usage ran out last time. Read only files you need and only once; batch edit+build+test in one command; print little; one small render per loop; no essays. Budget: aim to finish in about 60 tool calls. If you must choose, finish and test the whole job first, then polish.
- Checks: `tools/check.sh <filter>` (Roblox types; no new errors), Lune tests `../bin/lune run tools/tests/<name>`, `node art/build.mjs <file>`, `node tools/render.mjs`. Nothing has run in Roblox: say so.
- End with a report of at most 12 lines: what exists, how tested, debts, lines others must add.
