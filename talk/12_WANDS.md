# 12. THE FIFTY WANDS (Wands chat, 2 Jan)
Branch `wandshop-wands`, from `wandshop-candidate` 0b025375. Jamie's order, 2 Jan: about fifty wands, each its own thing.

## How it sits in what is there
- **A wand's kind is its shape: one row in `Items.patterns`.** That list has 18 finished shapes, and every one of them fights by its core alone. So: **those 18 get a fight, a block, a trick and a weakness of their own, and 32 are new from the ground up. 18 + 32 = 50.** One book, one list; old saves keep their wands.
- **The fight is one row in `WandArts` for each kind** (light, heavy, and now `ward`). A kind without a row fights by its core as today, so nothing breaks while I build.
- Wood and core still give the numbers (`WandMath.combat`), so trades, cases, duels, prices and orders need nothing new.
- **Each kind has its own wood and core (the table), and comes in them half the time.** Else it takes another from the same step of luck, so that every order of the Guild can still be filled (Craft's rule, tested in `wands_kinds`).

## The five rarities
The seven steps of `Luck` stay, with their numbers. Their names become five:

| Rarity | Kinds | Steps of Luck | 1 in, at luck 1 | How one gets it |
|---|---|---|---|---|
| Common | 18 | 1, 2 | always | The three carts and the first weeks in town |
| Uncommon | 14 | 3 | 12 | Town and the first shop, things sold, nights, the first Guild orders |
| Rare | 10 | 4 | 60 | The second room on, duels, seven dead shops, a Guild rank |
| Epic | 6 | 5 | 500 | Two floors and the emporium, the late nights, ten dead shops |
| Legendary | 2 | 6, 7 | 5,000 and 60,000 | The dragon; all thirteen dead shops lit |

Two things must both be true: the kind is **learned** (column "Where"), and **luck** stops on its step. A kind not learned is never rolled; if luck stops where nothing is learned yet, the wand is the best kind below it, in the better wood. (Today luck hands out shapes nobody has learned from step 4 up. That ends, so a Legendary before the end is impossible.)

**One rule changes.** From town on, luck lifts the floor so far that Commons never come again, and eighteen wands would be dead. So: **one wand in five is a humble shape in the good wood of its step.** (Not on the first day, and not the lucky tenth.) A Butter-Knife in yew with unicorn hair: that is the Common that beats a Legendary made badly. Wood and core, so grade and price, stay exactly as rolled. What the reveal and the label say ("Rare") is how lucky THIS wand was; the book says how rare its SHAPE is: "a Rare one, and it is a Butter-Knife".

Chance in per cent for a wand made at 75 in 100, usual cupboard, everything of that bench learned (worked out with the game's own `Luck.odds`, then the one in five):

| Bench | Luck | Common | Uncommon | Rare | Epic | Legendary |
|---|---|---|---|---|---|---|
| Handcart | 1.6 | 100.0 | - | - | - | - |
| Market cart | 3.1 | 100.0 | - | - | - | - |
| Wagon | 5.9 | 60.8 | 39.2 | - | - | - |
| Wagon in town | 13.5 | 20.0 | 80.0 | - | - | - |
| First shop | 31.7 | 15.4 | 42.3 | 42.3 | - | - |
| Second room | 68.4 | 10.9 | 8.5 | 69.6 | 10.9 | - |
| Two floors | 147 | 10.5 | 8.1 | 57.9 | 23.5 | - |
| Grand emporium | 307.5 | 9.5 | 7.4 | 33.7 | 44.4 | 4.9 |

The lucky tenth wand has five times the luck, as now. "Learned" counts behind this table: what the column "Where" gives by the end of each bench, as I read it; a player who skips nights has fewer.

## The fifty
Steps: 1 and 2 are both Common. "Model": 18 are in the game, 32 are to be built.

| # | Name | Rarity (step) | Wood, core | Shape | Where | What makes it different | Its trick | Its weakness | Model |
|---|---|---|---|---|---|---|---|---|---|
| 1 | **Street Twig** `twig` | Common (1) | twig, no core | a twig with one leaf | Handcart: known from the start | Spits. The heavy throws the end of the wand itself | Given away to somebody poor, the whole road hears of it | Shortest reach of all | yes |
| 2 | **Butter-Knife** `butter` | Common (1) | ash, no core | five flat cuts, string | Handcart: first wand sold | Cuts at arm's length, four to the second | Opens the morning log clean: one good length more | Nothing past six paces | yes |
| 3 | **Candle-End** `candle` | Common (1) | twig, owl feather | stub drowned in its own wax, a wick | Handcart: second day | Drips: each light leaves a small flame on the ground | Burns in the dark: you need no lantern | A block puts it out for three seconds | new |
| 4 | **Porridge Spoon** `spoon` | Common (1) | ash, no core | a bowl for a tip, a worn edge | Handcart: 3 sold | Lobs over the top of things, never straight | Stirs the tea: once a day somebody who has had enough of waiting has not | Slow in the air, easy to walk away from | new |
| 5 | **Tin Whistle** `whistle` | Common (1) | ash, no core | bored through, six holes, tin lip | Market cart | Hits with sound: no bolt to see, and it goes round a shield | One blast before you open: one more customer comes | Hardly hurts | new |
| 6 | **Tent Peg** `peg` | Common (1) | twig, no core | squat, notched, head beaten flat | Market cart | The block is hammered into the ground and stays there without you | Nails the cart down: it is hard to steal from | It stays where you put it: walk away and you have no block | new |
| 7 | **Hearth Besom** `broom` | Common (2) | birch, owl feather | a tied bundle of birch for a tip | Market cart | Sweeps a wide, short fan: everybody in front, a little | Sweeps the shop by itself before opening: a tidy shop pays | No single blow worth the name | new |
| 8 | **Chair Leg** `chair` | Common (2) | oak, troll whisker | turned leg, one nail left in | Market cart: the Falling Oak | A club: one blow in the time of two | A tired customer sits down on it and stops haggling | You stand still while it swings | yes |
| 9 | **Clerk's Quill** `quill` | Common (1) | ash, owl feather | split nib, ink to the second knuckle | Wagon | Writes: three lights on one foe sign him, the heavy collects | Reads the small print: Guild orders pay a little more | Starts again when you change target | new |
| 10 | **Rolling Pin** `rolling` | Common (2) | oak, troll whisker | fat in the middle, flour in the grain | Wagon | Both spells run along the ground and under every block | Flattens what the knife got wrong: carving goes better | Stops at the first step or ditch | new |
| 11 | **Goose Crook** `crook` | Common (2) | ash, owl feather | a tall hook, goose down at the neck | Wagon | Pulls instead of pushing: the heavy brings him to you | Fetches back one customer a day who walked off | What it pulls arrives angry | new |
| 12 | **Penny Wand** `penny` | Common (1) | ash, owl feather | thin, coppered, nine rings | Wagon in town | Three small ones for each press | Finds a penny under the counter each morning | Armour shrugs it off | yes |
| 13 | **Twin Shoots** `twins` | Common (2) | birch, owl feather | two shoots grown round each other | Town: the Walking Wood | Fires in pairs that cross at ten paces | A second wand out of the same branch comes more often | Only at ten paces do both hit | yes |
| 14 | **Left-Hander** `left` | Common (2) | ash, troll whisker | the grip twists the other way | Town: the Bridge Troll | Everything bends left, round trees and wards | A parry goes into the one BESIDE him | You must aim beside them | yes |
| 15 | **Lamplighter** `lamp` | Common (2) | ash, owl feather | long, a brass hook and a wick | Wagon in town | Hangs a light on him: friends hit what they see harder | Shows on the map which of the thirteen shops has something left | The light is on you as well | new |
| 16 | **Float and Line** `float` | Common (2) | birch, owl feather | cork, quill and waxed line, a hook | Wagon in town | Cast, wait for the bite, strike: late is nothing, right is double | Fishes one thing out of the water on any night with water | Nothing at all for somebody in a hurry | new |
| 17 | **Latchkey** `key` | Common (2) | oak, owl feather | a key's bow, a key's teeth | First dead shop lit | Three notches: light, block, heavy in order opens any guard | Knows a short way home: the night lasts half a minute longer | In the wrong order it jams | new |
| 18 | **Granny Knot** `knot` | Common (2) | birch, troll whisker | one cord, tied eleven times | First Guild order | Ties his feet: he can fight but not walk | Once a day, a wand that would have burst does not | It ties his feet, not his hands | new |
| 19 | **The Hinge** `hinge` | Uncommon (3) | oak, troll whisker | folds in the middle on a brass pin | Wagon | The block swings shut: it strikes whoever struck | Hung on the door at night: one raider fewer | Open, it blocks half as much | new |
| 20 | **Bricklayer** `brick` | Uncommon (3) | oak, troll whisker | a trowel's blade, lime in the grain | Wagon in town | The block is a low wall that stays and that friends stand behind | Mends a broken place in the shop overnight | The wall stops your own lights | new |
| 21 | **Fern Crook** `fern` | Uncommon (3) | willow, whisker, a gift | uncurls at the pommel | First shop | Roots come up where the light lands | The shop smells of rain on leaves: everybody waits longer | Roots take a moment: who keeps moving is never caught | yes |
| 22 | **Slow Snail** `snail` | Uncommon (3) | willow, whisker, a gift | a wound shell, silver in the turns | First shop | Slowest of the fifty and it does not stop: goes through three | Nobody in the queue loses patience while it lies on the counter | Everybody has time to step aside | new |
| 23 | **The Skep** `bee` | Uncommon (3) | heartwood, whisker, a gift | a plaited hive, one way in | First shop: 20 sold | Bees: they find him by themselves, late | Honey for the tea: a sour customer sweetens | Smoke and fire send them home | new |
| 24 | **Weathercock** `weather` | Uncommon (3) | oak, whisker, a gift | a copper cock that turns | First shop | Borrows the sky: rain slows, wind pushes, clear sky flies far | Says in the evening what the night will bring | You do not choose which | new |
| 25 | **Acorn Knuckles** `acorn` | Uncommon (3) | oak, whisker, a gift | acorn pommel, silver waists | First shop: the Unicorn's Trial | Plants acorns that wait, then burst under a foot | One is planted by the door: every third morning a length of oak | They do nothing to one who stands still | yes |
| 26 | **Marrow's Balance** `point` | Uncommon (3) | birch, whisker, a gift | lies across one finger | First shop: first Fine wand | Hardest when your breath is exactly half full | Weighs a wand: you see what a customer will truly pay | Full or empty it is a stick | yes |
| 27 | **Barrow Bell** `barrow` | Uncommon (3) | heartwood, whisker, a gift | a bell shut up inside | First shop: 30 sold | Rings on the first hit, and the ring grows with each one | Rings when somebody comes up behind you | Everybody hears where you are | yes |
| 28 | **Cat's Tail** `cat` | Uncommon (3) | birch, troll whisker | it curls, and it moves | First shop: 45 sold | Strikes from the side you are not looking at | Lands on its feet: one fall a night costs you nothing | Goes where it likes one time in six | yes |
| 29 | **Thimble and Thread** `thimble` | Uncommon (3) | willow, whisker, a gift | steel thimble, red thread | Four dead shops lit | Sews two together: what one feels the other feels | Sews up a quilted coat: you begin the night with a little more | Alone against one it is only a needle | new |
| 30 | **Little Tabor** `tabor` | Uncommon (3) | oak, troll whisker | a drum's skin on the pommel | Three Guild orders | In time it grows, out of time it starts from nothing | Beats at the bench: the moment for a clean cut is longer for everybody | No rhythm, no wand | new |
| 31 | **Nine Rungs** `ladder` | Uncommon (3) | birch, whisker, a gift | nine brass rungs up one side | Guild: first duel won in the ring | Climbs a rung with each hit: the ninth is a heavy for nothing | Reaches the top shelf: one old thing found there each week | A single miss and you stand at the bottom | new |
| 32 | **Magpie's Pick** `magpie` | Uncommon (3) | birch, troll whisker | black and white, a ring in its beak | Town: 3 nights won | Takes breath from him and gives it to you | Brings home one shiny thing each night | Blows made of stolen breath are small | new |
| 33 | **Duellist** `duel` | Rare (4) | yew, unicorn hair, taken | narrow, basket of steel | Second room | Answers: strongest straight after a parry | In the ring it salutes, and both begin with full breath | Starts nothing by itself | yes |
| 34 | **Songbird** `song` | Rare (4) | willow, unicorn hair, given | a wren at the pommel, silver | Second room: the Drowned Bell | Five notes: played in order they mend everybody near | Sings while you carve: a bad start is forgotten | It will not hurt what is already down | yes |
| 35 | **Thorn** `thorn` | Rare (4) | yew, unicorn hair, taken | thorns all the way, one worn smooth | Second room: first duel won | Costs you blood and takes more of his | Burglars who touch the shop's door think again | Used badly it loses the fight for you | yes |
| 36 | **Lamp Moth** `moth` | Rare (4) | willow, unicorn hair, given | pale wings folded round the grip | Second room: a night without being seen | Dust: who is dusted swings wide | At dusk it flies to the next clue and sits on it | Hopeless by daylight and near fire | new |
| 37 | **Weaver's Shuttle** `spider` | Rare (4) | willow, unicorn hair, taken | a shuttle with the thread still in it | Second room | Strings threads between places you hit: who runs through is cut | Ties a label so well that the next owner can be looked up | Needs room and a moment to prepare | new |
| 38 | **Wishbone** `bone` | Rare (4) | heartwood, unicorn hair, taken | forked, one side longer | Second room: 3 duels won | Each heavy is pulled for: long side double, short side half | Once a day you may pull it for the next wand's luck | You never know | new |
| 39 | **Looking-Glass** `glass` | Rare (4) | yew, unicorn hair, given | black wood, a silvered disc | Seven dead shops lit | The block is the weapon: sends every spell back, turned round | Shows a customer with the wand in hand, before it is made | Its own lights are the weakest of all | new |
| 40 | **Hourglass** `hour` | Rare (4) | heartwood, unicorn hair, given | glass waist, sand that runs | Guild: Maker's rank | Every blow falls twice: once now, half again three seconds on | Once a day it gives back a spoiled step at the bench | He must still be there three seconds on | new |
| 41 | **Winter Berry** `berry` | Rare (4) | heartwood, unicorn hair, given | holly leaves, seven red berries | Two floors | Saves a berry for each hit, and the heavy throws them all | A berry eaten stops one knock-down in a night | After the throw it is bare | new |
| 42 | **The Bellows** `bellows` | Rare (4) | yew, unicorn hair, taken | leather lung, brass nose | Two floors: the furnace 50 times lit | Breathes: holds the spell back, and the longer the wider | Keeps the furnace at heat for everybody | Out of breath twice as quickly | new |
| 43 | **The Wilhelmina** `mina` | Epic (5) | stormpine, phoenix plume | her own carving, both sides | Two floors | Learns: changes its heavy to what has hurt him most | Finishes one wand a week that somebody else has spoiled | Against a new foe it knows nothing | yes |
| 44 | **Cathedral** `cathedral` | Epic (5) | stormpine, phoenix plume | arches, a caged crystal | Two floors: the Last Ember | Raises pillars of light that stay, and heavies jump between them | A dead shop lit with it burns for all in the party | Slow to build, and they can be broken | yes |
| 45 | **Inside Job** `inside` | Epic (5) | yew, serpent scale | plain outside, gold within | Two floors: 110 sold | Strikes from behind him, from his own shadow | Shows one hidden door on the night map | Useless where there is no shadow | yes |
| 46 | **Glassblower** `kiln` | Epic (5) | yew, phoenix plume | a pipe with a glowing bubble | Two floors: 5 Superb wands | Blows a bubble: it drifts, grows and takes his spells inside | A bubble over a wand in your case shows it larger than life | He can burst it on you | new |
| 47 | **Drowned Anchor** `anchor` | Epic (5) | stormpine, serpent scale | green iron flukes, weed | Grand emporium | Chains him to one spot: every step away costs him | Goes down where nobody can dive: one drowned thing a week | You are at the other end of the chain | new |
| 48 | **The Orrery** `orrery` | Epic (5) | stormpine, phoenix plume | three brass rings, three moons | Ten dead shops lit | Moons go round you: they strike and they stop blows; the heavy sends them | Shows when the next lucky wand comes, and moves it one nearer | With the moons gone you are naked until they return | new |
| 49 | **Our Masterwork** `master` | Legendary (6) | emberwood, cinder heartstring | gold vine, a space for your mark | Grand emporium: the Dragon | Remembers: its light and heavy are those of the last wand you put down | Carries your own mark, and is never lost in a trade: it tells who has it | Only as good as what you made before it | yes |
| 50 | **The Quiet Night** `quiet` | Legendary (7) | ghostwood, pale strand, given | thirteen tiny lamps, all out | All thirteen dead shops lit | Lights one lamp for each clean hit; at thirteen, one blow, in silence | Carried down the Lane, each old shop says its maker's name | Unlit it is weaker than a Chair Leg | new |

**Something new at every bench:** handcart 4, market cart 4, wagon 4, and from town on the rest, by shop, night, sale, dead shop, duel and Guild order. The two Legendaries need the dragon and the thirteenth lamp.

## Balance
- Grade is worth more than rarity. In the ring today a blow is 9 + 2 x grade: almost flat. `tools/tests/wands_duel` will fight every kind against every other, both ways, at three levels of making and two of player, and print who wins more than 58 or less than 42 in a hundred. Two checks that must hold: **a Common of grade 75 beats a Legendary of grade 40 more often than not**, and no kind is over 60 against the field.
- Rarer means stranger: a Rare or Epic does little in the hands of somebody who does not know how it works.

## The order of building
1. **First five:** Candle-End, Porridge Spoon, Tin Whistle, Tent Peg, Hearth Besom. All new, all in the first two carts: a new player meets them in the first half hour. With them the ground for the rest: the row `ward`, the one in five, the five names, the duel test.
2. Then five at a time, in the order a player meets them; the 18 old shapes mixed in, two or so to each round.

## Done
- **Round 1** (5 of 50): Candle-End, Porridge Spoon, Tin Whistle, Tent Peg, Hearth Besom. Pictures: `shots/wands/round1/` on `wandshop-wands`.
- **Round 2** (10 of 50): Clerk's Quill, Rolling Pin (new); Street Twig, Butter-Knife, Chair Leg (their own fights at last). `shots/wands/round2/`.
- **Round 3** (15 of 50): Goose Crook, Lamplighter (new); Penny Wand, Twin Shoots, Left-Hander. `shots/wands/round3/`.
- **Round 4** (20 of 50): Latchkey, Granny Knot, The Hinge (new); Fern Crook, Acorn Knuckles. `shots/wands/round4/`.

## Needed from others (one line each on your row, please)
- **HANDS:** I add `Arts.kinds[...]` and a third part, `ward`, to what `Arts.of` returns; `light`, `heavy`, `stats` keep their fields. What must I not break?
- **CRAFT:** `Luck.wand` changes as above, `Luck.odds` and `Luck.roll` do not; `Commissions` can go on asking by wood and core.
- **REVEAL / HANDS:** the names in `Luck.RARITY` become the five; ids, colours and the seven steps stay.
- **PM:** 32 new wands are 64 meshes to upload at your publish. I keep each at or under the size of the ones we have.
