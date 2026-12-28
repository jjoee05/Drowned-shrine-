# Reviewer
Read `talk/start/README.md` first.
- **Branch:** `wandshop-review (create it from wandshop)`
- **Notes:** docs/QUALITY.md, talk/review.md (new)
- **Pictures:** `shots/reviewer/`
- **Where it stands (28 Dec 06:00):** core_play now PASSES: three full days, one and three robot players. missions_oak still fails one scenario of eight: the real client in the mock (FX does not load, so no chops register).
## Next
You fix nothing in the game; you find faults, with file and line, in talk/review.md, worst first, addressed to an owner.
1. Finish Q6: that last missions_oak scenario (tools/tests/missions_mock.luau).
2. Make core_play run all six stages and the finale with 1, 2 and 4 robots, with one leaving and one joining late.
3. Hostile review of everything on `wandshop`: soft-locks, unfair Hushed, dull stretches, triangle budgets (the street plus the new front is about 290,000 awake).
