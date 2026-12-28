# The Crooked Wand — design (binding)
A 1–4 player online co-op Roblox game (Xbox Series X/S first; phone/iPad also playable). First person. You start with a
stool in the street selling awful twigs and end with a grand five-storey-feeling wand emporium. Cosy, funny, storybook-Dickens
by day; genuinely unsettling at night. Everything is original: NO Harry Potter names, places, spells, characters or logos.
Audience 13+: menace yes, gore no. British spelling and humour.

## World and story
Town: **Crookwick**, on **Lantern Lane**. Fifteen years ago every wandmaker in town vanished in one night ("the Quiet Night").
Wands have been rubbish since. The players are apprentices who own a stool, a knife and a bag of twigs.
- **Ambrose Wick** — first customer, bearded, wide crumpled hat, green cloak, crystal-topped staff (the look the client LOVES; keep it).
  Bumbling, warm, buys your worst wand on day 1 and treasures it. Truth: he was Crookwick's last great wandmaker. He once sold a
  wand to a polite stranger without asking enough questions. That sale caused the Quiet Night. He has never made a wand since.
- **Inspector Vesper Hollow** — the Guild's man. Thin, immaculate, grey, very courteous, lovely handwriting. Every evening he signs
  your **certificate** and pays you. THE TWIST: the Guild has not existed for fifteen years. Hollow is the stranger. He pays you to
  get good, because he needs seven masterwork cores for the **Unmaking Wand**, which silences every other wand. His signature
  (a V with a long hooked tail) is hidden in forged papers from Chapter 2 on; sharp players can work it out.
- **Constable Marigold Brack** — runs the watch ("call the guards"). Huge, cheerful, terrifying to criminals.
- **Pip Sorrel** — newspaper girl who sells *The Crookwick Candle*; morning paper = hints about the day's threats. Hears everything.
- **Mother Tansy** — runs the night job board and the map; swamp-witch energy, zero patience.
- **Grumbold** — the bridge troll. Lonely. Loves riddles and jam.
- Dark wizards in the queue are the **Hushed**, Hollow's followers.
### Chapters (one per shop stage)
1 *The Stool*: Ambrose buys the first wand. Hollow's first certificate. Falling Oak.
2 *The Cart*: first Hushed customers; a wand you sold comes back in the wrong hands. Walking Wood, Bridge Troll.
3 *A Door of Our Own*: Ambrose recognises the boarded-up shop: it was his. He gives you the key. Unicorn's Trial.
4 *The Proper Shop*: the Hushed raid; Brack finds a list of cores in Hollow's hand. Drowned Bell.
5 *Two Floors*: Ambrose confesses. The certificates and the forged papers match. Last Ember.
6 *The Emporium*: the dragon, the seventh core. Next day Inspector Hollow comes in person — as a customer. Everything the players
  learned about spotting the Hushed is used on him. Refusing him starts the **Finale**: a siege and duel inside the emporium at night.
  Creatures you treated kindly (unicorn, troll, phoenix) come to help; ones you wronged do not. Ambrose casts with the day-1 twig.
  Ending: the vanished wandmakers' names light up on the sign. Endless mode afterwards.

