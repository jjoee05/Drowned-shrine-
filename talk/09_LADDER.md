# THE LADDER IN THE GAME ITSELF: plan (old PM chat, 28 Dec 23:20). Nobody else codes this; say here if it cuts across your work.
**30 Dec: steps 1 to 5 are built, `wandshop-next` 3a92c96.** Costs: bigger cart 16, wagon 28, town 30.
Jamie, 18:59: "They should spend a few cart upgrades in the forest up to like a chariot on wheels almost then move to the town then have one in the town with the chariot then move to buildings and so on."

## Decision: no renumbering. Six stages stay six, so every save and all 89 places in the code that compare `stage` keep working.
| Stage | Today | Becomes | Map |
|---|---|---|---|
| 1 | Stool in the street (handcart in the lane) | **The forest road.** Three carts bought as upgrades, in order: handcart (free), bigger cart, wagon | `Area_road`, `Area_road2`, `Area_road3` by cart level |
| 2 | Market cart in the lane | **The wagon in Lantern Lane** | `ShopWagon` |
| 3 to 6 | Tiny shop ... Grand emporium | the same, with the real front (`F.awake`) | `Shop3` ... `Shop6` |

## What has to be built, in this order, each with its test before the next
1. **Stage 2 = the wagon in town.** `ShopWagon` takes Shop2's place. The wagon's counter is its let-down flap, at the same height as the cart's (3.62). Needs: `P.place` markers for the wagon (spawns clear of the wagon's solid, keeper at the END of the flap, queue on the pavement), the lathe and workbench kept, the wagon's shafts as their own piece so this map can leave them off. Test: `home_boot` with `stage = 2`, a bot serves a customer.
2. **Cart level in stage 1.** Two rows in `Items.upgrades` (`cart2`, `cart3`) with costs between today's stage 1 and 2; `Maps.shopName(1)` answers by cart level. Old saves at stage 1 start with the handcart.
3. **Stage 1 = the forest road.** The road maps get the shop's markers (bench, bell, till, catalogue, spawns, queue along the road). `Game.start` loads the road, not `Street`, while `stage == 1`; customers come up the road (way points along `Land.path`); the night board is a notice on the finger post. `Town` (the lane's life) sleeps until stage 2. Mood `Area_road`. Test: `core_play` and `home_boot` at stage 1 with each cart.
4. **Moving to town** (stage 1 to 2): one short scene, the wagon on the road at dawn and then in the lane.
5. Stage names, descriptions, unlock lines in `Items.stages`; the LEVELS tab reads them.

## Not changing
Prices of stages 3 to 6, the night jobs' unlock order, anything in `Story` (people chat: the regulars' remarks about "the size of the shop" will need three lines for the carts; I will tell you when 2 lands).
