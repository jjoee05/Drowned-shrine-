--!nonstrict
-- Makes one customer: who they are, what they want, what they say and what they do at the counter. Pure. Owner: cast.
-- case = { id, name, first, kind, trade, special?, cover, want={id,text,aff,temper,minGrade,budgetMul,lines,thanks}, wantLine, greeting, budget, look (table), vars, questions={{id,text,answer}},
--   wish? (a shape they hope for), takenMul (what a taken core is worth to them),
--   lamp? (they carry their own light), arrives = "dark" when they come in out of the dusk talking about it,
--   regular? = id in Story/Regulars, visit = 1.., deed? = id in server/Deeds, mood?, likes? = {[wood|core|rune|handle] = what they say} }
-- Nobody hides anything (Jamie, 28 Dec: the anomalies are gone). What a customer asks of the player is a good wand, a little company, and sometimes a hand with something.
local Balance = require("./Balance")
local Items = require("./Items")
local Util = require("./Story/Util")
local Wants = require("./Story/Wants")
local Covers = require("./Story/Covers")
local Papers = require("./Story/Papers")
local Regulars = require("./Story/Regulars")
local DayLines = require("./DayLines")
local Remarks = require("./Story/Remarks")
local CaseGen = {}
CaseGen.looks = nil :: any -- the server puts Shared.Looks here (people owner); without it Looks are built from the cover's hints
local num, int, pick, shuffle, fill = Util.num, Util.int, Util.pick, Util.shuffle, Util.fill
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
function CaseGen.look(rng)
	return randomLook(rng, { kind = pick(rng, { "f", "m", "n" }), age = int(rng, 18, 75) }, {})
end
-- the same regular has the same face every time: the dice for their looks are thrown with their name
local function diceOf(id: string)
	local s = 7
	for i = 1, #id do s = (s * 31 + string.byte(id, i)) % 2147483647 end
	return function()
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
end
-- the shape a customer hopes for, out of those the shop knows. nil = none. known = {[patternId]=day}
function CaseGen.wish(rng, known: any): string?
	if num(rng) >= Balance.wish.share then return nil end
	local l = {}
	for _, p in Items.patterns do if p.art and known[p.id] then table.insert(l, p.id) end end
	return if #l >= 3 then pick(rng, l) else nil -- nothing to choose from yet
end
local function wantOf(rng, ids, chapter)
	local l = {}
	for _, id in ids or {} do
		local w = Wants.byId[id]
		if w and (w.chapter or 1) <= chapter then table.insert(l, w) end
	end
	if #l == 0 then for _, w in upTo(Wants.list, chapter) do if not w.special then table.insert(l, w) end end end
	return pick(rng, l)
