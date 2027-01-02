--!nonstrict
-- WHERE A WAND HAS BEEN: its maker, what it is made of, the slips of its making, and everybody who has owned it since (old PM's list, 2 Jan 08:21: "a wand's history card"). Pure. Owner: craft.
--   S.passed(wand, from, to, now)   on the wand itself, when it changes hands at the trading table (TradeRules.change). wand.owners = { { name, at = day number } }, the first being whoever gave it away first
--   S.owners(wand) -> n             how many hands it has been through, the first owner too
--   S.lines(wand) -> { { kind = "maker"|"made"|"slips"|"owner"|"more", text } }   what the card says, top to bottom
-- At most S.MAX owners are kept: the first and the latest. wand.lost = how many between them were dropped.
local Mark = require("./GuildMark")
local S = {}
S.MAX = 8
local MONTH = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
function S.date(day: number): string -- days since 1970 to "2 January" (Howard Hinnant's civil_from_days)
	local z = math.floor(day) + 719468
	local doe = z % 146097
	local yoe = math.floor((doe - math.floor(doe / 1460) + math.floor(doe / 36524) - math.floor(doe / 146096)) / 365)
	local doy = doe - (365 * yoe + math.floor(yoe / 4) - math.floor(yoe / 100))
	local mp = math.floor((5 * doy + 2) / 153)
	return (doy - math.floor((153 * mp + 2) / 5) + 1) .. " " .. MONTH[if mp < 10 then mp + 3 else mp - 9]
end
local function word(x) return if type(x) == "string" and x ~= "" then string.sub(x, 1, 40) else "somebody" end
function S.passed(wand, from, to, now: number)
	local o = if type(wand.owners) == "table" then wand.owners else {}
	local day = math.floor(now / 86400)
	if #o == 0 then table.insert(o, { name = word(from) }) end
	if o[#o].name ~= word(to) then table.insert(o, { name = word(to), at = day }) end
	while #o > S.MAX do
		table.remove(o, 2)
		wand.lost = (tonumber(wand.lost) or 0) + 1
	end
	wand.owners = o
	return wand
end
function S.owners(wand): number return math.max(1, (if type(wand.owners) == "table" then #wand.owners else 0) + (tonumber(wand.lost) or 0)) end
function S.lines(wand)
	local out = {}
	local function add(kind, text) table.insert(out, { kind = kind, text = text }) end
	local by = Mark.of(wand)
	add("maker", string.upper(string.sub(by, 1, 1)) .. string.sub(by, 2))
	local made = string.match(wand.history or "", "^[^%.]+")
	if made then add("made", made) end
	if type(wand.marks) == "table" then
		for _, m in ipairs(wand.marks) do if type(m.text) == "string" then add("slips", m.text) end end
		if #wand.marks == 0 then add("slips", "Made without a slip.") end
	end
	local o = if type(wand.owners) == "table" then wand.owners else {}
	for i, w in ipairs(o) do
		if i == 1 then
			if w.name ~= wand.maker then add("owner", "First kept by " .. word(w.name)) end
		else
			if i == 2 and (tonumber(wand.lost) or 0) > 0 then add("more", wand.lost .. (if wand.lost == 1 then " other" else " others") .. " between") end
			add("owner", word(w.name) .. (if type(w.at) == "number" then ", since " .. S.date(w.at) else ""))
		end
	end
	return out
end
return S