## Loop
**Dawn** (workshop: craft wands; read the paper; ring the bell to open) → **Day** (serve customers, spot the Hushed) → **Closing**
(certificate, pay, catalogue of upgrades) → **Night** (pick a job at Mother Tansy's board; go; come back) → Dawn.
A full cycle is about 12–15 minutes. No bankruptcy, no save loss. Everything works solo and scales to 4.

## Shop stages
| # | Name | Cost | Customers/day | Unlocks |
|1|Stool in the street|0|4|look + talk checks|
|2|Market cart|60|5|papers check|
|3|Tiny shop|260|5|door, counter, back-room workshop, revealing lens|
|4|Proper wandshop|750|6|window, vault, truth candle, records book|
|5|Two floors|1700|7|staircase, big workshop, fitting room, silver bell, assistant (makes basic wands)|
|6|Grand emporium|3600|8|balconies, spiral stair, moving ladders, thousands of boxes, dragon skeleton|

## Wands
Pattern + wood + core + rune → affinities (care, power, precision, luck, nature, mischief), temper (−1 gentle … +1 wild), grade 0–100:
Dud <20, Poor <40, Decent <60, Fine <78, Superb <92, Masterpiece. 18 **patterns** (the shape, its length and grip) are learned as recipes, never bought, and need a wood strong enough; any pattern goes with any such wood. Ten at launch, eight more as their models are finished. List and unlocks: `Items.patterns`, docs/drafts/CRAFTING.md. Customers ask in story terms ("something gentle, for healing").
Selling: ask → choose wand → test flick (bad match = comic disaster) → haggle (3 beats) → sold.
**Crafting ≈ 40 s, 4 skill steps**: CARVE (lathe pressure follows grain; too hard cracks) → CORE (thread it in while it fights; each core has its own
behaviour) → BIND (trace the rune before the glow fades) → FLICK (timing; reveals grade). Woods/cores change the behaviour of steps.
Co-op masterpieces: up to 4 players each take a step/role at once for a bonus.
How a core was won matters: *given* cores are loyal/gentle, *taken* cores are stronger, wilder and tempting — the Hushed pay triple.

## The Hushed (anomaly system)
Every customer has a cover story, papers, looks. A Hushed customer has 2–4 **agreeing clues** over different channels; an innocent has 0–1 odd
tells (a red herring). ONE CLUE IS NEVER PROOF. Channels: look, talk, papers, lens, candle, bell, wandtest, records. Some clues are **private**
to one player so they must talk. Clue pools are shuffled and grow with chapter. Outcomes: sell / politely refuse / quietly call the guards.
- Sold to Hushed: pays well now; later a raid, robbery or curse, and an enemy at night uses that very wand.
- Refused/guards on Hushed: reputation, bounty (guards), certificate credit. Guards on an innocent: reputation loss + apology scene.
- Refused innocent: small reputation loss.

## Night jobs
Job types: **Forage** (safe; basics), **Commission** (specific wand order due soon), **Legend hunt** (the missions below). Bag of 4 slots.
Leave any time at the lantern; dawn is a timer (6 min; dragon 10). Knocked-out friends can be revived; haul halves only if all are down.
1 **The Falling Oak** — read the grain, notch, saw in rhythm, steer the fall between markers; wrong fall wakes the bark-wights in the trunk.
2 **The Walking Wood** — trees move when nobody looks at them. Follow the one with the glowing seam through fog to its heartwood.
3 **The Bridge Troll** — Grumbold blocks the bridge: riddles, trade jam, sneak a whisker, or cut the ropes. Each way has a consequence.
4 **The Unicorn's Trial** — it mirrors you: run and it bolts, draw a wand and it is gone. Protect it from poachers without frightening it.
5 **The Drowned Bell** — flooded church; ring bells to lure the serpent; every ring also tells it where you are; trap it with the gates.
6 **The Last Ember** — carry a dying phoenix's ember up a storm cliff, sheltering it from gusts; rebirth at the top.
7 **The Dragon** — a hunt across up to three nights: track, study (element + old wound), prepare the counter-wand, fight (ground its wings, break the
  scale over the wound, climb on). Three types: Cinder (fire), Tempest (storm), Pale (old, blind, hunts by sound). End choice: take the heartstring or
  accept a strand freely given.
Combat: you fight with wands you made. Cast (RT), charged cast (hold RT), ward (LT), dodge (B). Stats come from the wand.
## Certificate
Wax-sealed parchment: takings, costs, best wand, happiest customer, Hushed caught/missed, innocents accused, individual awards ("Most Wands Exploded"),
grade from "Troll-brained" to "Legendary", pay, Hollow's signature and one unnervingly personal handwritten remark.
