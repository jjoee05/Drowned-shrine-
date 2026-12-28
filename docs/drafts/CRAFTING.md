# Making a wand (approved by Jamie, 28 Dec 06:17: four choices, new prices, ten shapes first)
**Built (rules only):** patterns, costs, unlocks, saves, prices, customers' wishes (`Items.patterns`, `server/Patterns`, `PAYLOADS.md`). **Not built:** everything you see and feel in section 2, the pattern wall, the wrong-hands table in section 5, the usual, the lamp holder.
Until the other eight shapes have models they cannot be learned, so at launch new shapes are sparse late on: in five robot games the longest wait was 9 to 14 days (it is 5 with all eighteen).
Numbers: `tools/tests/away_craftdraft.luau` (patterns), `tools/tests/away_craftmoney.luau` (money). "Exists" means it is in the repo. Nothing has run in Roblox.

## 1. The idea in five lines
- This is a game about spotting the Hushed. Making a wand teaches your hands how it should behave, so you notice when it does not (section 5).
- You choose **pattern, wood, core, rune**. Pattern = the shape you carve. Wood = how it cuts. Core = how it fights. Rune = what it is for.
- Patterns are **recipes you find**, 18 of them, never bought. Any pattern goes with any wood strong enough to hold it.
- Thirteen patterns belonged to the thirteen wandmakers who vanished on the Quiet Night (`Names.vanished`). Learning one brings a name back.
- Four steps, 26 to 42 seconds of handwork, same four games as today. The skill maths in the four Sims stays.

## 2. What the hands do
Two hands are always in the picture. The wood only changes where a tool touches it. The mark of every slip stays on the finished wand.
Vibration exists (`Feel/Haptics`). A phone has none worth using, so everything it tells you is also in the picture and the sound.

**Choosing (about 5 s).** You lift the pattern off its peg: a flat board, edges dark from other people's thumbs, the maker's mark burnt into the back. You lay it on the blank and rub chalk round it. When you take it away, the outline is left on the wood. That chalk is the line you carve.
- *Feel:* two soft ticks as the board finds the edge of the blank. *See:* chalk dust hanging in the lamp light. *Hear:* board on wood, the dry drag of chalk.
- A wood too weak for the pattern is not greyed out: you flex it over the board, it creaks, and the note says "Needs oak or better".

**1. CARVE (7 to 15 s).** Left hand turns the work, right hand leans on the blade. In the first shop you sit on the shaving horse with a knife. The lathe arrives later and stands beside it.
- *Feel:* resistance. A light cut is a thin steady buzz. Too deep and it grows coarse, and the blade starts to drag behind your thumb. A knot is one hard knock. A crack is a snap, then nothing at all: the nothing is the frightening part.
- *See:* the shaving. Right pressure gives one long curl that rolls over your knuckles. Too light gives dust, too deep gives chips. You can play this step by watching the shaving and never look at a meter. Fresh wood is paler than old wood, so your progress is a pale shape coming out of a dark stick.
- *Hear:* a good cut hisses and its pitch climbs as the wood gets thinner. Strain is a creak that comes before the crack, every time, early enough to save it.
- *Settle:* thumb along the length, one breath, dust blown away.
- *From the pattern:* the chalk line is the pattern's true outline, with 1 to 6 turns in it. Today the line is random waves (`CarveSim` swells); the shape you carve is not the shape you get. That is the biggest single gain in this draft.

**2. CORE (about 9 s, assumed).** You bore the blank, tip it to the lamp and look down a bright round hole. Then you feed the core in, and it does not want to go.
- *Feel:* its pull through your fingers, a different rhythm for each core. Just before it surges it goes still. Learn the stillness and you can catch it. *See:* its own light sliding down the walls, and the outside of the wood glowing faintly at the depth it has reached. *Hear:* you hear it inside the wood, muffled, then clearer as it nears the tip.
- *Settle:* a plug of wax, a thumb on it, and the wood gives one small kick. It is alive now, and you hold it differently: both hands.

