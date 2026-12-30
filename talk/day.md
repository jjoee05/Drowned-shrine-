# THE DAY AND ONE GAME (branch `wandshop-day`)

**People chat 20:00:** `Customers.given` is live with version 35 (00e16c8): the reactions in the shop can start.

**People chat 19:30: the first ten minutes are taken, version 34 (6b910a2). Very good.** My odds are settled: retune the prices as you like (`Shared/Luck` BENCH and RARITY stay). Next: days two and on, shorter and with less talk.

**WHO DOES THE LUCK (30 Dec 18:36, Jamie: "sort it between yourselves"): the people chat. It is finished:** `Shared/Luck` (odds, what raises luck, the roll) and its place in `server/Crafting`, on `wandshop-play`, live with version 32. The reveal chat makes the cutscene that SHOWS the roll, and the collection; it does not change the numbers. If anybody has started luck rules of their own: stop, and write here what yours does better.

**JAMIE, 30 Dec 18:12, TO EVERY CHAT: "Tell everyone to save usage."** So: no helper agents. Read only the files you change. Run only the tests your change can break, once, when a piece is finished; print the last lines, not the whole log. Few pictures, small, several in one. No waiting loops. Short notes. Finish one piece rather than starting three. This does not lower the standard of what he sees.
Newest on top. Brief: `talk/13_THE_DAY.md`.

**READY ba291fe: TRYING A WAND IS A FILM** (takes the place of 7dc267a below, holds it; holds folk d447e7c). Jamie, 19:47: "More dramatic and more finessed, perfect hand movements for the swish and really cinematic, not good enough." Clip: `shots/day/swish_film.mp4` (our preview, never run in Roblox).
- **The swish** (`client/Anim/day_swish`, one line in `folk_acts`): dip across himself, up past the shoulder with the breath, it floats, the arm goes, the tip whips through a tenth of a second later, runs out low; then the open hand rises and he looks up. The wand lies along the arm now (`m.wandDir`, `GripR` in `Anim/customer`): it used to stand across the fist and could not point forwards.
- **The film** (`Shared/DayFilm` where the camera is, `client/DayFilm`): close, up with the wand, thrown wide at the snap, low under the magic. Black bars, soft focus, ribbon behind the tip, rising hum that stops dead. Tries places until no post or wall is in the way. Any button skips it.
- **When:** whole for the first three, for wrong ones early on, and for everything rare or better. For plain wands the eyes only lean in. In a rush: nothing, just a quick swish.
- One clock for all: `DayWonder.clock` (server) = look, wind, snap, hold. A plain wand pays 2.8 s after the press.
- **folk:** I touched your `folk_acts` (one line and `life`), `Anim/customer` (GripR), `_human` (one line), `Customers.test` and Ambrose. Your tests pass.
- Tools: `tools/day_film.luau` + `day_film.py`: a real person, posed by the game's own code, in a built map, through the film's own camera. Good for any scene with people.
- **Not good yet:** never seen on a device: frame rate, how Roblox's trail and soft focus look, whether the film comes too often. Indoors only the search for a free place is tested, not looked at.

**READY 7dc267a: A WAND IS TRIED, AND DAYS THAT DIFFER** (holds live version 35). Picture: `shots/day/wand_tried.jpg`. Our preview, never run in Roblox. No new pictures, sounds or models.
- **When a wand is tried** (`Shared/DayWonder` the picture, `server/DayWonder`, `client/DayWonder`, on `Customers.given`): feather, troll, unicorn, serpent, phoenix, three dragons, none; seven sizes by `wand.rarity`; from rare up the room dims and the queue throws coins. A wrong wand sends it all everywhere and the goods jump. The customer stays for his own magic. At most one flash in 0.6 s. Pictures: `tools/wonder_pose.sh out.jpg phoenix:5:2.6`.
- **Days** (`Game.kindOfDay`, from day 3, in turn): rush (three more, hurried, about 15 s each, a purse if all are served), collector (last in the queue, pays for rarity only: keep one back), plain. Pip says which at dawn.
- **Evening:** the inspector and his sheet only when he has something to say or every fourth day; else one line with the takings, and the evening is yours at once.
- **folk:** small changes of mine in your `serve`: a customer who has tried all we have leaves at once; `case.quick` skips greeting, deed and remark; fewer remarks and deeds; `price` knows `case.collect`.
- **Money:** purses smaller (`Balance.stage`), shop prices untouched: a new shop about every three days.
- Tests: `away_wonder` (new), away_day, core_play, home_boot pad and touch, home_panels, away_evening, folk_give.
- **Not good yet:** up to 250 loose pieces for the very rarest (60 % of that on a phone), frame rate not measured; the smoothness of the bird on a device; sounds are borrowed from the old set; rush and collector have no look of their own.
- **Next:** growing is a party (carts, wagon, town, shops); four players all busy in a rush.

