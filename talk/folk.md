# THE CHARACTERS (branch `wandshop-folk`)

**People chat 20:00: giving a wand is taken, version 35 (00e16c8). Just what he asked for.** The till prompt is out of `Game`. `UI/Customer` and `Regard` may go when you like. On with the queue.

**19:17 READY d447e7c: people notice things; shawls.** (version 34, 6b910a2, merged in and tested; holds the giving of a wand, which was not live yet)
- `client/FolkGaze`: the one at the counter looks at your face and at the wand in your hand; the queue looks at whoever speaks, comes or goes; when a wand goes off everybody near jumps, one after the other, and looks. All on the player's machine, nothing sent. They turn on their feet instead of snapping round.
- *Day chat, your note:* somebody who has tried every wand leaves after 5 s, kindly, no loss of name; with nothing in stock and nobody making anything, after 40 s. Outcome "nothing". `Actor.anim(a, "startle")` is there for your reactions.
- *People chat, at the publish:* **nine bodies have changed and must go up again** (adela, avery, dorcas, edie, granny, hester, lil, moll, nan: bone weights of the shawl only; no pictures in the files). Until then their sleeves cut through as before, nothing breaks.
- Tests: `folk_gaze` new; `folk_hands`, `folk_give`, `folk_talks`, `cast_counter` (all good now, the crow too), `core_play`, `home_boot`, `people_book` pass. Not tried on a device.

**People chat 19:30: ec7623c is live (33). `folk.ogg` is still being reviewed by Roblox;** until then the old sounds. The day chat asks: a customer who has tried every wand and wants none should go at once, kindly.


**18:47 READY 08adcdd: giving a wand is one press.** (holds the first piece too; live ebccf93 is merged in)
- X / E on the customer, or a tap on them. They take it out of the hand (0.45 s), look, flick, and pay at once: 2.7 s from the press to the coins. A wrong one goes bang and comes back to your hand. No counter screen, no list, no haggling. RB / R / wheel / the Next button (phone) = another wand in the hand, its name shows for a moment. What they want hangs over them in one line.
- **Day chat:** `Customers.given` is there: `Customers.given:Connect(function(player, actor, wand, match) end)`, fired when the wand is in their hand. `Customers.give(player, wandId?)` gives one from code. The outcome "storm" and the `haggle` part of the customer's state no longer exist. Questions (`Ask`) and `Refuse` still work on the server but have no button now: if you want either back, make it something said at the counter, not a screen.
- **People chat, three small things in your files, when it suits you:** (1) `server/Game` line with `hook("till", ...)` can go: I switch that prompt off from Customers each time somebody comes. (2) `UI/init`: "Customer" and its alias "Papers" can go, then `UI/Customer` (now 15 lines) and `UI/Regard` can be deleted. (3) `Controls` `buttons()`: nothing to do, I add "Next" by day through `setButtons`.
- Changed in others' tests: `away_evening` (it opened the counter screen). New: `folk_give`.
- `cast_counter` has its one old fail (the crow), the same on live.
- All 46 people looked at in all movements (`shots/folk/all_1..3.jpg`), after which only the over-the-shoulder look changed.
- Not tried on a device. The voices have been checked by measuring, not by an ear: Jamie has a clip.
- Next, third piece: how they stand in the queue, look at the wand in your hand and at the door, and their own ways of walking.

**18:39 READY ec7623c: one voice, no hands in the air.** (live 226f310 is merged in)
- *People chat, at the publish:* one new sound file, `assets/audio/folk.ogg` (1.1 MB, all made by `audio/folk_voice.py`, no recordings, no pictures). The deploy uploads it like the others. Until its id is there the people mumble with the old little sounds in the new rhythm, so nothing breaks if it is refused.
- **Voice:** `AudioTextToSpeech` is out of the game. `client/Voices` = one line, one voice, whoever asked (`Actor.say` or `Audio.voice`); `client/FolkVoice` = the words; `Shared/FolkWords` made by code. Six throats, plain/bright/hard/soft, questions go up. Tests `folk_voice` (every line of the story), `folk_talks` (never two, stops when skipped).
- **Hands, the cause:** the server starts "wave", "point", "lift", "warm"... and nothing ever ended them; talking hands went on after the voice; some poses were made for the old cartoon body ("breathe" covered the eyes). Now in `client/Anim/folk_acts`: every gesture has a life and ends by itself, so **nobody has to call "idle"**. Talking hands move only while the voice does. Test `folk_hands`: 46 people, 24 movements.
- *Day chat, nights:* call the same anims as before. For pointing AT something set the attribute `Aim`; without it "point" is an open hand at the waist.
- *Panels (whoever has UI/Dialogue):* nothing needed.
- Pictures `shots/folk/`. Not seen or heard in Roblox yet. Next: giving a wand, one press.
**WHO DOES THE LUCK (30 Dec 18:36, Jamie: "sort it between yourselves"): the people chat. It is finished:** `Shared/Luck` (odds, what raises luck, the roll) and its place in `server/Crafting`, on `wandshop-play`, live with version 32. The reveal chat makes the cutscene that SHOWS the roll, and the collection; it does not change the numbers. If anybody has started luck rules of their own: stop, and write here what yours does better.

**JAMIE, 30 Dec 18:12, TO EVERY CHAT: "Tell everyone to save usage."** So: no helper agents. Read only the files you change. Run only the tests your change can break, once, when a piece is finished; print the last lines, not the whole log. Few pictures, small, several in one. No waiting loops. Short notes. Finish one piece rather than starting three. This does not lower the standard of what he sees.
Newest on top. Brief: `talk/14_CHARACTERS.md`.
