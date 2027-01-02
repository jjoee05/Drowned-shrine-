--!nonstrict
-- WHAT OUR ROAD GROWS (talk/11, change 2: a reason to trade). Pure. Owner: nights. Test: tools/tests/night_road.
-- Every account has two woods and two cores that turn up more often on its walks and quiet nights, one of each early and one late; the rest turn up less often, never never. Chosen by the account, for good.
-- Why that matters: wands are luck (Shared/Luck), and a cupboard with MANY KINDS in it is what lifts luck. So what one is short of is worth having, and a friend's road has it.
--   Road.of(userId) → { woods = { early, late }, cores = { early, late } }      Road.list(list, road, stage) → the same kind of list as Balance.forage, weighed for this road
--   Road.pick(list, road, stage, r) → material id, r = 0..1      Road.words(road) → "birch and yew", "owl feather and drowned serpent scale"
-- The server keeps it in flags.road, so that the client and the Guild Hall can read it in the save (server/Stroll).
local Items = require("./Items")
local Road = { MORE = 2.5, LESS = 0.6, GUEST = 1.6, CORE = 0.45 }
local EARLY, LATE = { "ash", "oak", "birch", "willow" }, { "yew", "stormpine", "emberwood", "ghostwood" }
local CORE1, CORE2 = { "feather", "whisker" }, { "serpent", "unicorn_taken", "dragon_cinder", "dragon_tempest", "dragon_pale" } -- only what may be traded: what was given stays (Shared/TradeRules)
local function mix(n, k) -- a number from a number, the same on every machine
	n = (n % 2147483647 + k * 7919) % 2147483647
	for _ = 1, 3 do n = (n * 48271 + 11) % 2147483647 end
	return n
end
function Road.of(id: number)
	id = math.abs(math.floor(tonumber(id) or 1))
	local function one(l, k) return l[mix(id, k) % #l + 1] end
	return { woods = { one(EARLY, 1), one(LATE, 2) }, cores = { one(CORE1, 3), one(CORE2, 4) } }
end
local function good(road) return type(road) == "table" and type(road.woods) == "table" and type(road.cores) == "table" end
function Road.list(list, road, stage)
	if not good(road) then return list end
	local r, seen = {}, {}
	for _, e in list do
		local m = Items.materials[e[1]]
		local ours = table.find(road.woods, e[1]) or table.find(road.cores, e[1])
		local k = if ours then Road.MORE elseif m and (m.kind == "wood" or m.kind == "core") and e[1] ~= "twig" then Road.LESS else 1
		table.insert(r, { e[1], e[2] * k })
		seen[e[1]] = true
	end
	for _, l in { road.woods, road.cores } do -- and it grows where others of its kind do not: as soon as the shop is big enough to have heard of it
		for _, id in l do
			local m = Items.materials[id]
			if m and not seen[id] and m.tier <= stage then table.insert(r, { id, if m.kind == "core" then Road.CORE else Road.GUEST }) end
		end
	end
	return r
end
function Road.pick(list, road, stage, r)
	local l, sum = Road.list(list, road, stage or 1), 0
	for _, e in l do sum += e[2] end
	r = math.clamp(r, 0, 0.999999) * sum
	for _, e in l do
		r -= e[2]
		if r < 0 then return e[1] end
	end
	return l[#l][1]
end
local function two(l) local t = {} for _, id in l do local m = Items.materials[id] table.insert(t, m and string.lower(m.name) or id) end return table.concat(t, " and ") end
function Road.words(road) if not good(road) then return nil end return two(road.woods), two(road.cores) end
return Road
