--!nonstrict
-- THE CHAIN: how the steps of making one wand talk to each other. Pure (no Roblox globals), so Lune tests it. Owner: craftsteps (away).
-- One `work` record travels from the book to the label. Each step leaves something in it that the next step picks up, so a wand is one continuous piece of work
-- and not four games in a row: a gouge at the bench is a thin wall the core catches on, a crooked bore makes the core lean, a core that sits short makes a hasty
-- burn, a hasty burn makes an unsteady flick, and every slip is still on the wand when it lies on the maker's board.
-- The four scores that decide the grade (carve, core, bind, flick) are exactly what the four Sims return: the chain never changes them. It only passes on
-- SET-UP (how the next step starts) and MARKS (what stays visible).
--   Chain.order                                     the nine beats, in order
--   Chain.steps[id] = { station, cam, game?, seconds, does, passes }   station = the close-up map, cam = its camera marker, game = which Sim scores it (or nil)
--   Chain.new(design) → work                        design = { pattern, wood, core, rune, handle?, length? }
--   Chain.setup(work, id, Items?) → hints           what the view of step `id` should start from (all numbers 0..1 unless said)
--   Chain.result(work, id, r) → work                record what happened. r for carve {score, slips = {{x, kind}}}, bore {straight?}, core {score, hits?, depth?},
--                                                    bind {score, stalls?}, flick {score}; the others take {} (or nothing)
--   Chain.next(work) → id or nil                    the beat that comes now
--   Chain.finish(work) → { scores, marks, history }  scores go to the server as CraftDone; marks = {{step, at?, kind, text}}; history = one sentence for the label
--   Chain.book(want, known, Items, WandMath, opts?) → pages   the maker's book: which wands would suit what the customer asked for (see below)
local Chain = {}
Chain.order = { "choose", "carve", "bore", "core", "seal", "bind", "quench", "flick", "label" }
Chain.steps = {
	choose = { station = "Book", cam = "BookCam", seconds = 5, does = "Open the book at what they asked for, pick the wand, chalk its outline on the blank.", passes = "the outline to carve, and the order it is for" },
	carve = { station = "Bench", cam = "BenchTool", game = "carve", seconds = 11, does = "Cut the blank to the chalk line.", passes = "the shape, and every thin place the knife left" },
	bore = { station = "CoreBench", cam = "CoreSide", seconds = 4, does = "Stand it in the vice and bore it with the bit and brace.", passes = "how straight the hole runs" },
	core = { station = "CoreBench", cam = "CoreBore", game = "core", seconds = 9, does = "Feed the core down the bore, head first, while it fights.", passes = "how deep it sits, and its temper" },
	seal = { station = "CoreBench", cam = "CoreSide", seconds = 3, does = "A plug of wax, a thumb on it. The wood kicks once.", passes = "a live wand: two hands from now on" },
	bind = { station = "Forge", cam = "ForgeCam", game = "bind", seconds = 12, does = "Wake the furnace, then burn the rune into the grip.", passes = "how deep and how clean the rune is" },
	quench = { station = "Forge", cam = "ForgeCam", seconds = 3, does = "Into the bucket. Steam. The brass goes from orange to gold.", passes = "a finished wand that has not been asked anything yet" },
	flick = { station = "Inspect", cam = "InspectCam", game = "flick", seconds = 5, does = "Step back, hold it out, and flick in its own time.", passes = "what it is: the grade" },
	label = { station = "Inspect", cam = "InspectGrip", seconds = 3, does = "Tie on the label: its name, yours, and what it turned out to be.", passes = "stock" },
}
local function clamp(x, a, b) return math.max(a, math.min(b, x)) end
-- how a core carries itself into the furnace and the flick
local TEMPER = { none = "dull", feather = "light", whisker = "stubborn", whisker_given = "stubborn", unicorn_given = "calm", unicorn_taken = "skittish", serpent = "coiling",
	phoenix = "hot", dragon_cinder = "hot", dragon_cinder_given = "hot", dragon_tempest = "wild", dragon_tempest_given = "wild", dragon_pale = "cold", dragon_pale_given = "cold" }
Chain.TEMPER = TEMPER
function Chain.new(design)
	return { design = table.clone(design or {}), at = 1, scores = {}, marks = {}, carry = {}, done = {} }
