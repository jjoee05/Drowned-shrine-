# JOB: THE DAY, AND ONE GAME FROM START TO FINISH
**CHANGED 30 Dec 18:15, and this goes before the order in your prompt:** a fifth chat has the characters (`talk/14_CHARACTERS.md`, notes `talk/folk.md`): bodies, voices, and the giving of the wand itself (walk up, one press, no screen). **`UI/Customer`, `UI/Regard`, `UI/Closeup` and the counter part of `server/Customers` are theirs.** You build on their signal `Customers.given(player, actor, wand, match)`: what happens in the shop when that wand is tried, who comes, what they want. **So start with section 2, the first ten minutes,** and take the selling when they write that the signal is there.
Jamie, 30 Dec 18:03: "start focusing on bringing the game together."

The parts exist: making wands, customers, coins, upgrades, moving to a bigger shop, nights, a story. They do not yet feel like one game. **You make the day worth playing, and you join everything up.**

## 1. The day: selling
Customers are the other half of the wand making. Today it is mostly panels and prices. Make it a scene:
- People you want to meet: funny, awkward, in a hurry, lying about their budget. Somebody new most days, and regulars who remember you.
- **Handing over a wand is the moment.** They try it, and something happens in the shop that fits that wand. A rare one stops the room. A bad one goes wrong and makes you laugh.
- Something to do with your hands, easy to understand, quick, never the same all day. A rush now and then. Work for everybody when there are four of you.
- **New rule, 30 Dec 18:02: nobody designs a wand any more.** Luck decides what each becomes (`Shared/Luck`, people chat, coming), so your shelves hold what you were lucky enough to make. Selling is: who in this queue should get this one? What people ask for must fit that: simple wishes, always somebody who is happy with something plain, and a buzz when a rare wand is in the window.

## 2. One game
- **The first ten minutes**, from joining to the first coin, the first upgrade and the first night, without a page of text. Somebody of ten understands it, and wants the next thing.
- **Always one clear next goal** on the screen, and it is always close.
- Day, evening, night, morning run into each other. No dead waiting, no menu where a walk or a door would do.
- Growing is a party: the new cart, the first shop, each upgrade is seen and felt.
- One look and one voice for every screen that is yours: short, readable on a television and on a phone, nothing cut off.
- Play through the whole thing with the test robots (`core_play`, `home_boot`, `demo_boot`) and write down where it drags.

## Files
- **Yours:** `src/server/Customers`, `Visitors`, `Visits/*`, `Town`, `Game`, `Cast`, `Morning`, `Economy`, `Shared/Balance`, `Shared/Story/*` except `Jobs`, `client/Story`, `client/Hud`, `client/Tour`, `client/Visitors`, `UI/Customer, Title, Catalogue, Jobs, Journal, Newspaper, Certificate, Dialogue, Ready, Pause, Ending, Book, Hud things`. New files: begin with `day_` or `Day`.
- **Not yours:** wand making (`Crafting`, `CraftPlay`, `CraftTasks`, `CraftStage`, `Bench`, `Workroom`), the reveal and the luck board (helper, `talk/choose.md`), the nights (`talk/nights.md`: `Night`, `Missions`, `Combat`), people's bodies, lighting, maps of the shops, `UI/init`, `deploy/`. Need something? Write it in `talk/day.md`.

## How
1. One blunt page in `talk/day.md`: what a player does today, minute by minute, for the first two days, and what is dull. Then build. Do not wait for an answer.
2. In pieces, each finished: first the handing over and three kinds of customer, then the first ten minutes, then the rest. `READY <commit>` in `talk/day.md` after each. The people chat merges and publishes.
3. Branch `wandshop-day`, made from `wandshop-live`. Merge `wandshop-live` in before every READY. Tests `core_play`, `core_cases`, `home_boot`, `home_panels`, `demo_boot`, `story_smoke`, `away_evening` pass.
4. Look at pictures of your own work before you call it done. The standard is `shots/pm/THE_BAR.jpg`.
