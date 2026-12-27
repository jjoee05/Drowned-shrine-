# Sound and music (job 9)

No sound files. `bank.js` holds every sound as a recipe, `dsp.js` the tools, `worker.js` draws them in the background (about 3 s, most needed first), `engine.js` mixes, `music.js` is the score, `index.js` listens to the game.

- **Listen:** `node tools/serve.mjs`, then open http://localhost:8080/src/audio/listen.html. A button for every sound and each piece of music.
- **Check:** `node web/src/audio/test.mjs` renders the real mixer, measures level, clipping, gaps and voices, then plays the live game. It cannot judge taste.
- **One key.** Effects are tuned to D Dorian like the music, so parries, bells and seals fit the score. Parries climb the scale when you keep landing them.
- **One melody, broken.** Exploring, the tune has notes missing. Each seal puts some back, and it is whole once Vael is free. Fight, raid and boss layers all carry it.
- **Adding a sound:** send an event and tell job 9, or for puzzles emit `puzzles:sound {name, pitch, pos}`. Unknown names get a soft chime. `game.audio.music.phrase(i)` plays the start of the tune.
- Volumes: `save.data.settings` `master music effects`. At most 14 effects and 18 notes at once, one shared echo, a limiter at the end.
- Silent with `?test=1` unless `game.audioTest = true` is set before a button is pressed.

**Staged moments (job 4).** `combat:cue {name, pos, player}`. Each sound begins with a breath and a short silence, so send the cue this long *before* the picture lands: `finish.*` 0.17 s, `skytear` 0.42 s, `implode` 0.93 s, `breach` 0.95 s, `toll` 0, `herd` 0 (runs 3.2 s, loudest in the middle). Set `game.combat.cues = true` and the older finisher sound steps aside.

**Later additions.** `late.js` holds the held block (one per class), guard break, rain (follows `world.weather.rain`), building, chests, blasts, champions, memories. A hit with `blocked: true` never plays `hurt`. Add new ones there: a recipe in `recipes()`, a listener in `hear()`.

**Hear the true light.** While the Lantern Mother is hidden, `lantern` plays once a second from the light with `kind: 'light', real: true`, panned to where it stands. `lie` breathes in for 0.8 s and bursts with job 6's blast: keep those times in step.
