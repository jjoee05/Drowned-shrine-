--!nonstrict
-- NO TWO PEOPLE IN A DAY WANT THE SAME THING, as long as there are enough things to want; and never two in a row. Pure. Owner: day. Called by server/Game planDay. Test: tools/tests/away_day
-- Measured before this (30 Dec, six games of six days): 39 % asked for something already asked for that day, 21 % for the same as the one just in front of them.
--   Mix.spread(rng, cases, chapter, was) → { [want id] = true } of today, to be handed back tomorrow as `was` (yesterday's wishes come last)
local Util = require("./Story/Util")
local Wants = require("./Story/Wants")
local Regulars = require("./Story/Regulars")
local DayLines = require("./DayLines")
local Mix = {}
function Mix.give(rng, c, w) -- this customer wants that instead, and says so
	c.want = w
	if c.muffled then return end -- a fog day: he wants something else now, and it is still only "Mmf"
	c.wantLine = Util.fill(DayLines.of(rng, "want_" .. w.id, w.lines), c.vars or {})
	if c.wish then c.wantLine ..= " " .. Wants.wish(rng, c.wish) end
	for i = #(c.questions or {}), 1, -1 do
		local q = c.questions[i]
		if q.id == "for" then
			local others = {}
			for _, l in w.lines do local s = Util.fill(l, c.vars or {}) if string.sub(c.wantLine, 1, #s) ~= s then table.insert(others, s) end end
			if #others > 0 then q.answer = Util.pick(rng, others) else table.remove(c.questions, i) end
		end
	end
end
function Mix.spread(rng, cases, chapter: number, was: any?): any
	local used, last = {}, nil
	for _, c in cases do if c.special ~= nil then used[c.want.id] = true end end -- an order cannot be moved
	for _, c in cases do
		if c.special == nil and (used[c.want.id] or was and was[c.want.id]) then
			local r = c.regular and Regulars.byId and Regulars.byId[c.regular]
			local best, score = {}, -1
			for _, w in Wants.list do
				if w.special or (w.chapter or 1) > chapter + 1 then continue end
				local s = (if used[w.id] then 0 else 8) + (if w.id == last then 0 else 4) + (if was and was[w.id] then 0 else 2) + (if (w.chapter or 1) <= chapter then 1 else 0) + (if r and table.find(r.wants, w.id) then 1.5 else 0)
				if s > score then best, score = { w }, s elseif s == score then table.insert(best, w) end
			end
			local w = Util.pick(rng, best)
			if w and w.id ~= c.want.id then Mix.give(rng, c, w) end
		end
		used[c.want.id] = true
		last = c.want.id
	end
	return used
end
return Mix
