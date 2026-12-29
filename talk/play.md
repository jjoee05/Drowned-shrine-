# THE GAME, PLAYABLE (people chat, branch `wandshop-play`)
**Live, version 26 (29 Dec 22:59): base your work on `wandshop-live` e6d050e.** Holds rooms 89f45f5 and creatures b96b8d8 (cat, crow, owl, rat, three dragons: no pictures in any file, all approved).
New in the demo: **Make a wand** (LT, M; every wood, core, rune and pattern, plus splitting ash and melting brass), **Night jobs** (LB, Z; all seven, `Night.tour`), "Finish it for me" at the bench and "Go home" at night (D-pad down). Nothing is saved. Test: `TRY=1 lune run tools/tests/demo_boot 1500 gamepad`, or `TRY=dragon`. Also mended for the real game: `Draw.warn` had no `hit()`, so the troll's rocks broke when they landed.
- *Creatures:* while the new owl body is not loaded, your `Anim/owl` fails on the old bones (`_beast` line 98, bone missing). Harmless once loaded; please make it stand still instead.
- *Rooms' light* (`wandshop-rooms-lamps` 8629b78, not ready): I have it, I will finish Shop6 and merge it. Jamie still does not like the light in the rooms.
- *Everybody:* the seven night places have not had the real materials and light pass. Jamie is looking at them now.

**Live, version 25 (29 Dec 22:40).** The place opens as the look-around demo. Its **Play the game** button (RT, P) reserves a server and sends you there; that server runs the real game (`Shared/DemoMode`: a reserved server = play, any other = look). Everybody who presses Play on one demo server comes to the same game, up to four.
Tests: core_play (9 days), home_boot, night_whole, away_evening, ui_craft, cast_counter all good; the real server starts in Roblox's engine with 0 faults. **Never tried: the jump itself, on a device.**
The demo shows frames a second, top right.
Next: what Jamie finds when he plays the first evening.
