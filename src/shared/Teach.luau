--!nonstrict
-- A MASTER TAKES AN APPRENTICE (talk/11_GUILD_HALL.md, change 3). Pure. Owner: hands. The ranks are Shared/GuildRank (craft).
-- A bond between two saves, one each: save.guild.teach = { who = uid, name, as = "master" | "apprentice" (what the OTHER one is to me), since = unix time }
--   Teach.may(rankA, rankB) → "takes" (A may take B on) | "learns" (A may ask B) | nil
--   Teach.bind(saveA, saveB, a, b, ranks, now, id) → newA, newB | nil     a, b = { uid, name }. Whole new saves, the old ones untouched (as Shared/TradeRules does it)
--   Teach.of(save, rank?) → the bond that counts | nil        an apprentice who has become a Maker has learnt it: his bond is over by itself
--   Teach.part(save, now) → new save without it
--   Teach.bonus(hostSave, helperUid) → 1 | MORE                both are better paid when one works in the other's shop
-- One bond each. A new one takes the place of the old one: nobody is tied to somebody who never comes back.
local Teach = { MORE = 1.25, MAKER = 3, MASTER = 4 }
local function copy(t) if type(t) ~= "table" then return t end local r = {} for k, v in t do r[k] = copy(v) end return r end
function Teach.may(a: number?, b: number?): string?
	if not a or not b then return nil end
	if a >= Teach.MASTER and b < Teach.MAKER then return "takes" end
	if b >= Teach.MASTER and a < Teach.MAKER then return "learns" end
	return nil
end
function Teach.of(save: any, rank: number?): any
	local t = save and type(save.guild) == "table" and save.guild.teach
	if type(t) ~= "table" or type(t.who) ~= "string" then return nil end
	if t.as == "master" and rank and rank >= Teach.MAKER then return nil end
	return t
end
function Teach.bind(saveA, saveB, a, b, ranks, now: number, id: string): (any, any)
	local how = Teach.may(ranks[1], ranks[2])
	if not how or a.uid == b.uid or not saveA or not saveB then return nil, nil end
	local na, nb = copy(saveA), copy(saveB)
	na.guild, nb.guild = na.guild or {}, nb.guild or {}
	na.guild.teach = { who = b.uid, name = b.name, as = if how == "takes" then "apprentice" else "master", since = math.floor(now) }
	nb.guild.teach = { who = a.uid, name = a.name, as = if how == "takes" then "master" else "apprentice", since = math.floor(now) }
	na.lastTrade, nb.lastTrade = id, id -- two saves and one pen: server/HallSaves writes it like a trade, for both or for neither
	return na, nb
end
function Teach.part(save: any): any
	local n = copy(save)
	if n.guild then n.guild.teach = nil end
	return n
end
function Teach.bonus(save: any, uid: string): number
	local t = Teach.of(save)
	return if t and t.who == uid then Teach.MORE else 1
end
return Teach
