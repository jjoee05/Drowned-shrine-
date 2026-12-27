# How it all hangs together

Every part must support this. If something you make has no place here, change it or ask the PM. The words the players see are in `web/src/story/data.js`.

## The story, for builders only

**Never put the truth below into the game before the place where it is told.** Players find it in pieces.

**The low people** lived on land below the sea. They built a machine moon to hold the water back and named it **Lull**, because it sang the sea to sleep. A moon needs something to burn. Lull burned memory: one small one a night, from everyone asleep beneath it. For years nobody noticed. Then a mother stood in her doorway and could not find her son's name.

**Two keepers** watched Lull each night. One could turn it. Only both together could stop it. They read the list of what it had taken, and they stopped it. The sea came in.

**The gods** were the old creatures of each land. Lull fell in ten pieces, and every piece was still full of voices. Each god swallowed one, so the sea could not wash the names away. No creature is made to hold a thousand lives, and it drove them mad. They are not evil. They are full.

**The drowned** are people whose names were all taken. They come at night because the Heart's light sounds like someone calling them.

**The two travellers** are the keepers. They do not know. They gave their own memories to the last spark, so that it had something to burn on the way home. Their names were scratched off the wall at the First Shrine, by their own hands.

**The Heart** is that spark. It is kind, and it is honest when asked. It wants to be whole again, and it is beginning to wonder why. A whole moon would hold back the sea, and it would be hungry. This is the choice of the last region: rebuild it, or learn to live with the water.

**Vael** walked the marsh each evening with lanterns on his horns, so that nobody got lost on the way home. He was the size of any stag. The piece made him huge.

**The turn, at the end of region 1.** Everything so far says the moon broke. Freed, small and quiet, Vael says: *"But the moon did not break. Two people stopped it. I saw their hands. They were yours."* The question changes from "who did this?" to "why did we, and were we right?" At home the Heart asks: *"I am brighter. So why do I want the other nine?"*

## The four, and what each is missing

| Class | Carries | Wants |
|---|---|---|
| Stormbinder | A habit of counting between lightning and thunder | To know who taught it |
| Tidecaller | A worn key to a blue door under the sea | To learn who is waiting behind it |
| Bonesinger | A song that always stops in the same place | The end of the song |
| Glasswright | A mask, because one face will not come back | To see that face |

The answer to all four is the other traveller. The pair lines hint at it: *"You said three. I always listen for it." "We met yesterday."*

## Ten regions, ten pieces

| # | Region | God | In one line |
|---|---|---|---|
| 1 | Mirefall | Vael, the Moon-Drowned Stag | He walked lost children home. Now he cannot find the way himself |
| 2 | Amber Steppe | Orrun, the Walking Hill | A village sleeps on his back. He has not dared to stop since |
| 3 | The Glass Reef | Sessary, the Thousand Panes | She kept a window for everyone she loved. She has run out of wall |
| 4 | Hollow Spires | The Bell Mother | She still rings for supper. Nobody has come for a hundred years |
| 5 | Ashen Orchard | Cindergaunt | He lit one tree to keep the frost away. It worked too well |
| 6 | The Still | Ithe, Who Stopped the Rain | One drop was going to hurt someone. She stopped them all |
| 7 | Rootdeep | The Gardener Engine | It was told to make things grow. Nobody told it when to finish |
| 8 | Skerry Lights | Morrow and Marrow | One guides the ships in. The other asks them to turn back |
| 9 | The Upside Lake | The Reflection of You Both | It remembers all that you forgot. It would like to talk |
| 10 | The First Shrine | The One Who Drowned the World | Two names were carved here. Someone scratched them out |

## How region 1 tells it

| Place | What the players learn |
|---|---|
| Opening | There was a moon. It stopped. You woke with its light in your hands |
| Lantern Marsh | Vael was kind. People were losing names. He swallowed a piece on purpose |
| The Sunken Stair | Who built Lull, and what it burned |
| Hall of the Quiet Machine | Two keepers, a long list and a lever that needs four hands |
| The Moon Pool | The hands were yours |
| Home | The Heart says one new thing after every step. A new memory stone rises after steps 1, 3, 5 and 7 |

**Memory stones** play a scene in light when touched. A stone made of two halves needs both players, and gives each half of the screen half of a sentence, so they read it aloud to each other. Two of them say where a stone bud sleeps.

**For other modules.** `game.story.pages()` gives found pages, `pages(true)` all of them; `game.story.regions` gives the table above with `state` (`free`, `here`, `locked`). Events: `story:line {title, text, who, player, seconds}`, `story:memory {id, title, pair, x, y, z, seconds, first}`, `story:cinematic {id, on, seconds, skipped}`. A level may fix where a stone stands with `stones: [{id, x, z, yaw}]`. Pictures: `node web/src/story/dev/look.mjs opening l1-3`.

**Tone.** Short. Plain. Say what happened and let them feel it. No chosen ones, no prophecy, no capital letters for effect.

---

**The loop, and why each part exists**

1. **Home shrine.** The Heart, a teal light, is the spark. It is what you protect. It grows as you succeed.
2. **Levels.** The road to each god is locked by old machines. **Puzzles wake them**: each one solved lights a seal on the level's gate. **Fights** clear those who fed on the ruin. The gate opens when every seal is lit and the way is clear.
3. **Rewards.** Enemies release *essence*, trapped light: spend it at the Heart on your class. They also drop *scrap*, old machine parts: spend it on defences. Secrets hold *relics*.
4. **Night raid.** Light brought home draws the drowned. Ring the bell when ready, hold the Heart until dawn, and the next gate opens. This is why a raid follows each level.
5. **Boss.** The god holds a moon piece in its body. You free it rather than murder it. Winning gives a new power, and the water around home visibly drops.

**One thread through everything:** teal light is moonlight that has been healed. Ember is the same light gone wrong. Puzzles, magic, buildings, bosses and the interface all use that language.

**Teaching order:** home teaches moving and building. Lantern Marsh teaches fighting, parrying and working together. The Sunken Stair adds height, ranged foes and pair combos. The Quiet Machine combines all of it. Vael tests all of it, including one puzzle idea.

**Words:** few and plain. No long text, no lore dumps. Same names everywhere: Heart, essence, scrap, seal, relic, the drowned.
