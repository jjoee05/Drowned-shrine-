--!strict
-- THE SHOP OPENS WITH THE STORY (Jamie, 28 Dec 08:28). One building, six rooms; nothing is ever swapped. Pure, tested in tools/tests/away_growth.luau. Owner: shop.
-- A room is found by the story first (gate), then built with coins at the prices already approved (Items.stages[n].cost). The step number is D.stage, which is also the chapter.
--   Growth.rooms[n]            { id, name, was, found, gate?, hint, gives }      was = what stands there before it opens: you can see every room on day one, shut
--   Growth.found(D, n)         has the story found room n?      D = State.data ({ stage, flags })
--   Growth.next(D, stages)     { n, room, found, cost, afford, ready, say } for the catalogue, or nil when the shop is whole
--   Growth.canBuy(D, stages)   → ok, reason ("hidden" | "dear" | "whole")      the server asks this before it takes the coins
--   Growth.isOpen(D, id)       is that room open now? (doors, spots for customers, anomalies)
-- Never a dead end: a third try at the night job, or a fifth day in the chapter, finds the room as well.
local Growth = {}
export type Room = { id: string, name: string, was: string, found: string, gate: { job: string?, flag: string? }?, hint: string, goal: string?, gives: string }
Growth.rooms = {
	{ id = "front", name = "The Front Shop", was = "open", found = "Ours from the first morning.", hint = "", gives = "Till, counter, hearth, first bench" },
	{ id = "workshop", name = "The Back Workshop", was = "a boarded arch with a draught behind it", found = "Hollow's first certificate says 'premises: two rooms'. We only have one.", gate = { flag = "certFirst" }, hint = "Finish a day and read the certificate closely.", gives = "Lathe, threading desk, furnace, flick range" },
	{ id = "hall", name = "The Long Hall", was = "a bricked-up arch by the hearth", found = "The wood that walks knew the way: it was cut for this door. Under the grime there is a painted name.", gate = { job = "wood" }, hint = "First the Walking Wood: its trees remember the shop on the Lane. Then it is ours to buy.", goal = "First the Walking Wood, then the shop", gives = "Tall mirror, revealing lens, room to walk round a customer" },
	{ id = "vault", name = "The Vault", was = "an iron grating under the stair, and a light where nobody has been", found = "The unicorn would not come near what we carried home. It wants locking away.", gate = { job = "glade" }, hint = "First the Unicorn, in the glade. Then we knock through the wall.", goal = "First the Unicorn, then the second room", gives = "Seven plinths, records book, truth candle" },
	{ id = "upstairs", name = "Upstairs", was = "a stair to a nailed-down hatch", found = "The drowned bell rang, and something upstairs answered. There is no upstairs.", gate = { job = "church" }, hint = "First the Drowned Bell. Then the stairs lead somewhere.", goal = "First the Drowned Bell, then upstairs", gives = "Fitting room, silver bell, an assistant" },
	{ id = "crown", name = "The Crown", was = "the hall's low roof", found = "Wilhelmina's drawing, on the back of a bill for glue: ladders, balconies, and a place for the bones.", gate = { job = "cliffs" }, hint = "First the Last Ember, on the cliffs. Then the grand emporium.", goal = "First the Last Ember, then the emporium", gives = "Two balconies, moving ladders, the glass lantern, the dragon" },
} :: { Room }
Growth.STREET = 2 -- how many of the first steps are still played in the street (stool, cart). 0 once Jamie says that day one is indoors
Growth.PATIENCE = 5 -- days in one chapter after which the story finds the next room by itself
Growth.TRIES = 3
function Growth.found(D: any, n: number): boolean
	local room = Growth.rooms[n]
	if not room then return false end
	if n == 2 and (D.stage or 1) == 1 then return (D.upgrades or {}).cart3 == true end -- nobody pushes a handcart nine miles to town: the wagon first
	if n <= (D.stage or 1) or not room.gate then return true end -- open already, whatever an old save remembers
	if n > (D.stage or 1) + 1 then return false end -- one room at a time
	local flags = D.flags or {}
	if (flags.chapterDay or 0) >= Growth.PATIENCE then return true end
	local g = room.gate :: any
	if g.flag then return flags[g.flag] == true end
	local log = (flags.missions or {})[g.job]
	return log ~= nil and ((log.n or 0) >= 1 or (log.tries or 0) >= Growth.TRIES)
end
function Growth.next(D: any, stages: any): any
	local n = (D.stage or 1) + 1
	local room = Growth.rooms[n]
	if not room then return nil end
	local found, cost = Growth.found(D, n), stages[n].cost
	local afford = (D.coins or 0) >= cost
	return { n = n, room = room, found = found, cost = cost, afford = afford, ready = found and afford, say = if found then room.found elseif n == 2 then "It is nine miles to town. We need the wagon first." else room.hint }
end
function Growth.canBuy(D: any, stages: any): (boolean, string?)
	local q = Growth.next(D, stages)
	if not q then return false, "whole" end
	if not q.found then return false, "hidden" end
	if not q.afford then return false, "dear" end
	return true, nil
end
function Growth.isOpen(D: any, id: string): boolean
	for n, room in Growth.rooms do if room.id == id then return n <= (D.stage or 1) end end
	return false
end
return Growth