end
function Chain.next(work) return Chain.order[work.at] end
local MADE = { -- what the games of today say about themselves (CraftLink.slips); the same words as there
	chatter = "Tool chatter, like a row of tiny steps.", bruised = "The core went in fighting, and remembers.", short = "The core sits short of the tip.",
	scorch = "A scorch where the iron rested too long.", hasty = "The rune was burnt in a hurry: pale at one end.", tear = "The coat tore once in the dipping, and was dipped again.",
	dent = "A dent by the grip, from a hammer that came too soon.", spill = "A drop of silver that went its own way.", rough = "The grip was finished by somebody in a hurry.",
}
local function mark(work, step, kind, text, at) table.insert(work.marks, { step = step, kind = kind, text = text, at = at }) end
function Chain.result(work, id, r)
	r = r or {}
	local c = work.carry
	if r.made then -- it knows itself what went wrong: nothing is guessed from the score
		for _, m in r.made do if MADE[m.kind] then mark(work, id, m.kind, MADE[m.kind], m.x) end end
	end
	if id == "carve" then
		local s = clamp(r.score or 0, 0, 1)
		work.scores.carve = s
		c.thin = {}
		for _, slip in r.slips or {} do
			local x = clamp(slip.x or 0.5, 0, 1)
			if slip.kind == "gouge" then
				table.insert(c.thin, x)
				mark(work, "carve", "gouge", "A gouge where the knife went in too far.", x)
			elseif slip.kind == "crack" then
				mark(work, "carve", "crack", "A hairline crack, glued and hoped over.", x)
				table.insert(c.thin, x)
			elseif slip.kind == "chatter" then
				mark(work, "carve", "chatter", "Tool chatter, like a row of tiny steps.", x)
			end
		end
		c.true_ = s
		c.live = r.made ~= nil -- nobody bores by hand in the games of today: no lean either
	elseif id == "bore" then
		-- an untrue shape will not stand straight in the vice, and each thin place pulls the bit
		local guess = 0.5 + 0.5 * (c.true_ or 0.6) - 0.07 * #(c.thin or {})
		c.straight = clamp(r.straight or guess, 0.1, 1)
		if c.straight < 0.55 and not c.live then mark(work, "bore", "lean", "The bore runs a little to one side.") end
	elseif id == "core" then
		local s = clamp(r.score or 0, 0, 1)
		work.scores.core = s
		c.seat = clamp(r.depth or (0.55 + 0.45 * s), 0, 1)
		c.hits = r.hits or 0
		if c.seat < 0.75 and not r.made then mark(work, "core", "short", "The core sits short of the tip.", 1 - c.seat) end
		if c.hits >= 4 and not r.made then mark(work, "core", "bruised", "The core went in fighting, and remembers.") end
	elseif id == "bind" then
		local s = clamp(r.score or 0, 0, 1)
		work.scores.bind = s
		c.burn = s
		if s < 0.5 and not r.made then mark(work, "bind", "hasty", "The rune was burnt in a hurry: pale at one end.") end
		if (r.stalls or 0) >= 2 then mark(work, "bind", "scorch", "A scorch where the iron rested too long.") end
	elseif id == "flick" then
		work.scores.flick = clamp(r.score or 0, 0, 1)
	end
	work.done[id] = true
	if Chain.order[work.at] == id then work.at += 1 end
	return work
end
function Chain.setup(work, id, Items)
	local d, c = work.design, work.carry
	local pat = Items and Items.pattern and Items.pattern[d.pattern or "twig"] or nil
	if id == "choose" then
		return { pattern = d.pattern, wood = d.wood, core = d.core, rune = d.rune }
	elseif id == "carve" then
		return { pattern = d.pattern, turns = pat and pat.turns or 1, wood = d.wood }
	elseif id == "bore" then
		return { wobble = 1 - (c.true_ or 0.6), thin = c.thin or {} }
	elseif id == "core" then
		-- lean: how far from the middle the core's head starts (0 = dead centre). snag: depths (0 = mouth, 1 = tip) where the wall is thin and a touch costs more
		local snag = {}
		for _, x in c.thin or {} do table.insert(snag, 1 - x) end
		return { core = d.core, lean = 0.35 * (1 - (c.straight or 0.8)), snag = snag }
	elseif id == "seal" then
		return { short = 1 - (c.seat or 1) }
	elseif id == "bind" then
		local t = TEMPER[d.core or "none"] or "dull"
		-- what the furnace makes of it: a hot core makes it eager, a cold one makes it sulk, a wild one makes it gulp
		return { rune = d.rune, temper = t, grip = pat and pat.grip or d.handle, eager = t == "hot", gulps = if t == "wild" then 4 elseif t == "cold" then 1 else 2,
			sulky = t == "cold" or t == "stubborn", depth = c.seat or 1 }
	elseif id == "quench" then
		return { metal = pat ~= nil and (pat.grip == "brass" or pat.grip == "carved"), burn = c.burn or 0 }
	elseif id == "flick" then
		-- a deep clean rune over a well-seated core beats steadily; anything less wanders
		return { core = d.core, steady = clamp(0.5 * (c.burn or 0.6) + 0.5 * (c.seat or 0.8), 0, 1) }
	elseif id == "label" then
		return { marks = work.marks }
	end
	return {}
end
function Chain.finish(work)
	local parts = {}
	for _, m in work.marks do table.insert(parts, m.text) end
	local history = if #parts == 0 then "Made without a slip." elseif #parts == 1 then parts[1] else parts[1] .. " " .. parts[#parts]
	return { scores = table.clone(work.scores), marks = work.marks, history = history }
