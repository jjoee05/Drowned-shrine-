--!nonstrict
-- Every tuning number and the pure formulas around money, reputation, patience and suspicion. Owner: core.
-- Tuned with tools/tests/core_sim.luau: change something here, run the simulation, look at the table.
local Items = require("./Items")
local WandMath = require("./WandMath")
local Balance = {}
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
-- one row per shop stage (= story chapter) ----------------------------------------------------------------------
-- customers per day · budget = what an ordinary purse holds · guilty = share of Hushed · odd = chance (twice for an innocent, once for a Hushed) of a result that only sounds wrong · clues = how many tests a Hushed FAILS, any one is proof · cheat = how often one of them beats the lens, candle or bell the first time · flinch = how often a Hushed objects to the test they fail
-- clues = {min,max} for a Hushed customer · strength = {min,max} of those clues · private = share of clues only one player notices
Balance.stage = {
	{ customers = 4, budget = 17, guilty = 0.00, odd = 0.30, clues = { 2, 3 }, flinch = 0.80, cheat = 0, strength = { 2, 3 }, private = 0.3 },
	{ customers = 5, budget = 38, guilty = 0.26, odd = 0.30, clues = { 2, 3 }, flinch = 0.80, cheat = 0, strength = { 2, 3 }, private = 0.45 },
	{ customers = 5, budget = 86, guilty = 0.28, odd = 0.38, clues = { 1, 3 }, flinch = 0.75, cheat = 0.1, strength = { 1, 3 }, private = 0.6 },
	{ customers = 6, budget = 165, guilty = 0.30, odd = 0.46, clues = { 1, 2 }, flinch = 0.70, cheat = 0.25, strength = { 1, 3 }, private = 0.7 },
	{ customers = 7, budget = 330, guilty = 0.32, odd = 0.54, clues = { 1, 2 }, flinch = 0.65, cheat = 0.35, strength = { 1, 3 }, private = 0.8 },
	{ customers = 8, budget = 640, guilty = 0.34, odd = 0.62, clues = { 1, 1 }, flinch = 0.60, cheat = 0.3, strength = { 1, 3 }, private = 0.9 },
}
Balance.jobs = { -- night jobs: chapter that opens them, repeat rewards live in the missions
	order = { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon" },
	chapter = { oak = 1, wood = 2, bridge = 2, glade = 3, church = 4, cliffs = 5, dragon = 6 },
	minutes = { dragon = 10, forage = 5, commission = 6, finale = 14 }, defaultMinutes = 6,
	area = { oak = "Area_oak", wood = "Area_wood", bridge = "Area_bridge", glade = "Area_glade", church = "Area_church", cliffs = "Area_cliffs", dragon = "Area_mountain" },
	forageArea = { "Area_oak", "Area_wood", "Area_bridge", "Area_glade", "Area_church", "Area_cliffs" }, -- where a quiet forage goes, by chapter
}
-- what lies about on the ground in each area: {matId, weight}
Balance.forage = {
	Area_oak = { { "ash", 5 }, { "feather", 4 }, { "oak", 2 }, { "resin", 2 }, { "twig", 1 } },
	Area_wood = { { "birch", 5 }, { "feather", 3 }, { "oak", 2 }, { "resin", 2 }, { "ash", 1 } },
	Area_bridge = { { "willow", 4 }, { "birch", 2 }, { "oak", 2 }, { "feather", 2 }, { "rope", 2 } },
	Area_glade = { { "willow", 4 }, { "moonwater", 4 }, { "feather", 3 }, { "birch", 2 } },
	Area_church = { { "yew", 5 }, { "brass", 2 }, { "moonwater", 2 }, { "willow", 2 } },
	Area_cliffs = { { "stormpine", 4 }, { "feather", 2 }, { "yew", 2 }, { "resin", 1 } },
	Area_mountain = { { "emberwood", 4 }, { "ghostwood", 2 }, { "stormpine", 3 } },
}
-- timings (seconds)
Balance.time = {
	patience = 170, -- an ignored customer walks off after this; time is not what stops you: every test costs patience too (Items.tools), so from shop 4 on you choose which ones to run
	haggleBeat = 25, choice = 30, countdown = 20, allReady = 2, board = 240, lobby = 6,
	craftSolo = 240, craftCoop = 150, craftMin = 1.6, -- per step
	closingMax = 420, -- closing never lasts longer if at least somebody is ready
}
function Balance.customers(stage: number, extra: number?): number return Balance.stage[stage].customers + (extra or 0) end
-- the purse of one customer
function Balance.budget(stage: number, mul: number?, roll: number): number
	return math.max(4, math.floor(Balance.stage[stage].budget * (mul or 1) * (0.85 + 0.45 * roll) + 0.5))
end
-- opening offer and the shop's asking price. m = match 0..1, offerUp = sum of "offer" upgrades, takenMul = what a core taken by force is worth to them
function Balance.offer(wand, m: number, budget: number, rep: number, offerUp: number?, takenMul: number?): (number, number)
	local worth = WandMath.price(wand, rep) * (0.45 + 0.6 * m)
	worth = math.min(worth, budget * 1.35) * (1 + (offerUp or 0))
	local core = Items.materials[wand.core]
	if core and core.taken then worth *= takenMul or 1 end
	local ask = math.max(2, math.floor(worth * 1.12 + 0.5))
	return math.max(1, math.floor(worth * 0.78 + 0.5)), ask
end
-- one beat of haggling. h = {offer, ask, patience}; roll 0..1; returns the reaction code
function Balance.haggle(h, move: string, roll: number, rep: number, kind: number?): string
	local gap = math.max(0, h.ask - h.offer)
	local soft = kind or 0 -- cushion upgrade
	if move == "hold" then
		h.patience -= clamp(0.42 - 0.3 * soft - 0.12 * (rep / 100), 0.18, 0.5) * (0.7 + 0.6 * roll)
		if h.patience <= 0 then return "storm" end
		h.offer = math.min(h.ask, h.offer + math.max(1, math.floor(gap * 0.5 + 0.5)))
		return "hold"
	elseif move == "lower" then
		h.ask = math.max(h.offer, h.ask - math.max(1, math.floor(gap * 0.4 + 0.5)))
		h.offer = math.min(h.ask, h.offer + math.floor(gap * 0.25 + 0.5))
		h.patience = math.min(1, h.patience + 0.2)
		return "lower"
	elseif move == "charm" then
		if roll < 0.5 + 0.25 * (rep / 100) + 0.3 * soft then
			h.patience = math.min(1, h.patience + 0.25)
			h.offer = math.min(h.ask, h.offer + math.max(1, math.floor(gap * 0.35 + 0.5)))
			return "charmed"
		end
		h.patience -= 0.16
		return if h.patience <= 0 then "storm" else "uncharmed"
	end
	return "accept"
end
-- a shape somebody hopes for: the extra for bringing it, by pattern row. Simple shapes are loved most, so they stay worth making in a grand shop
Balance.fan = { 0.2, 0.2, 0.12, 0.12, 0.12, 0.12 }
-- share of customers with such a wish (the same for everybody: having one says nothing), and how often it is one of the five shapes the Hushed like
Balance.wish = { share = 0.25, shady = 0.5, shadyHushed = 0.85 }
function Balance.bounty(stage: number): number return ({ 8, 16, 40, 85, 170, 330 })[stage] end
-- reputation 0..100
Balance.rep = { sold = 0.8, great = 1.6, mismatch = -1.2, storm = -1.2, refusedHonest = -1.4, refusedHushed = 0.8, caught = 2.2, accused = -5, apologised = -1.5, ignored = -1, order = 3, orderLost = -3, missed = -1 }
-- Hollow's marks out of 100 for the day. s = {sold, customers, best, caught, missed, accused, happy(0..1), exploded}
function Balance.score(s): number
	local served = s.sold / math.max(1, s.customers - (s.hushed or 0))
	local n = 22 + 34 * clamp(served, 0, 1) + 22 * (s.happy or 0.5) + 14 * (s.best or 0) / 100
	n += 7 * (s.caught or 0) - 11 * (s.missed or 0) - 12 * (s.accused or 0) - 2 * (s.exploded or 0)
	return math.floor(clamp(n, 0, 100) + 0.5)
end
-- what the "Guild" pays for the certificate
function Balance.pay(stage: number, score: number, payUp: number?): number
	return math.floor(({ 10, 22, 48, 95, 190, 380 })[stage] * (0.4 + 0.9 * score / 100) * (1 + (payUp or 0)) + 0.5)
end
-- what a sale to the Hushed brings later: kind, days from now
function Balance.consequence(roll: number, stage: number): (string, number)
	local kind
	if stage >= 4 then kind = if roll < 0.34 then "raid" elseif roll < 0.7 then "robbery" else "curse"
	else kind = if roll < 0.55 then "robbery" else "curse" end
	return kind, 1 + math.floor(roll * 97 % 2)
end
-- coins a robber gets away with: hurts, never ruins (0 below 20 coins)
function Balance.robbery(coins: number, stage: number, safe: number?): number
	if coins < 20 then return 0 end
	return math.floor(math.min(coins * 0.16, Balance.stage[stage].budget * 2.2) * (1 - (safe or 0)))
end
-- offered for one legendary core as a "Guild sample"
function Balance.sample(matId: string, stage: number): number
	local m = Items.materials[matId]
	return math.floor(Balance.stage[stage].budget * (1.2 + (m and m.q or 0.5)) + 0.5)
end
function Balance.upgradeCost(u, owned: number?): number
	return math.floor(u.cost * (u.repeatable or 1) ^ (owned or 0) / 5 + 0.5) * 5
end
-- free twigs every dawn so that nobody can ever run dry
function Balance.dawnTwigs(stage: number, have: number): number return math.max(0, Balance.stage[stage].customers + 2 - have) end
-- what the assistant uses, by lessons taken
Balance.assistant = {
	[0] = { n = 2, wood = "ash", core = "feather", skill = 0.5 }, [1] = { n = 3, wood = "birch", core = "feather", skill = 0.62 },
}
-- scores a wand explodes at: pure failure only, never on day 1
function Balance.explodes(scores): boolean
	return WandMath.skill(scores) < 0.2 or (scores.core < 0.08 and scores.flick < 0.25)
end
return Balance
