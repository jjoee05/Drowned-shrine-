--!nonstrict
-- Which wand patterns the shop has learned. Kept in flags.patterns = {[id] = day}, so it is saved with everything else. Owner: crafting.
-- Patterns.check(quiet?) looks at what the shop has done and hands out whatever is earned; call it as often as you like. Patterns.known(id)
-- Everything is worked out from facts that are saved anyway (sales, catches, night jobs, stage), so an old save gets what it deserves, and a pattern whose
-- model arrives in a later update is handed out the first time the shop opens again.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Items = require(Shared.Items)
local State = require("./State")
local Patterns = {}
local D = State.data
function Patterns.known(id: string): boolean
	local p = Items.pattern[id]
	return p ~= nil and p.art and (D.flags.patterns or {})[id] ~= nil
end
function Patterns.check(quiet: boolean?): { string }
	local f = D.flags
	f.patterns = f.patterns or {}
	local new = {}
	for _, p in Items.patterns do
		if p.art and not f.patterns[p.id] and Items.patternEarned(p, f, D.stage, { day = D.day, cart = Items.cart(D.upgrades) }) then
			f.patterns[p.id] = math.max(1, D.day)
			table.insert(new, p.id)
		end
	end
	if #new == 0 then return new end
	State.patch({ flags = f })
	if quiet or D.day <= 1 then return new end -- not on the first day: nobody knows yet what a pattern is
	for _, id in new do
		local p = Items.pattern[id]
		if next(p.learn) then Net.all("Toast", { text = if p.maker then `A new pattern to carve: {p.name}, by {p.maker}.` else `A new pattern to carve: {p.name}.`, tone = "good", icon = "wand", pattern = id }) end
	end
	return new
end
-- a save from before patterns: no list at all
function Patterns.restore(old: boolean)
	local f = D.flags
	if not f.fine then
		for _, w in D.wands do if (w.grade or 0) >= 60 then f.fine = true end end
		for _, r in D.records do if r.tier == "Fine" or r.tier == "Superb" or r.tier == "Masterpiece" then f.fine = true end end
	end
	local n = #Patterns.check(true)
	if old and n > 1 then
		Net.all("Toast", { text = `Somebody has been tidying. {n} old patterns were behind the shelf.`, tone = "good", icon = "wand" })
	end
end
return Patterns
