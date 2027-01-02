--!nonstrict
-- Between the bench and the chain (pure: no Roblox globals). Owner: crafting.
-- The four games speak in events, CraftChain speaks in results. This file translates, and it is also what the server trusts when marks come in from a client.
--   Link.new() -> log                       one per game
--   Link.hear(log, id, event, sim)          call for every event a game sends
--   Link.result(log, id, score, sim, extra?) -> r   what to hand to Chain.result. extra = a view's own list of slips ({{x, kind}}), used instead of ours
--   Link.after[id]                          the short beat shown once game `id` is over (carve -> bore, core -> seal, bind -> quench, flick -> label)
--   Link.clean(marks, steps) -> marks       server side: at most 6, known kinds, only for the steps this player really did, place 0..1, OUR words and never the client's
--   Link.merge(list) -> marks               several makers: in the order the wand was made, at most 6
--   Link.mend(wands)                        old saves: takes off the gouges that were only knots
--   Link.history(marks) -> one sentence for the label
local Link = {}
Link.max = 6
Link.after = { carve = "bore", core = "seal", bind = "quench", flick = "label" }
Link.rank = { carve = 1, bore = 2, core = 3, seal = 4, bind = 5, quench = 6, flick = 7, label = 8 }
-- kind = { step it belongs to, whose hands (the game before it), what the label says }. The words must equal those in CraftChain (the test compares them).
Link.kinds = {
	gouge = { step = "carve", by = "carve", text = "A gouge where the knife went in too far." },
	crack = { step = "carve", by = "carve", text = "A hairline crack, glued and hoped over." },
	chatter = { step = "carve", by = "carve", text = "Tool chatter, like a row of tiny steps." },
	lean = { step = "bore", by = "carve", text = "The bore runs a little to one side." },
	short = { step = "core", by = "core", text = "The core sits short of the tip." },
	bruised = { step = "core", by = "core", text = "The core went in fighting, and remembers." },
	hasty = { step = "bind", by = "bind", text = "The rune was burnt in a hurry: pale at one end." },
	scorch = { step = "bind", by = "bind", text = "A scorch where the iron rested too long." },
	tear = { step = "bind", by = "bind", text = "The coat tore once in the dipping, and was dipped again." },
	dent = { step = "bind", by = "bind", text = "A dent by the grip, from a hammer that came too soon." },
	spill = { step = "bind", by = "bind", text = "A drop of silver that went its own way." },
	rough = { step = "bind", by = "bind", text = "The grip was finished by somebody in a hurry." },
}
function Link.new() return { slips = {}, caught = 0 } end
-- The games of today (Shared/CraftPlay, CraftCarve, CraftTasks) know themselves what went wrong in them: they have a kind, the old ones have none.
-- Only what the player did wrong: that there IS a knot in the wood is no slip (until 2 Jan every wand with a knot was called gouged, and every wood has one)
local CORE = { catch = true, tug = true, weave = true, charm = true, rebirth = true, heart = true }
function Link.slips(log, g, score)
	local out = {}
	local k = g.kind
	if k == "carve" then
		local rough, smooth = log.rough or 0, log.smooth or 0
		if rough > 6 and rough > 0.3 * (rough + smooth) then out[1] = { kind = "chatter" } end
	elseif CORE[k] then
		if score < 0.5 or (g.kicks or 0) >= 3 then out[1] = { kind = "bruised" } end
		if k == "catch" and (g.cap or 1) < 0.3 then table.insert(out, { kind = "short" }) end
	elseif k == "brand" then
		if g.scorch then out[1] = { kind = "scorch" } elseif (g.lift or 1) < 0.7 then out[1] = { kind = "hasty" } end
	elseif k == "dip" then
		if (log.tears or 0) > 0 then out[1] = { kind = "tear" } end
	elseif k == "collar" then
		if (g.miss or 0) >= 2 then out[1] = { kind = "dent" } end
	elseif k == "silver" then
		if (g.spill or 0) >= 2 then out[1] = { kind = "spill" } end
	elseif k == "amber" or k == "spiral" then
		if score < 0.5 then out[1] = { kind = "rough" } end
	end
	return out
end
function Link.hear(log, id, e, sim)
	if sim and sim.kind then
		if e.kind == "chatter" then log.rough = (log.rough or 0) + 1 elseif e.kind == "shave" then log.smooth = (log.smooth or 0) + 1 elseif e.kind == "tear" then log.tears = (log.tears or 0) + 1 end
	elseif id == "carve" then
		local x = math.max(0, math.min(1, sim and sim.x or 0.5))
		if e.kind == "crack" then
			table.insert(log.slips, { x = x, kind = "crack" })
		elseif e.kind == "knot" then
			table.insert(log.slips, { x = x, kind = "gouge" })
		end
	elseif id == "bind" and e.kind == "caught" then
		log.caught = log.caught + 1
	end
end
function Link.result(log, id, score, sim, extra)
	if sim and sim.kind then return { score = score, made = Link.slips(log, sim, score) } end
	if id == "carve" then return { score = score, slips = extra or log.slips } end
	-- a core that never reached the end sits as deep as it got; one that did sits as well as it was handled
	if id == "core" then return { score = score, hits = sim and sim.hits or 0, depth = if sim and sim.failed then sim.depth else nil } end
	if id == "bind" then return { score = score, stalls = log.caught } end
	return { score = score }
end
local function place(v)
	if type(v) ~= "number" or v ~= v then return nil end
	return math.floor(math.max(0, math.min(1, v)) * 1000 + 0.5) / 1000
end
function Link.clean(marks, steps)
	local out = {}
	if type(marks) ~= "table" then return out end
	for i = 1, 24 do -- never walk a long list somebody made up
		local m = marks[i]
		if m == nil or #out >= Link.max then break end
		local k = if type(m) == "table" and type(m.kind) == "string" then Link.kinds[m.kind] else nil
		if k and table.find(steps, k.by) then table.insert(out, { step = k.step, kind = m.kind, text = k.text, at = place(m.at) }) end
	end
	return out
end
function Link.merge(list)
	local all = {}
	for _, l in ipairs(list) do for _, m in ipairs(l) do table.insert(all, { m = m, n = #all }) end end
	table.sort(all, function(a, b)
		local x, y = Link.rank[a.m.step] or 9, Link.rank[b.m.step] or 9
		if x ~= y then return x < y end
		return a.n < b.n
	end)
	local out = {}
	for i = 1, math.min(Link.max, #all) do out[i] = all[i].m end
	return out
end
-- Until 2 Jan every knot in the wood was written down as a gouge, always at exactly the middle (0.5): taken off the wands of old saves. A real one lies where the knife was
function Link.mend(wands)
	for _, w in pairs(if type(wands) == "table" then wands else {}) do
		if type(w) == "table" and type(w.marks) == "table" then
			local keep, n = {}, 0
			for _, m in ipairs(w.marks) do if type(m) == "table" and m.kind == "gouge" and m.at == 0.5 then n = n + 1 else keep[#keep + 1] = m end end
			if n > 0 then w.marks = keep end
		end
	end
end
function Link.history(marks)
	if #marks == 0 then return "Made without a slip." end
	if #marks == 1 then return marks[1].text end
	return marks[1].text .. " " .. marks[#marks].text
end
return Link
