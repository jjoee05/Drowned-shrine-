# JOB: THE CHARACTERS
Jamie, 30 Dec 18:09: "sort out these characters even more, they've voiced come before like another voice, not actually saying the words just like following the subtitles it's a weird sound. They randomly put their hands up in random places, I also just want to give them the wand and not have to enter like a specific thing to do so. Maybe just get rid of the voices and keep those sounds meant to sound like sims voices almost."

## 1. The voices: one, and it is a made-up language
- **The speaking voice goes.** `src/client/Voices.luau` reads the subtitles with Roblox's speech, and the mumble (`Audio.voice`) plays before it and under it. That is the "other voice" he hears. Turn the speech off for good; nothing may start two voices for one line.
- **What stays is the mumble, made good:** like the Sims, a language nobody knows and everybody understands. Whole words with a rise and a fall, not one beep a letter. Each person their own: age, size, temper. Questions go up. Angry, shy, delighted and suspicious sound different with the subtitles covered. It starts with the line, ends with the line, stops when the line is skipped, and is never two at once.
- The mouth, the head and the hands follow that sound (`rig.mem.voice`).
- New sounds are made by our own code only (see how `v_low`, `v_high`, `v_old`, `v_young` were made). No recordings of people, nothing downloaded.

## 2. The bodies: no more hands in the air
- Find every case where a hand or an arm goes somewhere for no reason, and why: poses that do not belong to these bodies, two movements at once, an arm that never comes down, hands through coats, faces and counters. Look at `Anim/customer`, `Anim/gent`, `_human`, `_acts`, and who calls `Actor.anim` / `Cast.anim`.
- Rule: **at rest, hands rest** (at the side, on a bag, on the counter, in a pocket). A hand moves only for a reason you could name, and comes back.
- A test that fails when it happens: every person, every movement, hands inside a sensible space, never through the body, never still in the air for more than a moment.
- Then make them alive: weight from foot to foot, looking at what matters (you, the wand, the door), walking that fits their size, standing in a queue like people.
- Pictures of all of them in all movements, looked at by you, before READY.

## 3. Giving somebody a wand
- **Hold a wand, walk up, press one button, they take it.** No screen to go into, no "offer a wand" box, no list, no close-up you have to enter. On touch: tap them. The hand comes out, the wand passes from hand to hand, they look at it, they try it.
- Changing which wand you hold is one press as well, and you see it in your hand.
- What they want is seen from where you stand: one short line over them or in their own picture language, not a page.
- Price: they pay at once what it is worth to them. If haggling stays, it is one press for "a bit more?", never a must.
- Works with a pad, touch, and four players at the counter at once.

## Files
- **Yours:** `src/client/Voices.luau`, the voice part of `client/Audio.luau`, `client/Anim/customer, gent, _human, _acts, _gait`, `client/ActorRenderer`, `client/SkinRig`, `client/PeopleCloth`, `Shared/PeopleWay`, `Shared/Actor`, `people/*` except `hands.py`, `UI/Customer`, `UI/Regard`, `UI/Closeup`, `client/Viewmodel` (the wand in your hand), and in `server/Customers.luau` the part from "a customer is at the counter" to "he has paid". New files: begin with `folk_` or `Folk`.
- **Not yours:** creatures (nights), who comes and what they say, their reactions in the shop after the try (`talk/day.md`), wand making, lighting, `deploy/`.
- **You and the day chat share the counter.** You: the person, the voice, the giving. They: who comes, why, what happens afterwards. Signal between you, on the server: `Customers.given(player, actor, wand, match 0..1)`, fired when the wand is in the customer's hand; they build on it. You make it, and write in `talk/folk.md` when it is there.

## How
Branch `wandshop-folk`, made from `wandshop-live`. First piece, today, small: speech off, one good mumble, hands down. `READY <commit>` in `talk/folk.md`. Second: giving a wand. Third: the rest. The people chat merges and publishes. Tests `cast_counter`, `core_play`, `home_boot`, `home_panels`, `demo_boot`, `people_book`, `look_cases` pass. Merge `wandshop-live` in before every READY.