**3. BIND (length depends on the rune).** Exists as the furnace (`ForgeBind`, `ForgeView`): pump, brand, molten brass runs into the rune.
- *Feel:* the bellows push back harder as the fire grows. On the wood, the iron sticks a little if you stop. *See:* the line goes black, then brown at the edge; smoke leans away from your breath. *Hear:* the hiss drops when you move too fast and the burn is shallow. *Settle:* quench, steam, and the brass goes from orange to gold.

**4. FLICK (3 to 7 s).** You stand, step back, and hold it out. The room's noise drops away.
- *Feel:* the wand's own beat in your grip, stronger with every good flick. *See:* the lamp flame leans toward the tip on each beat; tools on the rack begin to swing in time. *Hear:* one note joins per good flick, so a perfect run ends on a full chord and a poor one sounds like a dropped drawer.
- *Reveal:* one second of nothing. Then the wand answers in its core's own way (`WandPower`, exists). Only then the grade, spoken by the label you tie on: name, maker, "Fine".
- *Failure:* soot, silence, and one leaf coming down. Keep it funny.

### The ten woods (the trick of each one exists in `CarveSim`)
| wood | the hands feel | you see | you hear |
|---|---|---|---|
| `twig` | It wobbles in your grip. Almost no weight. | Bark comes off in wet strips; one leaf refuses to leave. | Little snaps, like walking in a hedge. |
| `ash` | Even and honest, the same all the way along. | Long cream curls, straight dark grain. | A clean hiss. This is what "right" sounds like. |
| `oak` | Heavy. It moves late, so you lean early. Hard knock on every knot. | Short thick chips; silver flecks turn up in the grain. | A low growl, then a thud. |
| `birch` | Slippery, then suddenly soft under white bark. | Bark lifts like paper with a torn edge. | Paper tearing, a warning before it happens. |
| `willow` | It bends away from the blade. You follow it. | Wet pale wood; the whole length bows and comes back. | A long sigh under the cut. |
| `heartwood` | Warm. A slow pulse that is not yours. | Knots drift under the surface until you look at them. | Something like a footstep, inside. |
| `yew` | Fine at first, then it holds the strain and will not let go. | Orange heart against white edge, in one line. | A creak that goes on after you stop. |
| `stormpine` | Hair-prickle buzz, then a jolt. | Blue light runs along the grain a moment before each jolt. | A hum climbing, then a crack. |
| `emberwood` | Heat coming up through the tool. The turning surges. | Sparks in the cut; the edge of each shaving glows and dies. | Coals ticking, breath of a fire. |
| `ghostwood` | Nearly nothing: cold, and lighter than it looks. | The chalk fades as it reaches you. Shavings vanish before they land. | Your own breathing. The cut itself is silent. |

### The cores (each one's mood exists in `CoreSim`; its beat in `FlickSim`)
A gift (whisker or dragon strand given freely) has the same habits at about three quarters of the force, and its light is warmer.
| core | the hands feel | you see | you hear |
|---|---|---|---|
| `none` | String going down a hole. That is all it is. | Dust. Your own eye, reflected. | A small, sad scrape. |
| `feather` | So light that your breath moves it. | Barbs folding and opening against the walls. | A hush, and a gust that takes it. |
| `whisker` | Wire with a grudge. Pulls one way, thinks, pulls the other. | It bends into a hook and straightens by itself. | A twang, and a grumble far below. |
| `unicorn_given` | It copies you. Be gentle and it goes in on its own. | White light with no flicker at all. | One glass note, held. |
| `unicorn_taken` | A flinch. Then it bolts. | White light with a red edge at the cut end. | The same glass note, slightly wrong. |
| `serpent` | Wet, strong, winding round and then back the other way. | Water beading on the walls; green light bent as if through a wave. | Drips, and a whisper that counts. |
| `phoenix` | It breathes, and each breath pushes at the walls. | Gold brightening and dimming; the wood shows red from outside. | A kettle that has nearly decided. |
| `dragon_cinder` | It lowers its weight, waits, and charges your thumb. | The bore goes orange; the wax plug softens. | A roar from very far away. |
| `dragon_tempest` | Here, then there, with nothing in between. | Afterimages: two cores, one of them a lie. | Thunder that arrives after the jump. |
| `dragon_pale` | Dead still while you are still. It goes for whatever moves. | Darkness. A pale shape when it strikes. | Listening. You can hear it listening. |