end
-- THE MAKER'S BOOK. A customer asks for a kind of wand ("something gentle, for healing"). The book opens at that wish and shows, best first, the wands this shop
-- could make for it: one page per pattern it has learned, with the wood and core that suit the wish best out of what is in stock, how well it would fit, and why.
-- Patterns not learned yet are there too, as torn pages with the hint of how they are found.
--   want = a Wants entry { aff, temper, minGrade? }.  known = flags.patterns ({[id] = day}) or nil for "everything with art".
--   opts = { stock = {[materialId] = n} (nil = anything), skill = 0.8 (how well the maker usually does), max = 6 }
--   page = { pattern, name, maker?, wood, core, rune, fit 0..1, grade, tier, why = {lines}, locked = false }  |  { pattern, name = "?", locked = true, hint }
local AFFS = { "care", "power", "precision", "luck", "nature", "mischief" }
local function dot(a, b)
	local s = 0
	for _, k in AFFS do s += (a and a[k] or 0) * (b and b[k] or 0) end
	return s
end
function Chain.book(want, known, Items, WandMath, opts)
	opts = opts or {}
	local skill = opts.skill or 0.8
	local pages, locked = {}, {}
	local function have(id) return opts.stock == nil or id == "none" or (opts.stock[id] or 0) > 0 end
	for _, pat in Items.patterns do
		local learned = if known then known[pat.id] ~= nil else pat.art == true
		if not learned or pat.art == false then
			table.insert(locked, { pattern = pat.id, name = "?", locked = true, row = pat.rowName, hint = pat.how or pat.learnText or "Not learned yet." })
			continue
		end
		-- every wood and core in stock that this pattern can be made of, best first (a plainer one wins a near tie: the book does not send a dragon to light a candle)
		local cands = {}
		local m = Items.materials
		for _, wood in Items.woods do
			if Items.holds(wood, pat.id) and have(wood) then
				for _, core in Items.cores do
					if have(core) then
						local fit = dot(want.aff, pat.aff) + dot(want.aff, m[wood] and m[wood].aff) + dot(want.aff, m[core] and m[core].aff)
						if type(want.temper) == "number" then fit -= 0.5 * math.abs(want.temper - ((m[wood] and m[wood].temper or 0) + (m[core] and m[core].temper or 0) + (pat.temper or 0))) end
						local dear = 0.04 * ((m[wood] and m[wood].tier or 1) + (m[core] and m[core].tier or 1))
						table.insert(cands, { score = fit - dear, wood = wood, core = core })
					end
				end
			end
		end
		table.sort(cands, function(x, y) if x.score ~= y.score then return x.score > y.score end if x.wood ~= y.wood then return x.wood < y.wood end return x.core < y.core end)
		if #cands > 0 then table.insert(pages, { pattern = pat.id, name = pat.name, maker = pat.maker, rune = "none", locked = false, why = {}, cands = cands, row = pat.row or 1 }) end
	end
	-- one recipe per page, and no two pages the same wood and core while there is another that would do: the book offers choices, not one answer four times
	local used = {}
	local function fill(page, c)
		page.wood, page.core = c.wood, c.core
		local mm = Items.materials
		page.cost = (mm[c.wood] and mm[c.wood].tier or 1) + (mm[c.core] and mm[c.core].tier or 1) + page.row
		page.fit = clamp(c.score / 3, 0, 1)
		local ok, wand = pcall(WandMath.make, { wood = c.wood, core = c.core, rune = "none", pattern = page.pattern, scores = { carve = skill, core = skill, bind = skill, flick = skill }, maker = "" })
		if ok and type(wand) == "table" then
			page.grade, page.tier = wand.grade, wand.tier
			local ok2, f = pcall(WandMath.match, wand, want)
			if ok2 and type(f) == "number" then page.fit = clamp(f, 0, 1) end
		end
	end
	for _, page in pages do fill(page, page.cands[1]) end
	local function order(a, b)
		local fa, fb = math.floor(a.fit * 10 + 0.5), math.floor(b.fit * 10 + 0.5) -- near enough is equal; then the cheaper page first
		if fa ~= fb then return fa > fb end
		if a.cost ~= b.cost then return a.cost < b.cost end
		return a.pattern < b.pattern
	end
	table.sort(pages, order)
	local out = {}
	for i = 1, math.min(#pages, opts.max or 6) do
		local page = pages[i]
		for j = 1, math.min(#page.cands, 6) do
			local c = page.cands[j]
			if not used[c.wood .. "+" .. c.core] and (j == 1 or c.score >= page.cands[1].score - 0.6) then
				if j > 1 then fill(page, c) end
				break
			end
		end
		used[page.wood .. "+" .. page.core] = true
		if want.minGrade and page.grade and page.grade < want.minGrade then table.insert(page.why, "They are fussy. This may not be good enough for them.") end
		page.cands, page.row = nil, nil
		table.insert(out, page)
	end
	table.sort(out, order) -- swapping a recipe can change the fit
	for _, l in locked do table.insert(out, l) end
	return out
end
return Chain
