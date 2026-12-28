--!nonstrict
-- Makes one customer: who they are, what they want, what they answer, and what is odd about them. Pure. Owner: core.
-- case = {id, name, first, kind, special?, guilty, cover, sign?, want={id,text,aff,temper,minGrade,budgetMul,lines,thanks}, wantLine, greeting, budget, look (table), vars,
--   papers, honestPapers, questions={{id,text,answer,clue?=index}}, clues={{id,channel,sign,strength,text,why,private,tells?,question?,truth=bool}}, tells={names visible at once}}
-- A Hushed customer: 2..4 clues with truth=true, at least two of them share a sign, at least two can be found with what the shop owns.
-- An innocent: at most one clue, truth=false, worded as something with a harmless reason.
local Balance = require("./Balance")
local Items = require("./Items")
local Util = require("./Story/Util")
local Wants = require("./Story/Wants")
local Covers = require("./Story/Covers")
local Clues = require("./Story/Clues")
local Papers = require("./Story/Papers")
local CaseGen = {}
CaseGen.looks = nil :: any -- the server puts Shared.Looks here (people owner); without it Looks are built from the cover's hints
local num, int, pick, shuffle, fill = Util.num, Util.int, Util.pick, Util.shuffle, Util.fill
local WISHES = { "In the {shape} shape, if you know it.", "I had my heart set on a {shape}. I'll manage without.", "My aunt had a {shape}. If there's one about, I'd pay a little more." }
local FREE = { look = true, talk = true, wandtest = true }
-- sights that suit the innocent look-alike's own words just as well, so that seeing one settles nothing (the others are only ever drawn on the Hushed: see docs/drafts/ANOMALY.md)
local SHARED_TELLS = { FrostBreath = true, MothCloak = true }
function CaseGen.channels(stage: number): { [string]: boolean }
	local r = table.clone(FREE)
	for _, id in Items.toolsFor(stage) do r[id] = true end
	return r
end
local function upTo(list, chapter)
	local r = {}
	for _, e in list do
		if (e.chapter or 1) <= chapter then table.insert(r, e) end
	end
	return if #r > 0 then r else list
end
local function randomLook(rng, person, hints)
	if CaseGen.looks then
		local ok, look = pcall(CaseGen.looks.random, rng, { kind = person.kind, age = person.age, outfit = hints.outfit, hat = hints.hat, extra = hints.extra, groups = hints })
		if ok and type(look) == "table" then return look end
	end
	local groups = {
		body = pick(rng, { "slim", "stout", "tall", "small" }), outfit = hints.outfit or pick(rng, { "robe", "coat", "dress", "apron", "traveller" }),
		cloak = pick(rng, { "none", "none", "short", "long" }), head = pick(rng, { "long", "round", "square", "young" }), hat = hints.hat or pick(rng, { "none", "pointy", "wide", "cap" }),
		beard = if person.kind == "m" then pick(rng, { "none", "short", "moustache", "long" }) else "none", extra = hints.extra or "none", hair = "short", nose = "big",
	}
	return { groups = groups, colors = {}, scale = 1 }
end
-- somebody who is only walking past
function CaseGen.look(rng)
	return randomLook(rng, { kind = pick(rng, { "f", "m", "n" }), age = int(rng, 18, 75) }, {})
end
-- can this slip be judged at this shop stage? "Forty years at it" is only a lie from somebody too young for it
local function slipOk(slip, stage, person)
	if slip.against == "papers:age" and person.age >= 58 then return false end
	return stage >= 2 or not string.match(slip.against or "", "^papers")
end
-- does this remark fit the person it is about? A remark the eye or the papers contradict would make a true clue look false
local function fits(c, person, look, cover, guilty)
	if guilty then
		if c.id == "records_sameface" then return person.age <= 40 end -- "not a day over thirty"
		if c.id == "records_wrongman" then return (look.groups or {}).body ~= "tall" end -- "tall, red-haired, left-handed: none of the three"
	elseif c.id == "look_scorch" then return cover.id == "sweep" end -- the harmless reason is "a chimney sweep"
	return true