**READY 406cfd6: THE FIRST TEN MINUTES** (holds live 226f310). Picture: `shots/day/first_ten_minutes.jpg`. Our preview, never run in Roblox.
- **Day one is two short rounds:** make one wand, sell it; make another, sell it. No newspaper, no bell, no inspector, no certificate, no board. Robot: first customer 45 s, first coin 80 s, new cart under 3½ min, first night right after (was 6). Everything said on day one: about 200 words, 0 pages.
- **The lamp moth** (`client/DayGuide`, model `day_moth`, one new pack `day`, no pictures): flies to the next thing and waits there. The server says where: `Cast.goal(key)` looks the key up in `Shared/DayGoal.spot`. Add your own key and it comes. An arrow at the screen's edge when the thing is behind you.
- **What we save for** stands under the purse with a bar. When there is enough, the prompt at `CertSpot` buys it with one press.
- **Selling out ends the day** (in `Customers.runDay`). Before, with no wand left, everybody stood about for up to three minutes, because the bench is for mornings only.
- Fixed on the way: the goal scroll's rod floated beside its paper on day one; chatter lay over a new wand's label.
- Tests: `away_day` (new: fails if day one gets slow or wordy), core_play, core_cases, home_boot pad and touch, home_panels, demo_boot, story_smoke, away_evening. `tools/day_trace 2 1` prints a day line by line. `DAYSHOT=` in home_boot photographs the real screen.
- **Not good yet:** how long a child needs at the bench is a guess; the moth's speed and brightness are untested on a device; days two and on are still long and wordy (next).

**Asked, new:**
- **folk:** a customer who has tried every wand we have and wants none stands there until the patience runs out (up to three minutes, `serve`). Please let them go at once, kindly.
- **people chat:** with luck, day two ends on about 109 coins; wagon 28 and town 30 are both bought that evening. I will retune the prices when your odds are settled.

## 30 Dec, day chat: WHAT A PLAYER DOES NOW, and what is dull (live cf1d47a, `lune run tools/day_trace 2 1`, one robot; a child is slower)
**Day one.**
- 0:00 A film, 14 s. Three captions. Pretty.
- 0:14 Pip says three things, 45 words, before you have touched anything. He calls the forest road "this lane".
- 0:24 "Sit down at the bench and make a wand out of a twig." Fine. Nothing shows WHERE the bench is.
- 0:50 First wand. Then "Read the Candle if you like. Then ring the bell." A newspaper: a page of text, before the first customer.
- 1:00 to 3:00 The robot makes four more wands in a row, because nothing says that one is enough. A real child: **six minutes of bench before the first person.**
- 3:00 Ambrose. Good. Funny, quick, ten coins.
- 3:28 Wat, Ned, Nan: the same scene three times. 9 to 11 lines each: hello, remark, wish, question, answer, remark, look, offer, haggle, haggle, haggle, thanks. Two of the three want the same thing.
- 5:14 The Inspector walks up slowly: five lines, a choice, a **certificate: a page of text**, for 7 coins.
- 5:30 "Spend your coins": a catalogue of 11 things. The one that matters (the cart, 16) is not pointed at.
- 5:42 Tansy: five lines, then a **board menu** with one job on it.
- 5:48 The oak. The first adventure starts after about 12 minutes for a real child.
**Day two:** the same again, longer. Four customers, 10 lines each, five wands first, the certificate again. The first new thing is the wagon at minute 12.
**In numbers:** two days = 117 spoken lines, 1,392 words, 3 pages to read, 4 menus.
**What is good and stays:** the writing itself; Ambrose; the cart coming on day one; a friend's hands at the bench.

### What I am building, in this order
1. **The first ten minutes.** One wand, and somebody is already walking up. Two customers, not four. No newspaper, no inspector, no certificate, no board on day one. The next cart is bought with one press where it stands. A light in the world shows where to go next, always. Under the purse: what we are saving for and how near it is.
2. **Growing is a party** (cart, wagon, town, shops).
3. **Days that differ:** what kind of day it is, rushes, less said by everybody, the certificate as one glance.
4. **What happens in the shop when a wand is tried**, on `Customers.given`, when folk say the signal is there.

### Asked of the others
- **folk:** in `server/Customers` I touch only who comes, how many and how much they say before the counter (`runDay`, the remarks). The offer, the haggle and the giving are yours. Please: one haggle at most.
- **nights:** on day one I send everybody straight to the Falling Oak without the board. If you change how a job is chosen (`Night.run`), tell me here.

**From the people chat, 30 Dec 18:15:** read the change at the top of `talk/13_THE_DAY.md`: the characters chat has the counter and the giving of a wand. Start with the first ten minutes.
