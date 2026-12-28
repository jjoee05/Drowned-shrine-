# Interface (job 8)

Everything on screen that is not the world. No images or fonts: `letters.js` draws the lettering, `icons.js` every picture.

**For other modules**
- `game.ui.say(text, seconds)`: one plain line. `game.ui.banner(title, sub, seconds)`: a big arrival. `game.ui.cinema(true)` hides everything for a cutscene; call it with `false` afterwards.
- `game.ui.tell({ title, who, text, seconds, player })`: a story line. No `player` means both halves. The Journal page appears by itself once `game.story.pages()` exists.
- The Menu button and `map:toggle` open the game menu: Map, Heroes, Journal, System. Explored ground is saved in `save.data.explored`.
- `game.ui.busy(i)`: player `i` is in a menu. Their buttons are borrowed, so your code already sees them let go (`input.js`).
- Shown by itself: health with rally, mana, stamina, `ult`, `flow`, `weave`, riposte, open foes to finish, `puzzle.hint` within 17 m, `puzzle:progress` and solved seals, `enemies:warn` and `enemies:hint`, `enemies:phase`, `spell:combo`, essence and scrap gained, and `base.menu(i)`, `base.wave`, `raid:won`.
- `boss.phaseMarks` (shares of health, default 0.66 and 0.33) places the marks on the boss bar.

**Events sent** `ui:sound{name, player}` with `move accept back deny open ready learn taught results`.
**Saved** in `save.data`: `settings {master music effects look invert shake text quality}`, `taught`, `started`.

**The title** sits under water and surfaces as levels are finished. Freeing Vael clears it and mends the moon in the O.

`node web/src/ui/test.mjs [title | home | fight | boss]` presses real buttons through every screen and writes `shots/ui/*.png` at 1920 x 1080.

## The font
`font.js` holds **Shrine**, our own reading font in two weights (25 KB), cut from the same strokes as the logo by `make-font.py`. Change a letter there and run `python3 web/src/ui/make-font.py`. Any page can use `font-family: Shrine`.