end
-- opts = { want?, cover?, avoid? = {[coverId]=true}, known? = {[patternId]=day}, regular? = Regular, seen? = what the shop remembers of them {n visits, told, wand, how} }
function CaseGen.new(rng, chapter: number, day: number, stage: number, storyId: string?, opts: any?)
	opts = opts or {}
	chapter, stage = math.clamp(chapter, 1, 6), math.clamp(stage, 1, 6)
	local r, seen = opts.regular, opts.seen or {}
	local cover = (r and Covers.byId[r.cover]) or (opts.cover and Covers.byId[opts.cover]) or (storyId and Covers.byId[storyId])
	if not cover then
		local list = {}
		for _, c in upTo(Covers.list, chapter) do if not c.special and not (opts.avoid and opts.avoid[c.id]) then table.insert(list, c) end end
		if #list == 0 then list = upTo(Covers.list, chapter) end
		cover = pick(rng, list)
	end
	local person = Papers.person(rng, if r then { person = r, trade = r.trade } else cover, day)
	local want = opts.want or wantOf(rng, if r then r.wants else cover.wants, chapter)
	local visit = (seen.n or 0) + 1
	local case: any = {
		id = `c{day}_{int(rng, 1, 1e6)}`, name = person.name, first = person.first, kind = person.kind, trade = person.trade, special = storyId, cover = cover.id,
		want = want, budget = Balance.budget(stage, want.budgetMul, num(rng)), vars = person.vars, look = randomLook(if r then diceOf(r.id) else rng, person, cover.look or {}), questions = {},
	}
	if num(rng) < 0.14 then case.budget = math.floor(case.budget * 1.4 + 0.5) end -- a few never look at the price
	case.takenMul = if num(rng) < 0.1 then 2.4 else 0.9
	case.wantLine = fill(DayLines.of(rng, "want_" .. tostring(want.id), want.lines), person.vars)
	if r then
		case.look.person = r.id -- the body made for them (PeopleBook)
		case.regular, case.visit, case.deed, case.mood, case.likes = r.id, visit, r.deed, r.mood, r.likes
		local road = stage == 1 or stage == 2 and r.from == 2 -- what the first ones tell is about the wood and the road; in the Lane (stage 2) there is neither
		case.greeting = Regulars.hello(r, visit, stage)
		if visit > 1 and num(rng) < 0.34 then
			if seen.how == "sold" and seen.wand then case.greeting = fill(pick(rng, Remarks.back.sold), { wand = seen.wand })
			elseif seen.how == "refused" or seen.how == "left" then case.greeting = pick(rng, Remarks.back[seen.how]) end
		end
		if road and visit > 1 and num(rng) < 0.3 then case.greeting, case.arrives = r.dark, "dark" end
		table.insert(case.questions, { id = "tale", text = r.ask, answer = Regulars.tale(r, seen.told or 0) })
		local others = {}
		for _, l in want.lines do
			local s = fill(l, person.vars)
			if s ~= case.wantLine then table.insert(others, s) end
		end
		if #others > 0 then table.insert(case.questions, { id = "for", text = "What's it for, exactly?", answer = pick(rng, others) }) end
		if case.greeting ~= r.dark and road then table.insert(case.questions, { id = "road", text = "How was the road?", answer = r.dark }) end
	else
		case.greeting = fill(pick(rng, Covers.hello(cover.greeting, stage)), person.vars)
		local qs = shuffle(rng, cover.questions)
		for i = 1, math.min(#qs, if storyId == "hollow" then 4 elseif stage == 1 then 2 else 3) do
			table.insert(case.questions, { id = qs[i].id, text = fill(qs[i].text, person.vars), answer = fill(pick(rng, qs[i].honest), person.vars) })
		end
	end
	-- out on the road people carry their own light; on the Lane the lamps do it
	case.lamp = storyId ~= "hollow" and stage <= 2 and (if r then r.lamp == true else num(rng) < 0.4)
	if opts.known and not storyId then
		case.wish = CaseGen.wish(rng, opts.known)
		if case.wish then case.wantLine ..= " " .. Wants.wish(rng, case.wish) end
	end
	return case
end
-- a whole day of customers. n people, out of the forty-two of Story/Regulars; nobody comes back before half of the others have been
-- opts.memory = a table the caller keeps (plain lists, may go into the save): trades and regulars met lately stay at home for a while
-- opts.people = { [regular id] = { n, told, wand, how, day } }   what the shop remembers of each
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
	local out = {}
	local mem, people = opts.memory or {}, opts.people or {}
	mem.covers, mem.regulars = mem.covers or {}, mem.regulars or {}
	local trades = 0
	for _, c in upTo(Covers.list, chapter) do if not c.special then trades += 1 end end
	local pool = Regulars.pool(stage)
	for i = 1, n do
		-- the same forty or so people come round again and again (Jamie, 28 Dec 21:52); a stranger only if they are all at home
		local r = nil
		local away, free = lately(mem.regulars, math.floor(#pool * 0.5)), {}
		for _, x in pool do if not away[x.id] then table.insert(free, x) end end
		if #free > 0 then r = pick(rng, free) end
		local c = CaseGen.new(rng, chapter, day, stage, nil, { avoid = lately(mem.covers, math.floor(trades * 0.7)), known = opts.known, regular = r, seen = r and people[r.id] })
		if r then remember(mem.regulars, r.id) else remember(mem.covers, c.cover) end
		table.insert(out, c)
	end
	return out
end
return CaseGen