## 3. Pattern, wood and core: who decides what
Today `Items.wandModel` gives each wood one shape, so ten woods are ten wands for ever and oak is always a chair leg.
| | decides | does not decide |
|---|---|---|
| **Pattern** | outline and chalk line, length, grip and fittings, a small lean (about a third of a rune), a small lift to the best grade (0 to +6) | how it cuts, how it fights |
| **Wood** | how carving behaves, colour and grain, over half of the quality | shape |
| **Core** | the CORE fight, the flick rhythm, the light, the magic when tested | shape |
| **Rune** | the strongest push toward what the customer wants | quality |

- **Pattern replaces two of today's menus: handle and length.** Each pattern has its natural length and its own grip. Six choices would be a form to fill in; four is a recipe. Fittings still use brass, resin, rope and moonwater, so those keep their use.
- **Rows and the wood that holds them:** sticks (anything) · trade (ash or better) · country (oak) · fine (willow) · high (yew) · masterwork (stormpine). So a grand shape still means a good wand: a fine shape is never worse than Decent in average hands.
- **Old saves:** a wand with no pattern keeps the shape its wood had. All ten old shapes are in the list. `handle` on old wands stays valid.

## 4. The eighteen patterns
**New art** marks the eight shapes that do not exist. The other ten exist, each with a close-up version.
| # | name | row | one line | how you learn it | leans to |
|---|---|---|---|---|---|
| 1 | Street Twig | sticks | It fell off a tree. You have improved it slightly. | the start | nature |
| 2 | Butter-Knife | sticks | Five flat sides, none of them on speaking terms. | sell your first wand | luck |
| 3 | Chair Leg | trade | Was holding up an uncle until Tuesday. Corbin Ashlar kept the change. | night job: the Falling Oak | power |
| 4 | Penny Wand (new art) | trade | Isolde Farthing's. A penny each, and worth two. | the market cart | care, precision |
| 5 | Twin Shoots | trade | Jethro Sallow's. There was only ever one Sallow. | night job: the Walking Wood | luck, nature |
| 6 | Left-Hander (new art) | trade | Marcus Thole's. The grip twists the other way and so does the magic. | night job: the Bridge Troll, who has been using it as a toothpick | mischief |
| 7 | Fern Crook | country | Annis Greenhalgh's. Uncurls a little in spring. | the tiny shop: it is behind the boards | nature |
| 8 | Acorn Knuckles | country | Old Mother Pell's. Sold by weight. | night job: the Unicorn's Trial | luck |
| 9 | Marrow's Balance (new art) | country | Theodora Marrow's. Lies across one finger and stays there. | make your first Fine wand | precision |
| 10 | Barrow Bell (new art) | country | Dob Carraway's. Something inside it rings when you mean well. | sell 30 wands | care |
| 11 | Cat's Tail (new art) | country | Hobart Quince's nephew designed it. The nephew was a cat. | sell 45 wands | mischief |
| 12 | Duellist | fine | Septima Vane's. Do not ask the price first. | the proper wandshop | precision, power |
| 13 | Songbird (new art) | fine | Perpetua Glim sang while she cut it. It has not stopped. | night job: the Drowned Bell | care, luck |
| 14 | Thorn | fine | Nobody signed this one. The Hushed carry it. | catch 12 of the Hushed | power, mischief |
| 15 | The Wilhelmina (new art) | high | Wilhelmina Wick did the carving. Ambrose says so at last. | the two-floor shop, when Ambrose confesses | care, precision |
| 16 | Cathedral | high | Ambrose's own, and the last he ever made. | night job: the Last Ember | power, care |
| 17 | Inside Job (new art) | high | Lucius Ffoulkes signed it inside, where nobody would look. | sell 110 wands | precision, mischief |
| 18 | Our Masterwork | masterwork | No maker's mark on the back. There is a space for yours. | night job: the Dragon | a little of everything |

