--!nonstrict
-- GUILD RANK, the rules (talk/11_GUILD_HALL.md, change 3). Pure: no Roblox globals. Owner: craft. How it looks: UI/RankLook, UI/RankUp, client/RankView (hands).
--   R.of(save) -> { n = 1..5, name, points, next = { name, at, left, share = 0..1, hint } | nil, from = { shop, sales, nights, duels, found, orders, helped } }
--        save = server/Economy.collect() or a save in the hall. Everything is read from what is already saved, so it is right for old saves on the first day and there is nothing to keep in step.
--   R.teach(a, b) -> bool        a Master and an Apprentice (either way round) in one shop: both are better paid (R.teachPay on top)
-- What counts (each only ever grows, so nobody falls a rank):
--   the shop's step; wands sold (the first ones count most); each night job won for the first time, and a little for coming back; duels; each of the thirteen makers whose lamp is lit (flags.makers, the same the shields in the hall read: Shared/HallShields);
--   the Guild's orders (Shared/Commissions); days and nights worked in other people's shops (flags.mailN, the pay letters taken in: server/Helpers)
local R = {}
R.NAME = { "Apprentice", "Journeyman", "Maker", "Master", "Grand Master" }
R.AT = { 0, 40, 110, 230, 420 }
R.SHOP = { 0, 10, 25, 45, 70, 100 }
R.NIGHT, R.AGAIN, R.AGAINS, R.DUEL, R.DUELS, R.FOUND, R.SHOPS, R.HELP, R.HELPS = 12, 1, 5, 3, 10, 3, 13, 2, 60
R.teachPay = 0.15
local JOBS = { "oak", "wood", "bridge", "glade", "church", "cliffs", "dragon", "finale" }
local function num(x) return if type(x) == "number" and x == x and x > 0 then math.floor(math.min(x, 1e6)) else 0 end
function R.of(save)
	save = if type(save) == "table" then save else {}
	local flags = if type(save.flags) == "table" then save.flags else {}
	local won = if type(flags.missions) == "table" then flags.missions else {}
	local guild = if type(save.guild) == "table" then save.guild else {}
	local from = { shop = R.SHOP[math.max(1, math.min(6, num(save.stage)))], sales = math.floor(6 * math.sqrt(num(flags.sold))), nights = 0, duels = R.DUEL * math.min(R.DUELS, num(flags.duels)), found = 0, orders = num(guild.rank), helped = R.HELP * math.min(R.HELPS, num(flags.mailN)) }
	local fresh = nil
	for _, id in ipairs(JOBS) do
		local n = if type(won[id]) == "table" then num(won[id].n) else 0
		if n > 0 then from.nights = from.nights + R.NIGHT + R.AGAIN * math.min(R.AGAINS, n - 1) else fresh = fresh or id end
	end
	local shops = 0
	local makers = if type(flags.makers) == "table" then flags.makers else {}
	for i = 1, R.SHOPS do if makers["m" .. i] then shops = shops + 1 end end
	from.found = R.FOUND * math.min(R.SHOPS, shops)
	local points = from.shop + from.sales + from.nights + from.duels + from.found + from.orders + from.helped
	local n = 1
	for i, at in ipairs(R.AT) do if points >= at then n = i end end
	local r = { n = n, name = R.NAME[n], points = points, from = from }
	if n < #R.AT then
		local hint = if num(save.stage) < 6 then "A bigger shop counts for most." elseif fresh then "There is a night job you have not won yet." else "Fill the Guild's orders."
		r.next = { name = R.NAME[n + 1], at = R.AT[n + 1], left = R.AT[n + 1] - points, share = (points - R.AT[n]) / (R.AT[n + 1] - R.AT[n]), hint = hint }
	end
	return r
end
-- FOR THE OWNER'S TEST MODE ONLY (Jamie, 2 Jan 14:09). Both give back a COPY; the save that is handed in is never touched
--   R.lift(save) → a copy one rank higher, its name   | nil at the top
--   R.be(save, n) → a copy that is exactly of rank n: his wands and coins, but a small shop and no deeds
local function copy(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end
function R.lift(save)
	local now = R.of(save)
	if not now.next then return nil end
	local new = copy(save)
	new.guild = copy(type(save.guild) == "table" and save.guild or {})
	new.guild.rank = num(new.guild.rank) + now.next.left
	return new, now.next.name
end
function R.be(save, n)
	local new = copy(save)
	new.stage = 1
	new.flags = copy(type(save.flags) == "table" and save.flags or {})
	for _, k in ipairs({ "missions", "sold", "duels", "makers" }) do new.flags[k] = nil end
	for k in pairs(copy(new.flags)) do if type(k) == "string" and string.find(k, "^mail") then new.flags[k] = nil end end
	new.guild = copy(type(save.guild) == "table" and save.guild or {})
	new.guild.rank = R.AT[math.max(1, math.min(#R.AT, n))]
	return new
end
function R.teach(a, b) return (a >= 4 and b == 1) or (b >= 4 and a == 1) end
return R
