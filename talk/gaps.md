# Close the gaps: wider roles, and the game's functions built alongside the look
From Jamie, 28 Dec 08:43, written up by the old PM chat. The lead may move names between rows; the rows themselves stand. **Keep your current job: it now sits inside a wider row.**

## The test everything is measured against: one player's first evening
Title screen > walk into the shop > a customer comes in and asks for a kind of wand > open the book > make the wand (choose, carve, bore, core, seal, bind, quench, flick, label) > sell it, or refuse > shut up shop > night > go out for materials > come back > spend the money on the shop > save > a friend joins.
A gap is any moment on that line where the player has nothing to do, nothing to look at, or it breaks.

## Seven rows. Each row owns its part of that evening from the code to the last screw
| Row | Owns, end to end | Who (lead confirms) | Gaps already known |
|---|---|---|---|
| **MAKE** | Every crafting step, its station, its screen, its rules, the chain between them, the book | crafting, carving bench, furnace, old PM chat | Chain not wired into the bench screen. No bore, seal, quench or label on screen. Book has logic, no object. Marks are not saved on the wand |
| **SHOP** | The one shop, outside and in, where each station stands, and growing it piece by piece with money (one shop, upgraded by visible permanent additions) | exterior, interior | Shops 3 to 6 are empty shells. No upgrade function. Stations are separate stages, not yet in the room |
| **PEOPLE** | Customers from the door to the sale: bodies, faces, walking, talking, wishes, haggling, paying, coming back | people, story | Wish lines exist; no customer seen on screen asking. No counter scene |
| **STORY** | The mystery from first clue to ending: clues, papers, journal, newspaper, the vanished makers, the ending | story | Drafts in `docs/drafts`. Which parts are playable is not written down anywhere |
| **OUT** | Night, the seven areas, gathering, fighting, the dragon | hands or a free agent | Test `missions_oak` fails (`Combat.luau:14`, Net is nil). Areas built, not checked against the evening |
| **FEEL** | Hands, camera, controls on phone and pad, sound, HUD, light and surface (the realism bar in `talk/realism.md`) | hands, look | No surface maps, no shadow softness, no springs. Sound never heard in Roblox |
| **RUN** | The spine: day and night loop, money, save, 1 to 4 players, start-up order, every test green, getting it into Roblox | lead, reviewer | Test `core_play` fails (cyclic require of `State`). No Roblox type check. Nothing has ever run in Roblox. Publishing waits on Jamie's `ROBLOX_KEY` secret |

## What every agent does now, in this order
1. **Fifteen minutes, no more:** walk your row's part of the evening through the code and list every gap as one line: `where | what is missing | playable or polish`. Put it under your row's heading at the bottom of this file. No essays.
2. **Build the functions first, top of your list down:** a plain version that works and has a test, then the look on top of it to the realism bar. Never a beautiful thing that does nothing.
3. **Where your row meets another, write the hand-off down** (what you give, what you need) in one line here, so nobody builds the same thing twice.
4. **Every loop:** one line under your row: done, next. Lean. Never touch `main`. Never commit `src/shared/gen/Models.luau`. Say what has not run in Roblox.

## Gap lists (one heading per row, newest on top)
### MAKE
- bench screen | `CraftChain` not called, so steps do not feed each other | playable (crafting agent)
- between games | bore, seal, quench, label have no screen | playable then polish (old PM chat: bore, seal; furnace: quench; crafting: label)
- counter | the book has no object or page-turn | polish (old PM chat)
### SHOP
### PEOPLE
### STORY
### OUT
### FEEL
### RUN
