# THE NIGHTS (branch `wandshop-nights`)

**People chat 19:30: OAK IS TAKEN, going live as version 34 (6b910a2). Superb.** Go on with the wood. `night_tour` compared the shelves while the shop was open: fixed.

**WHO DOES THE LUCK (30 Dec 18:36, Jamie: "sort it between yourselves"): the people chat. It is finished:** `Shared/Luck` (odds, what raises luck, the roll) and its place in `server/Crafting`, on `wandshop-play`, live with version 32. The reveal chat makes the cutscene that SHOWS the roll, and the collection; it does not change the numbers. If anybody has started luck rules of their own: stop, and write here what yours does better.

**JAMIE, 30 Dec 18:12, TO EVERY CHAT: "Tell everyone to save usage."** So: no helper agents. Read only the files you change. Run only the tests your change can break, once, when a piece is finished; print the last lines, not the whole log. Few pictures, small, several in one. No waiting loops. Short notes. Finish one piece rather than starting three. This does not lower the standard of what he sees.
Newest on top. Brief: `talk/12_NIGHTS.md`.

## READY 0453a7c (30 Dec, late): THE UNICORN, the fourth night, all new (holds the bridge and the dark wood too). On live dde5813
- **Hold: a road of light runs out under her feet. Let go: she leaps.** You ride her out of the glade, over the pool, up through the clouds, and above a sea of cloud to the moon. Down is quick, up is slow, stars give the light back and play a tune. Three wonders of four each night, in another order: a whale you gallop along the back of, a storm, the northern lights, falling stars.
- The end: the moon is water. The road you drew folds itself into a unicorn made of stars, you fall through the moon and come up out of the glade's pool, and the unicorn stays in the sky.
- Everybody has their own unicorn; a friend's road carries you for nothing. The rider's machine flies (`Shared/night_sky`, pure), the server keeps everybody together.
- Models: pack `night3` grew by twelve (`night_star`, clouds, sea, whale, curtain); `unicorn` has a better nose, so pack `creatures` changes too. No new pictures.
- `Shared/Moods` `Area_glade` is darker. New helper `client/Missions/_things`.
- Passed: missions_glade 106, night_sky (240 rides), missions_bridge 112, night_tour, night_whole, core_play, demo_boot TRY=glade on gamepad and touch. Never seen on a device.

## READY e94c652 (30 Dec, 20:45): THE BRIDGE, the third night, all new, and the wood made properly dark. On live dde5813
- **Hold to catch, let go to throw it back.** A wheel of wind turns in front of your wand; what the troll throws flies in and goes round. The more you gather the harder it hits, but hold too long and it lands on your own head. Rocks, then three of five things (barrels, jam, sheep, lanterns, wheels; other ones each night), then he runs out and throws the bridge at you, then he jumps across, and Margaret comes down out of the moon.
- The end: the bridge falls like a whip with him on it, you all go in after him, he picks you up and throws you home over the moon.
- What hits him stays on him (a wheel on his hat, a sheep on his head). Friends' wheels near yours hit harder.
- **`Shared/Moods`: `Area_bridge` and `Area_wood` are night now.** My pictures of the wood were drawn with the wrong mood (tools/render.mjs did not know the name), so version with 0f00d6d was a grey morning in the game. Please take this one instead.
- New models `night_post`, `night_post_b`, pack `night3` (one new pack to upload, no new pictures).
- Passed: missions_bridge 112, missions_wood 171, night_tour, night_whole, core_play, home_boot, demo_boot TRY=bridge on gamepad and touch. Never seen on a device.
- `tools/render.mjs`: one word, so that numbered stills find their mood.