end
-- shuffled so that every channel has the same chance (Look has twice as many clues as the rest), and what the shop has heard lately goes to the back.
-- recent = set of clue ids
local function fresh(rng, list, recent)
	local by = {}
	for _, c in shuffle(rng, list) do
		by[c.channel] = by[c.channel] or {}
		table.insert(by[c.channel], c)
	end
	local order = shuffle(rng, { "look", "talk", "papers", "lens", "candle", "records", "bell", "wandtest" })
	local out = {}
	for _, old in { false, true } do
		for _, ch in order do
			for _, c in by[ch] or {} do if ((recent and recent[c.id]) == true) == old then table.insert(out, c) end end
		end
	end
	return out
end
-- does the cover have a question whose slip can be used?
local function slipQuestions(cover, stage, person)
	local r = {}
	for _, q in cover.questions do
		local s = {}
		for _, e in q.slip or {} do if slipOk(e, stage, person) then table.insert(s, e) end end
		if #s > 0 then table.insert(r, { q = q, slips = s }) end
	end
	return r
end
local function forgeryOk(c, chapter)
	if c.channel ~= "papers" then return true end
	local f = c.forgery and Papers.forgeries[c.forgery]
	return f ~= nil and (f.chapter or 1) <= chapter
end
-- clues for a Hushed customer: distinct channels, two or more with the same sign
local function guiltyClues(rng, chapter, stage, cover, wantSign, story, person, look, recent)
	local row = Balance.stage[math.clamp(chapter, 1, 6)]
	local open = CaseGen.channels(stage)
	local canSlip = #slipQuestions(cover, stage, person) > 0
	local pool, bySign = {}, {}
	for _, c in Clues.list do
		local need = math.max(2, chapter)
		if open[c.channel] and (c.chapter or 1) <= need and forgeryOk(c, need) and (not c.slip or canSlip) and fits(c, person, look, cover, true) and (c.strength >= row.strength[1] and c.strength <= row.strength[2] or story) then
			table.insert(pool, c)
			bySign[c.sign] = bySign[c.sign] or { list = {}, ch = {}, n = 0 }
			local b = bySign[c.sign]
			table.insert(b.list, c)
			if c.channel ~= "wandtest" and not b.ch[c.channel] then -- the wand test comes too late to be one of the two that matter
				b.ch[c.channel] = true
				b.n += 1
			end
		end
	end
	local signs = {}
	for s, b in bySign do if b.n >= 2 then table.insert(signs, s) end end
	table.sort(signs)
	local sign = nil
	if wantSign and table.find(signs, wantSign) and num(rng) < 0.6 then sign = wantSign elseif #signs > 0 then sign = pick(rng, signs) end
	local n = if story then 6 else int(rng, row.clues[1], row.clues[2])
	local out, used = {}, {}
	local function take(list, max, allowTest)
		for _, c in fresh(rng, list, recent) do
			if #out >= max then return end
			if not used[c.channel] and (allowTest or c.channel ~= "wandtest") then
				used[c.channel] = true
				table.insert(out, c)
			end
		end
	end
	if sign then
		take(bySign[sign].list, 2, false)
		-- mostly the same sign, sometimes a stray
		if num(rng) < 0.7 then take(bySign[sign].list, n, true) end
	end
	take(pool, math.max(2, n), #out >= 2)
	take(pool, math.max(2, n), true)
	return out, sign
end
-- the shape a customer hopes for, out of those the shop knows. nil = none. known = {[patternId]=day}
function CaseGen.wish(rng, guilty: boolean, known: any): string?
	if num(rng) >= Balance.wish.share then return nil end
	local shady, plain = {}, {}
	for _, p in Items.patterns do if p.art and known[p.id] then table.insert(if p.shady then shady else plain, p.id) end end
	if #shady + #plain < 3 then return nil end -- nothing to choose from yet
	local list = if num(rng) < (if guilty then Balance.wish.shadyHushed else Balance.wish.shady) then shady else plain
	return pick(rng, if #list > 0 then list elseif #plain > 0 then plain else shady)
end
function CaseGen.new(rng, chapter: number, day: number, stage: number, storyId: string?, opts: any?)
	opts = opts or {}
	chapter = math.clamp(chapter, 1, 6)
	stage = math.clamp(stage, 1, 6)
	local row = Balance.stage[chapter]
	local cover = opts.cover and Covers.byId[opts.cover] or storyId and Covers.byId[storyId]
	if not cover then
		local list = {}
		for _, c in upTo(Covers.list, chapter) do if not c.special and not (opts.avoid and opts.avoid[c.id]) then table.insert(list, c) end end
		if #list == 0 then list = upTo(Covers.list, chapter) end
		cover = pick(rng, list)
	end
	local guilty
	if storyId == "hollow" then guilty = true elseif storyId then guilty = false elseif opts.guilty ~= nil then guilty = opts.guilty else guilty = num(rng) < row.guilty end
	local person = Papers.person(rng, cover, day)
	-- want ---------------------------------------------------------------------------------------------------
	local want = opts.want
	if not want then
		local ids = {}
		for _, id in cover.wants or {} do
			local w = Wants.byId[id]
			if w and (w.chapter or 1) <= chapter then table.insert(ids, w) end
		end
		if #ids == 0 then
			for _, w in upTo(Wants.list, chapter) do if not w.special then table.insert(ids, w) end end
		end
		if guilty and num(rng) < 0.35 then -- now and then a Hushed asks for the sort of thing the Hushed like
			local h = {}
			for _, w in upTo(Wants.list, chapter) do if w.hush and not w.special then table.insert(h, w) end end
			if #h > 0 then ids = h end
		elseif not guilty and not storyId and chapter >= 2 and num(rng) < 0.16 then -- and so do honest people outside their trade: an odd wish is a question, never an answer
			local h = {}
			for _, w in upTo(Wants.list, chapter) do if w.hush and not w.special then table.insert(h, w) end end
			if #h > 0 then ids = h end
		end
		want = pick(rng, ids)
	end
	local case = {
		id = `c{day}_{int(rng, 1, 1e6)}`, name = person.name, first = person.first, kind = person.kind, special = storyId, guilty = guilty, cover = cover.id,
		want = want, budget = Balance.budget(stage, want.budgetMul, num(rng)), vars = person.vars, look = randomLook(rng, person, cover.look or {}),
		papers = person.papers, honestPapers = table.clone(person.papers), questions = {}, clues = {}, tells = {}, sign = nil :: string?,
	}
	-- the Hushed do not look at the price; neither do a few honest eccentrics, so money alone proves nothing
	if (if guilty then num(rng) < 0.7 else num(rng) < 0.14) then case.budget = math.floor(case.budget * 1.4 + 0.5) end
	case.takenMul = if guilty then 3 elseif num(rng) < 0.1 then 2.4 else 0.9
	case.wantLine = fill(pick(rng, want.lines), person.vars)
	case.greeting = fill(pick(rng, cover.greeting), person.vars)
	-- clues --------------------------------------------------------------------------------------------------
	local chosen = {}
	if guilty then
		chosen, case.sign = guiltyClues(rng, chapter, stage, cover, opts.sign, storyId == "hollow", person, case.look, opts.recent)
	elseif not storyId and num(rng) < (if opts.odd ~= nil then opts.odd else row.odd) then
		local open, list = CaseGen.channels(stage), {}
		for _, c in Clues.list do
			if open[c.channel] and c.odd and c.odd ~= "" and (c.chapter or 1) <= math.max(2, chapter) and fits(c, person, case.look, cover, false) then table.insert(list, c) end
		end
		if #list > 0 then chosen = { fresh(rng, list, opts.recent)[1] } end
	end
	-- questions ----------------------------------------------------------------------------------------------
	local slipQ, slip = nil, nil
	local noAge = false -- a lie about years needs an age on the papers to be caught by
	for _, c in chosen do if c.forgery == "no_age" then noAge = true end end
	for _, c in chosen do
		if c.slip and guilty then
			local list = {}
			for _, x in slipQuestions(cover, stage, person) do if not (noAge and x.slips[1].against == "papers:age") then table.insert(list, x) end end
			local s = pick(rng, list)
			slipQ, slip = s.q, pick(rng, s.slips)
		end
	end
	local qs = shuffle(rng, cover.questions)
	local nq = math.min(#qs, if stage == 1 then 3 else 4)
	if slipQ and (table.find(qs, slipQ) or 0) > nq then qs[int(rng, 1, nq)] = slipQ end
	for i = 1, nq do
		local q = qs[i]
		local a = if q == slipQ then slip.text else pick(rng, q.honest)
		table.insert(case.questions, { id = q.id, text = fill(q.text, person.vars), answer = fill(a, person.vars) })
	end
	for _, c in chosen do
		local e = { id = c.id, channel = c.channel, sign = c.sign, strength = c.strength, truth = guilty, private = c.private == true or num(rng) < row.private,
			text = fill(if guilty then c.text else c.odd, person.vars), why = fill((if guilty then c.why else c.oddWhy) or "", person.vars), tells = nil :: string?, question = nil :: string? }
		if c.tells and (guilty or c.oddTells or SHARED_TELLS[c.tells]) then
			e.tells = c.tells
			if c.channel == "look" then table.insert(case.tells, c.tells) end
		end
		if c.channel == "papers" and guilty then case.papers = Papers.forge(rng, person, c.forgery, day) end
		if c.channel == "talk" then
			local at = if slipQ then nil else case.questions[int(rng, 1, #case.questions)].id
			e.question = if slipQ and c.slip then slipQ.id else at or case.questions[1].id
			if slip and c.slip then e.why = fill(slip.why or c.why or "", person.vars) end
		end
		table.insert(case.clues, e)
	end
	if opts.known and not storyId then
		case.wish = CaseGen.wish(rng, guilty, opts.known)
		if case.wish then case.wantLine ..= " " .. fill(pick(rng, WISHES), { shape = Items.pattern[case.wish].name }) end
	end
	-- the shop cat hisses at about half of the Hushed and at people who smell of fish (more would make him the best detective in the shop); it never adds a second oddity to an innocent
	if opts.cat and not storyId then case.catHiss = if guilty then num(rng) < 0.45 else (#case.clues == 0 and num(rng) < 0.2) end
	return case
end
-- a whole day of customers. n people; keeps wants varied, never more than half Hushed, at least one honest first customer
-- opts.memory = a table the caller keeps (plain lists, may go into the save): trades and remarks met lately are not used again for a while
local KEEP = 40
local function remember(list, id)
	table.insert(list, id)
	while #list > KEEP do table.remove(list, 1) end
end
local function lately(list, n)
	local r = {}
	for i = math.max(1, #list - n + 1), #list do r[list[i]] = true end
	return r
end
function CaseGen.day(rng, chapter: number, day: number, stage: number, n: number, opts: any?)
	opts = opts or {}
	local out, bad = {}, 0
	local max = math.max(1, math.floor(n / 2))
	local dayInChapter = opts.chapterDay or 1
	local mem = opts.memory or {}
	mem.covers, mem.clues = mem.covers or {}, mem.clues or {}
	local trades = 0
	for _, c in upTo(Covers.list, chapter) do if not c.special then trades += 1 end end
	for i = 1, n do
		local g = nil
		if i == 1 or bad >= max or chapter == 1 then g = false
		elseif i == n and bad == 0 and chapter >= 2 and dayInChapter <= 2 then g = true end -- each new chapter shows its Hushed early
		local avoid = lately(mem.covers, math.floor(trades * 0.7)) -- the last two thirds of the trades there are
		local c = CaseGen.new(rng, chapter, day, stage, nil, { guilty = g, sign = opts.sign, cat = opts.cat, avoid = avoid, known = opts.known, recent = lately(mem.clues, 14) })
		if c.guilty then bad += 1 end
		remember(mem.covers, c.cover)
		for _, e in c.clues do remember(mem.clues, e.id) end
		table.insert(out, c)
	end
	return out
end
return CaseGen
