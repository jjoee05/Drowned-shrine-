--!nonstrict
-- CAN HE BE SERVED AT ALL? Pure. Owner: day. Called by server/Game when the shop opens, when it is known what lies on the shelf. Measure: tools/day_fit. Test: tools/tests/day_kinds
-- Luck decides what a wand becomes (Shared/Luck), and people were chosen at dawn without looking: for a good third of them there was not one wand in the shop that did not blow up in their hands, and all one could do was
-- stand there until they went. The question of the day is WHICH wand, not whether there is one. So whoever wants what nobody here could give him wants something else today, that one of our wands is good for; each
-- has a wand of his own in it as long as there are enough. One in seven stays as he is: not everybody finds his wand, and that is a story too.
local Fit = { GOOD = 0.62, STAYS = 1 / 7 }
-- fit = { match(wand, want) → 0..1, wants = Wants.list, give = DayMix.give, regular(case) → { want ids } | nil }
function Fit.open(rng, cases: { any }, wands: { any }, chapter: number, fit): (number, number)
	local free, used, changed, n = {}, {}, 0, 0
	for _, w in wands do table.insert(free, w) end
	local function best(want)
		local b, m = nil, 0
		for _, w in free do
			local x = fit.match(w, want)
			if want.minGrade and (w.grade or 0) < want.minGrade then x -= 0.22 end
			if x > m then b, m = w, x end
		end
		return b, m
	end
	local function take(w) local i = table.find(free, w) if i then table.remove(free, i) end end
	local plain = {}
	for _, c in cases do
		if not (c.special or c.quick or c.collect or c.pair or c.alarm) then table.insert(plain, c) else used[c.want.id] = true end
	end
	-- first those who are right as they are: they keep their wish, and their wand
	local left = {}
	for _, c in plain do
		n += 1
		local w, m = best(c.want)
		if w and m >= Fit.GOOD and not used[c.want.id] then take(w) used[c.want.id] = true else table.insert(left, c) end
	end
	for _, c in left do
		if #free == 0 then break end
		if rng() < Fit.STAYS then continue end
		local own = fit.regular and fit.regular(c)
		local pick, score, wand = nil, 0, nil
		for _, want in fit.wants do
			if want.special or (want.chapter or 1) > chapter + 1 then continue end
			local w, m = best(want)
			if not w or m < Fit.GOOD then continue end
			local s = 1 + 0.4 * rng() + (if used[want.id] then 0 else 2) + (if (want.chapter or 1) <= chapter then 0.5 else 0) + (if own and table.find(own, want.id) then 0.8 else 0)
			if s > score then pick, score, wand = want, s, w end
		end
		if pick then
			if pick.id ~= c.want.id then fit.give(rng, c, pick) changed += 1 end
			used[pick.id] = true
			take(wand)
		end
	end
	return changed, n
end
-- a wedding: what two of our wands have in common, so that a pair can be found (Shared/DayKinds). Wood first, one sees it best
Fit.SAME = { { "wood", "wood" }, { "pattern", "shape" }, { "core", "heart" }, { "rune", "rune" } }
function Fit.alike(wands: { any }): (string?, string?)
	for _, q in Fit.SAME do
		local n = {}
		for _, w in wands do
			local v = w[q[1]]
			if v and v ~= "none" then
				n[v] = (n[v] or 0) + 1
				if n[v] >= 2 then return q[1], q[2] end
			end
		end
	end
	return nil, nil
end
-- and when the first of the two has chosen: what the other can still match. The thing they said, if there is one left with it; else whatever another of our wands has in common with this one; else the wood, and it is bad luck
function Fit.twinOf(wand: any, left: { any }, said: string?): (string, string)
	local function has(k) local v = wand[k] if not v or v == "none" then return false end for _, w in left do if w[k] == v then return true end end return false end
	if said and has(said) then for _, q in Fit.SAME do if q[1] == said then return q[1], q[2] end end end
	for _, q in Fit.SAME do if has(q[1]) then return q[1], q[2] end end
	return "wood", "wood"
end
return Fit
