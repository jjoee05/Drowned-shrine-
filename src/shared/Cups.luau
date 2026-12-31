--!nonstrict
-- THE THREE THIMBLES (Mags Rook, server/Visits/small "mags"): a bit of luck under one of three giants' thimbles, and round they go. Pure: the same numbers say on every screen and on the server where each one is. Owner: cast.
-- No stake: nothing is ever paid to play (Roblox does not want wagers, and neither do we). Whoever looks well wins; it is not chance: the luck is never moved in secret.
-- Slots are 1 left, 2 middle, 3 right, as the shop sees them.   plan(seed, round) → { start, swaps = {{a, b}}, each, shown, long, last }     at(plan, k, t) → where thimble k (named by where it began) is: x -1..1, z depth, y lift, tip
local Cups = {}
Cups.ROUNDS = { { n = 4, each = 0.62 }, { n = 6, each = 0.46 }, { n = 8, each = 0.35 } }
Cups.SHOWN, Cups.SHUT, Cups.UP = 1.7, 0.45, 0.5 -- it lies open, the thimble comes down, and how long it takes to lift one at the end
local PAIRS = { { 1, 2 }, { 2, 3 }, { 1, 3 } }
local function sm(a, b, x)
	local k = math.clamp((x - a) / (b - a), 0, 1)
	return k * k * (3 - 2 * k)
end
function Cups.plan(seed: number, round: number)
	local R = Cups.ROUNDS[math.clamp(round, 1, #Cups.ROUNDS)]
	local x = seed % 233280 -- a little generator of our own: the same everywhere, always
	local function dice() x = (x * 9301 + 49297) % 233280 return x / 233280 end
	for _ = 1, 3 do dice() end
	local start, was = math.floor(dice() * 3) + 1, 0
	local swaps, spot = {}, start
	for i = 1, R.n do
		local k = math.floor(dice() * 3) + 1
		if k == was then k = k % 3 + 1 end -- never the same two straight back: that looks like nothing happened
		was = k
		local a, b = PAIRS[k][1], PAIRS[k][2]
		if dice() < 0.5 then a, b = b, a end -- a goes in front
		swaps[i] = { a, b }
		if spot == a then spot = b elseif spot == b then spot = a end
	end
	return { start = start, swaps = swaps, each = R.each, shown = Cups.SHOWN + Cups.SHUT, long = Cups.SHOWN + Cups.SHUT + R.n * R.each, last = spot }
end
function Cups.at(plan, k: number, t: number)
	local u = math.max(0, t - plan.shown) / plan.each
	local spot, z, x, y = k, 0, k - 2, 0
	for i, s in plan.swaps do
		if u < i - 1 then break end
		local to = if spot == s[1] then s[2] elseif spot == s[2] then s[1] else nil
		if to then
			local w = math.min(1, u - (i - 1))
			local e = sm(0, 1, w)
			local side = if spot == s[1] then 1 else -1
			x = (spot - 2) + (to - spot) * e
			z = side * math.sin(e * math.pi) * (0.42 + 0.14 * math.abs(to - spot))
			y = 0.05 * math.sin(e * math.pi)
			if w < 1 then return x, y, z, side * math.sin(e * math.pi) * 0.2 end
			spot, x, z, y = to, to - 2, 0, 0
		end
	end
	return x, y, z, 0
end
-- how far a thimble is up: at the beginning the one with the luck in it, at the end the one that was chosen, and then the right one
function Cups.lift(plan, k: number, t: number, spot: number?, pick: number?, since: number?): number
	local open = if k == plan.start then sm(0.1, 0.5, t) * (1 - sm(Cups.SHOWN, plan.shown, t)) else 0
	if pick and since then
		if spot == pick then open = math.max(open, sm(0, Cups.UP, since)) end
		if spot == plan.last then open = math.max(open, sm(0.9, 0.9 + Cups.UP, since)) end
	end
	return open
end
return Cups
