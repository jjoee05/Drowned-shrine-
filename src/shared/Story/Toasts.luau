--!strict
-- TOASTS + OBJECTIVES (pure). Owner: writer.
-- Toasts.list[key] = { text (may hold {vars}), tone="good"|"bad"|"info", icon? }   Toasts.get(key, vars) -> {text,tone,icon}  ready for Net "Toast"
-- Toasts.objective[key] = one-line objective for State.objective;   Toasts.goal(key, vars) -> string
local Util = require("./Util")
local Toasts = {}
Toasts.list = {
	sold = { text = "Sold {wand} for {coins}", tone = "good", icon = "coin" },
	exploded = { text = "{player} has made a noise instead of a wand", tone = "bad", icon = "soot" },
	craft_join = { text = "{player} picks up a tool, by nearly the right end", tone = "info", icon = "wand" },
	craft_coop = { text = "{player} needs hands at the bench!", tone = "info", icon = "wand" },
	no_material = { text = "No {item} left. We've looked under everything.", tone = "bad", icon = "leaf" },
	order_new = { text = "{name} has written for a wand: \"{want}\". {coins} coins, by day {day}", tone = "info", icon = "book" },
	day_done = { text = "Today: {sold} sold, {coins} coins", tone = "good", icon = "coin" },
	rush_done = { text = "Everybody served! +{coins}", tone = "good", icon = "star" },
	wonder_tip = { text = "They throw coins! +{coins}", tone = "good", icon = "coin" },
	sold_out_day = { text = "SOLD OUT! Every last one.", tone = "good", icon = "star" },
	order_lost = { text = "{name} has cancelled the order, in capital letters.", tone = "bad", icon = "book" },
	shop_closed = { text = "The catalogue comes out before opening and after closing.", tone = "bad", icon = "book" },
	too_dear = { text = "Not enough coins. We've counted them twice, and once with our eyes shut.", tone = "bad", icon = "coin" },
	sold_out = { text = "None left today.", tone = "bad", icon = "coin" },
	stage_bought = { text = "{player} has signed for it: {shop}!", tone = "good", icon = "key" },
	upgrade_bought = { text = "{item}: ours now.", tone = "good", icon = "star" },
	stage2 = { text = "Lantern Lane. Thirteen dark shops, and one wagon with a light in it.", tone = "good", icon = "key" },
	stage3 = { text = "A door. A real one. It opens and everything.", tone = "good", icon = "key" },
	stage4 = { text = "Another room, and a vault under the floor.", tone = "good", icon = "key" },
	stage5 = { text = "There is an upstairs. There was always an upstairs.", tone = "good", icon = "key" },
	stage6 = { text = "The Emporium. Mind your head; no, there's no need to.", tone = "good", icon = "key" },
	robbed = { text = "Robbed in the night. Coins gone: {coins}. Wand gone: {wand}.", tone = "bad", icon = "skull" },
	curse_off = { text = "Something slid off the door charms in the night. It has left a stain.", tone = "good", icon = "guard" },
	cursed = { text = "Cursed, with one of our own wands: {wand}. Hands shake and tea sulks until tomorrow.", tone = "bad", icon = "skull" },
	buy_first = { text = "{name} can be ours tonight, for {coins} coins. Close again if you'd rather save.", tone = "good", icon = "coin" },
	give_hint = { text = "Let {first} try your wand: [Give]. Another wand in your hand: [Next].", tone = "info", icon = "wand" },
	bell_empty = { text = "Nothing on the shelf yet! Make a wand first. Or ring again, and we open with nothing.", tone = "info", icon = "bell" },
	own_bench = { text = "A workroom of our own. Every wand is made in here now.", tone = "good", icon = "wand" },
	assistant_more = { text = "{n} wands on the shelf already. The assistant was up early.", tone = "good", icon = "wand" },
	assistant = { text = "Wands made by the assistant: {n}. Wands swept up by the assistant: we don't ask.", tone = "good", icon = "wand" },
	endless = { text = "The shop opens tomorrow, as it does. There are still dead lamps on the Lane to light.", tone = "good", icon = "star" },
	finale_lost = { text = "He put the lamps out and left. The door still has our name on it. He'll be back tomorrow. So will we.", tone = "bad", icon = "skull" },
	welcome_back = { text = "Day {day}. Welcome back.", tone = "info", icon = "book" },
	save_locked = { text = "Your shop could not be fetched. You can play, but today will not be written down.", tone = "bad", icon = "book" },
	joined = { text = "{player} has arrived, slightly out of breath.", tone = "info", icon = "heart" },
	left = { text = "{player} has gone home. Their mug stays.", tone = "info", icon = "heart" },
	cat_bite = { text = "The cat has decided that was enough.", tone = "info", icon = "heart" },
	cat_stroke = { text = "The cat permits it.", tone = "info", icon = "heart" },
	bag_full = { text = "The bag is full. It says so by tearing slightly.", tone = "info", icon = "leaf" },
	raid = { text = "The lamps are going out along the lane. They are coming here.", tone = "bad", icon = "skull" },
	raid_won = { text = "They left without their hats. {coins} from the Watch.", tone = "good", icon = "guard" },
	raid_lost = { text = "They got into the vault. Coins gone: {coins}.", tone = "bad", icon = "skull" },
	rest = { text = "Everybody goes to bed. Nobody admits to being tired.", tone = "info", icon = "moon" },
	wiped = { text = "Tansy found you, rolled you home, and kept half of it for her trouble.", tone = "bad", icon = "skull" },
	haul = { text = "Brought home: {list}", tone = "good", icon = "leaf" },
} :: { [string]: any }
Toasts.objective = {
	tut_come = "Walk to the light. It's your cart",
	tut_make = "Make {first} a wand",
	tut_bench = "Make your first wand",
	tut_bell = "Ring the bell to open",
	tut_ambrose = "Sell Ambrose a wand",
	first_coins = "Take your coins",
	tut_ask = "Talk to {first}",
	tut_offer = "Give {first} a wand",
	tut_more = "Make another. Somebody's seen your light!",
	dawn = "Make wands: {n} of {k}. Then ring the bell",
	dawn_open = "Ring the bell to open",
	day = "Serve the queue",
	day_rush = "Rush! Serve them all",
	serve = "Which wand for {first}?",
	visitor = "Something is coming down the road",
	no_stock = "{first} is waiting. Make a wand!",
	closing_wait = "The Inspector is on his way",
	night = "Choose tonight's job at the signpost",
	grow = "{say}: {coins} coins",
	closing = "Close for the night",
	tut_look = "",
	tut_night = "Set off from the signpost",
	ending = "Look up at the sign",
} :: { [string]: string }
function Toasts.get(key: string, vars: { [string]: any }?): any
	local t = Toasts.list[key]
	return if t then { text = Util.fill(t.text, vars), tone = t.tone, icon = t.icon } else { text = "", tone = "info" }
end
function Toasts.goal(key: string, vars: { [string]: any }?): string return Util.fill(Toasts.objective[key] or "", vars) end
return Toasts