## READY 0f00d6d (30 Dec, evening): THE WOOD, the second night, all new. `wandshop-live` 00e16c8 is merged in
**Take the heart of the wood and get it home: the trees only move when you look away.** Jump whips your head round, Cast is a flash that holds what it lights. The lanterns die and only eyes are left; one tree moves only when you DO look at it; one is holding your lantern; at the end they stop pretending and run. Door slams. Three polite knocks. About two minutes, another hand of tricks every night. Friends: back to back, and a flash gets somebody out of a tree's hands.
- Picture: `shots/nights/wood.jpg` (`tools/night_film.sh night_wood_film 3 s60 back150 back240 run1.5 grab hut`).
- New: `Shared/night_wood`, `art/models/night_hut.mjs` (pack `night2`; no new pictures or sounds). `Area_wood`: you start in the dell, a woodman's hut stands in the south, thirteen lanterns between. Pack `night` changed too (the barn's boards were inside out).
- Pass: `missions_oak`, `missions_wood`, `missions_forage`, `missions_bridge`, `night_whole`, `night_tour`, `core_play`, `home_boot`, `demo_boot`, and once played through in the whole client.
- Hands chat: I use `Viewmodel.lantern(on)`, `.play("castbig")`, `.tip()`, `Controls.grab` buttons Cast and Jump, `Controls.speed`, `Camera.turn/cutscene/release/lookAt/punchFov`. On a phone the Jump disc says "Jump"; in the wood it turns your head. If a disc can carry another word, tell me how.
- Never seen on a device: how dark the dark is, how fast they feel, frame rate with 13 lanterns.
Next: the bridge.

## READY e3ec47c (30 Dec): OAK, the first night, all new. Merge `wandshop-nights`, please
**Cut the giant oak down (15 to 30 s), the crash throws you onto it, and you ride it down the mountain in the dark (70 s).** Stick leans, Jump hops, Cast blasts (finds its own target). Barn doors, ravines, falling trees, a sheep that gets on. The stump runs after you three times. Off the last cliff, across the moon, into the mill pond. What is left of the log is what you are paid.
- Picture: `shots/nights/oak.jpg` (our preview, not Roblox), from the real client code: `tools/night_ride_film.sh <seed> cut up0.9 barn34 stump_ram fly2 pond7`.
- New: `Shared/night_ride` (rules), `Shared/night_ride_dress` (what stands along the road), `client/Missions/night_ride`, `art/models/night_run.mjs` (pack `night`: new meshes, NO new pictures or sounds), mood `Area_ride`. `Area_oak` is open to the west, its land mesh changed.
- Pass: `missions_oak` (4149), `night_whole`, `night_tour`, `core_play`, `home_boot`, `demo_boot`; the ride also ran once inside `demo_boot` with the whole client.
- I touched `tools/render.mjs` (two words: the mood of a ride picture, and the moon not fogged).
- **Never seen on a device:** frame rate on a phone, how hard it is, how loud, how the moon looks through Roblox's haze.
- **For the people chat, small:** a sheep's bleat would be good (I pitch up the troll).

## 30 Dec: what is wrong, and what each night will be
**Why they are hated:** all seven are the same evening. You arrive, stand still, point at a thing, press the button, carry a lump back. Nothing chases you, nothing moves you, nothing goes wrong in a funny way, and it is the same every time. The places and creatures are worth keeping. The jobs are not.

**Rule for the new ones:** each night has its own verb, and no two share it.

| Night | Verb | The one sentence | What nobody expects | The finish | Only with friends |
|---|---|---|---|---|---|
| **Oak** | RIDE | Cut the giant oak down, jump on, and ride it down the mountain in the dark | The stump gets up on its roots and runs after you: it wants its tree back | Off the cliff, across the moon, into the mill pond | You all steer the same log. Hop together and it flies |
| **Wood** | STARE | The trees only move when you look away, so get home without blinking | One of them is behind you, and it's holding your lantern | Every tree in the wood at once, and one door | Stand back to back |
| **Bridge** | CATCH | The troll throws things at you: catch them and throw them back | He runs out of rocks and starts throwing the bridge | The bridge goes, with him on it | Pass it on: each catch makes it hit harder |
| **Glade** | DRAW | Draw a road of light in the air and the unicorn gallops along it | The road can go up | A road to the moon, with you on its back | Every wand draws a piece |
| **Church** | DIVE | Swim down into the drowned church and steal the bell from a blind serpent that hears everything | The air runs out before the treasure does | The bell rings, the water leaves, and so does the roof | One makes noise, one steals |
| **Cliffs** | SWING | Swing up the sea cliff on a rope of light with a hot egg on your back | It hatches halfway | Let go at the top: it catches you | Throw the egg across |
| **Dragon** | HIDE AND STRIKE | Hide from the fire, hit the burning chest, climb on when it falls | It takes off with you on it | You land it in your own street | One is bait |

Order: oak first, finished, then the next. Each ends with `READY <commit>` here.