**When they arrive** (middle of 200 pretend games, suggested prices): days 1, 1, 2, 2, 3, 4, 5, 6, 6, 7, 10, 11, 11, 16, 18, 19, 22, 27. Longest wait 5 days, for good players and clumsy ones.
**Nobody is locked out.** The third try at a night job always finds the pattern. A pattern missed for two whole shops turns up by itself: Pip finds it wrapped round somebody's fish.
**Story.** On the back of each maker's board is their mark. The Quiet Night stops being a number and becomes thirteen people whose hands you have copied. In the ending their names light on the sign; the ones whose pattern you learned light first. Thorn's back is scraped clean, with one long hooked tail left (Hollow's signature, for sharp players).
**Learning one is a scene of about five seconds:** the board is put in your hands, you turn it over, read the name, and hang it on its peg. The peg was already there, with a clean patch on the wall where a board used to be.

## 5. What wands are for: catching the Hushed
This is an anomaly game. Making a wand is how you learn what *right* looks like; the customer's test flick is where you see it go wrong.
- **Your own FLICK is the lesson.** You feel, see and hear how that wand answers an honest hand, minutes before a stranger holds it. That is why "the usual" never skips the FLICK.
- **Patterns add no new clues.** Only a customer who already has a test-flick clue shows one (five exist in `Clues`, one for each Mark: Cold, Quiet, Absence, Ash, Lie). The pattern decides how clearly it shows. A wand that **reads** that Mark shows it to everyone at the counter. Any other wand shows it to one player, who has to say it aloud.
- **So the wand you hand over is a question.** Suspect the Cold? Offer the Chair Leg. It may be the wrong wand for the job, and a bad match costs patience and perhaps the ceiling.
- **Never proof.** Honest people cause a look-alike (column four). A clean flick clears nobody. It counts as one clue of strength 2, as now.
- **The order is a hint, not a clue.** One customer in four hopes for a shape, Hushed or not. Among honest people half of those name one of the five shapes marked ◆; among the Hushed it is 85%. A ◆ order means Hushed in 37 to 47% of cases, depending on the shop. Enough to look harder, not enough to ring the bell.

| wand | reads | in the wrong hands | an honest hand can also | who asks for it, and what the order gives away | if the Hushed walk out with it |
|---|---|---|---|---|---|
| Street Twig | Quiet | its leaf shakes and makes no sound | leaf sticks: jam on their fingers | people with no money; a rich coat asking for a twig is odd | a robber waves it at you; you are nearly insulted |
| Butter-Knife | Ash | the string at the tip singes with no spark | string smells of their pipe | first-timers and grandparents | comes back as a robbery, half burnt |
| Chair Leg ◆ | Cold | frost creeps out from the nail | nail sweats on a wet day | carters and smiths; "starts fires" from soft hands is worth a question | a raid: it breaks doors |
| Penny Wand | Lie | the penny in the grip shows tails, whichever way it is turned | penny is loose; it rattles | the careful and the poor; ask what they paid for the last one | a robbery, and small change scattered to mock you |
| Twin Shoots | Absence | one shoot lights and the other points at somebody who is not there | shoots disagree when the holder cannot decide | couples, twins, gamblers | a curse that arrives twice |
| Left-Hander | Lie | goes stiff for a person who claims to be left-handed | sulks for right-handers who admit it | left-handed people: watch which hand signs the papers | a robbery from the side you were not watching |
| Fern Crook | Ash | the frond browns at the edge and curls tight | droops for anyone who has not eaten | gardeners and healers; look at their fingernails | a curse: everything green in the shop wilts |
| Acorn Knuckles | Cold | silver bands cloud over, and stay clouded | clouds for a moment, then clears | the hopeful and the superstitious | a curse of small bad luck |
| Marrow's Balance | Absence | tips as if nobody were holding the other end | tips for shaky hands, and shakes with them | clerks, surgeons; "quietens a room" is the wrong job for it | a curse, aimed very exactly |
| Barrow Bell | Quiet | swings, and does not ring | rings dull through mittens | nurses, parents; a stranger with nobody to look after | a curse; that night no bell in the shop rings |
| Cat's Tail ◆ | Cold | hangs limp: cats like warm hands | bristles for dog owners | actors and pranksters; "opens what's stuck" with no lock to describe | a robbery through the cat flap |
| Duellist ◆ | Lie | the grip fits a hold they say they never learned | fits badly for beginners who say so | guards and fencers; ask who taught them, then ask again | a raid; its captain fights with it |
| Songbird | Quiet | stops in the middle of a note | hiccups when they laugh | singers and lonely people | a curse: a tune nobody can stop humming |
| Thorn ◆ | Ash | **behaves perfectly.** The thorns lie flat for them | pricks nearly everyone, and they say ow | collectors, the very brave; anyone who knows not to flinch | a raid, and the hardest hitter you will meet at night |
| The Wilhelmina | Absence | the carved fingers on the grip do not close | close slowly round cold or tired hands | menders and widows; Ambrose goes quiet when it is asked for | a curse, and Ambrose will not come in the next day |
| Cathedral | Ash | the crystal fills with smoke that does not clear | mist from breath, gone at once | healers and officials; ask which hospital | a raid with their own light to see by |
| Inside Job ◆ | Lie | the hidden signature glows through, back to front | glows faintly for proud people | lawyers and locksmiths; "takes things apart", but what things? | a robbery that gets past one lever of the vault lock |
| Our Masterwork | all five | shows whichever Mark they carry | is patient with everybody | almost nobody dares; the one who asks politely is the one to fear | the worst raid in the game, with your own mark on it |

**What it costs later** uses what exists: a robbery, curse or raid one or two days on, and a night enemy with that very wand (`grudges`, `darkWands`). Two small changes: the shape, not a dice roll, picks which of the three it is, so players can learn the rule; and raids still wait for shop 4 (before that a "raid" shape brings a robbery). The Hushed also pay more at the till, so the sale is a temptation.
**Morning after:** the closing recap already says why each clue was there. It adds one line: "You had the Chair Leg on the shelf. It would have told you."
**To agree with the anomaly agent** (`docs/drafts/ANOMALY.md` was not on its branch when this was written): the five Marks and their strengths are theirs; this table only says how a wand shows them.

## 6. How it grows with the one shop
Everything is added to the same room; nothing is swapped.
| shop | joins the workshop (exists unless marked) | what changes at the bench |
|---|---|---|
| Stool | shaving horse, stump, candle, knife | you carve on your knees in the street |
| Cart | rope with the first pegs strung along the cart (new) | patterns hang where customers can see them |
| Tiny shop | bench; **the pattern wall, eighteen pegs**, most of them empty (new) | the empty pegs are the progress bar |
| Proper shop | lathe and tools | you stand; the work spins; longer curls |
| Two floors | tool rack, lamp stand, furnace at full size | shapes with 5 and 6 turns |
| Emporium | the eighteenth peg gets its own little roof (new) | your mark goes on the back of the last board |

## 7. Keeping it good on day 25 (about 150 wands)
- **The usual.** After five of one pattern, the bench offers to do it for you up to the last step: your hands blur through it in 4 seconds, then you do the FLICK yourself. Those three steps score 90% of your own usual. The wand is worth about 14% less than by hand. By hand is always better, never compulsory.
- **Fans.** One customer in four hopes for a shape you know ("my mother had one with a crook"). Bring it and they pay 12% more; for a stick or a trade shape 20%, because they are fond of it. Without it they pay the normal price. This keeps the Penny Wand alive in the Emporium.
- **Together.** Two to four players split the four steps as now. The one who waits holds the lamp: where they point it, the chalk shows clearer. (New, small, not tested.)

## 8. The money
**Stage 4 never comes because of the robots, not the price.** The robot shopper in `core_bots.luau` spends 45% of the purse on supplies, and does it again on every pass until closing time ends. In shop 3 it earns about 300 a day and spends about 290 on supplies. After 40 days it owns about 950 unused materials and has still not saved 900.
Same server, same prices, one habit changed (2 robots, seeds 1, 2, 3):
| robot | tiny shop | proper shop (900) | two floors (2,600) | emporium (7,000) |
|---|---|---|---|---|
| as it was | day 5, 23, 16 | never, never, never | never | never |
| shops once an evening | 5, 6, 5 | 16, 16, 15 | 33, 35, 36 | not in 40 days |
| once, and does not hoard | 4, 5, 4 | 11, 13, 11 | 22, 24, 18 | 40, 38, 39 |

Cutting the price does not cure the robot: at 750 it still never got there. So **900 is payable**.
The late prices are a separate matter: even a sensible robot needs 17 days in the two-floor shop to reach the Emporium. **Now in force: 750, 1,700, 3,600** (from 900, 2,600, 7,000). Sensible robots then arrive about day 10, 18 and 26: (2 robots) 11/12/11, 17/21/18, 26/30/23; (1 robot) 10, 17, 28; (4 robots) 8, 16, 21.
Fixed in tools/tests: `core_bots` now shops once an evening (the "as now" row above is the old habit, still there as `away_craftmoney old`). `core_play` failed every run over 13 days because it counted the records book, which keeps only 40; it now counts customers.
Patterns move the average best sale by less than 2% in every shop; fans add 4 to 5%.

## 9. I attacked it
**As a bored 13-year-old**
| complaint | what changed |
|---|---|
| "I did this forty times, I get it." | The usual. |
| "Two menus of stuff I don't care about." | Handle and length folded into the pattern. |
| "I made the crazy wand and it says Poor." | A pattern needs a wood that can hold it. |
| "Sell 45 wands? That's homework." | After the first sale only 3 of 18 count sales, and the wall shows how close you are. Seven come from adventures. |
| "I failed the unicorn, so that's gone for ever?" | Third try always finds it; missed ones turn up. |
| "Why would I ever make the old ones?" | Fans. |

**As a sceptical designer**
| complaint | what changed |
|---|---|
| Trade shapes were dead by shop 4: the test showed three of 14 nobody would pay for. | Fans pay 20% for the two simple rows. Now 14 of 14, 16 of 17 and 18 of 18 are worth making for somebody. |
| Six days without a pattern in shop 4. | Thorn moved from 8 catches to 12. Longest wait is now 5. |
| A best pattern will beat all others. | Leans differ: 4 to 8 different patterns are somebody's best in shops 2 to 6. |
| It inflates prices. | It replaces the handles' bonus instead of adding to it. |
| "Realistic" could mean slow. | Added turns cost 0.7 s each; the whole job stays under 42 s. |
| Feel by vibration excludes phones. | Every message is also seen and heard. |
| Eight new models twice over is a lot of art before 19:00. | Ships in two halves: ten patterns on existing shapes first. The eight others join as their art is finished; their pegs wait. |

## 10. What it would take
1. Core: `Items.patterns`, `pattern` on a design, `wandModel` by pattern, unlock flags, save. 2. Panels: chalk line from the outline, four choices instead of six, the usual. 3. Bench: the CARVE view on the live bench (does not exist yet). 4. Wands: eight shapes, plus fine versions. 5. Shop: pattern wall. 6. Writer: eighteen board backs, fan lines. 7. Sound: shaving hiss that follows the cut.

## 11. Not known
- Nothing here has been played by a person or run in Roblox. How it *feels* is a claim until someone holds a controller.
- Robots are given a made-up skill of 0.72 and pretend night jobs. Real players will be slower and less even.
- CORE's 9 seconds is a guess. The pattern calendar, sales a day and catches a day are averages from robot runs.
- Whether the wood colour of each model can be changed freely in Roblox (needed for any pattern in any wood) has not been checked on the close-up versions.
