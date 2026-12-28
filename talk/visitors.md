# VISITORS: customers who are an event, not a puzzle

*Cast chat, 28 Dec. Jamie, 18:55: "There should still be random customers sometimes to make it interesting who do things and you might have to do things as well, for example a dark wizard who you have to duel, if you do that make it really good. I want you to surprise me with really cool realistic amazing things too."*

**What makes one:** it starts with the *place* changing (light, water, sound), before anybody speaks. You have to do something back, all of you at once. Under two minutes. It can be lost, and losing leaves a story, never a dead end. The next day people talk about it.
**How often (since 21:52, Jamie wants more):** small ones from day 2, the duel from day 3, about every second or third day, in the second half of the day, never two in three days, never the same one twice in a row (`server/Visitors.plan`).
**To add one:** a file in `src/server/Visits/` with `run(q, visit)`, its name in `LIST`. The fight kit, the darkness, the lanterns and the wave of lamps are there to be used again.

| | Who | What happens to the place | What you do | State |
|---|---|---|---|---|
| 1 | **The duel.** Isidor Crake, who puts out lights | Every lamp down the road goes out, one after another, towards you. The queue puts its lanterns down and backs off | Pay him, or fight: he bows, counts to three and draws on two; bolts by lamplight; then total dark, where he can only be hurt near a lantern you have lit with a spell; then two spells locked, and each yard you win back is one more lamp alight down the street | **BUILT** |
| 2 | **The white stag** | Fog comes in low over the puddles. Everything goes quiet. It walks out of the trees and up to your light | Everybody lowers their light and stands still. Move, and it is gone. Stand, and it leaves an antler on the counter: a wood nobody sells | next |
| 3 | **Barnaby's coach** | You hear it before you see it: four horses, no driver, sparks off the brake, straight down the road at the cart | Two lanterns swung in time to bring it to a stop; passengers climb out and buy whatever is on the counter | next |
| 4 | **The moths** | Ten thousand of them come to the only light for miles. The road goes dark because they are ON the lantern | One carries the lantern slowly away down the road, the others keep the stock covered; the moths leave silver dust on it | idea |
| 5 | **The lamps with nobody under them** | Thirteen lights walk down the road in a line at head height. No feet, no sound. Their reflections in the puddles have people in them | Step off the road, and hold yours up as they pass. The last one stops, and wants its flame lit from yours | idea |
| 6 | **The wand that came home** | Something taps on the counter. It is one you sold, by itself, wet through, and it is frightened | Follow it into the trees, to whoever dropped it | idea |

**Crake, for whoever draws him (inside):** tall, narrow, fifty-odd, dressed to be looked at in the dark: black wool, black gloves, one good button; a wide hat that hides his eyes until he bows. Nothing of him shines. Tidy, tired, very polite. Actor attribute `Who = "crake"`.

## The small ones (built, 28 Dec 22:36): `src/server/Visits/small.luau`
| Who | What you do |
|---|---|
| **Rafe**, eighteen, wants a practice duel | Fight him, teach him, or send him home |
| **Granny**, who only wants to know whether it still works | Stand well back, or say no |
| **The thief** | He has one off the counter and runs for the trees. Stop him |
| **Wisps** | They come for the lantern. Swat them or lose the light |
| **Bark wights** | Two of them, out of the wood, for the wands |
| **A unicorn** | Stand still. It comes to the light and leaves something |
| **A troll** | Wants to buy the lot, or jam |
