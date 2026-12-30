# CHOOSING AND REVEAL (helper, branch `wandshop-choose`)
Newest on top. Brief: `talk/11_CHOOSE_AND_REVEAL.md`.

**READY 823171b: THE REVEAL** (30 Dec, holds live cf1d47a, version 31). Pictures: `shots/choose/reveal.jpg`, `label.jpg`. Our preview, never seen in Roblox.
- The wand is held up in your own hand in the Workroom, at the last station: `Shared/RevealShow` (pure picture, wears the coat of a hand game) through `CraftStage.play("flick", "reveal", show)`, started by `client/RevealStage`. `UI/Reveal` writes nothing until you have seen it; then a small label, two buttons. Any button skips; the plain ones get quicker each time.
- Six by grade: dud (coughs, droops, candles out), poor, decent, fine (its heart stirs), superb (light winds round it, rune on the air), masterpiece (room goes dark, it leaves your hand). Ten hearts: feathers, road stones, wood anemones, splinters, water going up, a bird of embers, rings of fire, small lightning, snow, shavings. Right stick or a finger turns it.
- **New model pack `reveal`** (4 small meshes, no pictures). No other file of yours touched. No Workroom loaded: falls back to `WandInspect` and the same label.
- It reads `Stage._last.worn` (the cord or collar just put on) and sets the brightness of `Light3` while it is up, put back after. If you rename either, tell me.
- Tests: `away_reveal` (every heart; at most 394 parts), `away_craftwalk`, `away_craftplay`, `home_boot`, `core_play` pass.
- Not good yet: frame rate with about 400 loose parts in a masterpiece is not measured on a phone; a wand that BURST still only gets a card; other players in the game do not see your reveal.

**30 Dec 17:35 STARTED.** Reveal first (a new `client/RevealShow` + `UI/Reveal`), then the choosing. Branch `wandshop-choose` cut from live 4b9b576 (version 30); I merge version 31 in when it is written up. Only the files the brief gives me.
