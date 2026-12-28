--!nonstrict
-- The siege: three knots of people at the door in the clothes of people you have served. Some are. What you learned at the counter decides who comes in. Owner: finale.
-- caller = { a, name, wand, says (the wand they claim), bad, mark, tells, talk, candle, spot, state = "waiting"|"in"|"out"|"gone", twin }
-- Rules kept from the counter: one odd thing is a person, two that agree is a pattern. A false caller always has at least two agreeing signs; a real one at most one odd one.
-- The game never says who is who before the choice. What a check shows goes only to the player who made it: say it aloud.
local Kit = require("./_kit")
local Foes = require("./_foes")
local H = require("./_finale_kit")
local Allies = require("./_finale_allies")
local State = require("../State")
local Shared = game:GetService("ReplicatedStorage").Shared
local Clues = require(Shared.Story.Clues)
local Names = require(Shared.Story.Names)
local okL, Looks = pcall(require, Shared.Looks)
local Combat, Actor = Kit.Combat, Kit.Actor
local V3, FLAT = Vector3.new, Kit.FLAT
local Siege = {}
local TUNE = { time = { 55, 60, 64 }, good = 11, wrong = -13, lost = -8, drain = 0.32 }
Siege.TUNE = TUNE
-- what each Mark shows on the body, says, and does to a candle
local MARKS = {
	cold = { tells = { "FrostBreath", "Gloves" }, talk = "talk_coldtea", candle = "candle_blue" },
	quiet = { tells = { "StillChest" }, talk = "talk_noecho", candle = "candle_glass" },
	absent = { tells = { "NoShadow", "LateBlink" }, talk = "talk_behind", candle = "candle_behind" },
	ash = { tells = { "BurntFootprints", "SmellSmoke" }, talk = "talk_brazier", candle = "candle_tall" },
	lie = { tells = {}, candle = "candle_flat", lie = true }, -- names the wrong wand, and the book says so
}
local INNOCENT = { { tell = "Gloves" }, { tell = "SmellSmoke" }, { tell = "FrostBreath" }, { talk = "talk_coldtea" }, { talk = "talk_noecho" }, { talk = "talk_behind" }, { candle = "candle_tall" }, { candle = "candle_blue" }, {} }
local WANDS = { "the ash one with the bend in it", "the short willow one", "the oak one that hums", "the one with the brass end" }

-- the people you have served, newest first, each once
local function served()
	local r, seen = {}, { ["Ambrose Wick"] = true, ["Vesper Hollow"] = true }
	for _, x in State.data.records or {} do
		if type(x) == "table" and type(x.name) == "string" and x.name ~= "" and not seen[x.name] and not string.find(x.name, "Hollow") then
			seen[x.name] = true
			table.insert(r, { name = x.name, wand = type(x.wand) == "string" and x.outcome == "sold" and x.wand or nil, look = type(x.look) == "table" and x.look or nil })
		end
	end
	return r
end
local function person(M)
	local d = M.data
	if #d.pool > 0 then return table.remove(d.pool, 1) end
	for _ = 1, 20 do -- a lane has more people in it than a book has lines
		local n = `{M:pick(Names.first[M:pick({ "f", "m", "n" })])} {M:pick(Names.surname)}`
		if not d.used[n] then return { name = n } end
	end
	return { name = "Somebody" }
end
local function lookOf(M, who)
	if who.look then return who.look end
	if okL and Looks.random then
		local ok, l = pcall(Looks.random, M.ctx.rng, {})
		if ok and type(l) == "table" then return l end
	end
	return { groups = { body = "slim", outfit = "coat", hat = "cap" }, colors = {}, scale = 1 }
end
local function clue(id, key)
	local c = Clues.byId[id]
	return c and c[key] or nil
end
local function clean(M, channel) return M:pick(Clues.clean[channel]) end
-- fills in what is odd about them
local function character(M, c, bad)
	c.bad, c.tells = bad, {}
	c.talk, c.candle, c.says = clean(M, "talk"), clean(M, "candle"), c.wand
	if bad then
		local marks = { "cold", "quiet", "absent", "ash" }
		if c.wand and #M.data.wandNames > 1 then table.insert(marks, "lie") end
		c.mark = M:pick(marks)
		local m = MARKS[c.mark]
		for _, t in m.tells do if #c.tells == 0 or M:rand() < 0.5 then table.insert(c.tells, t) end end
		c.candle = clue(m.candle, "text") or c.candle
		if m.talk then c.talk = clue(m.talk, "text") or c.talk end
		if m.lie then
			local other = {}
			for _, w in M.data.wandNames do if w ~= c.wand then table.insert(other, w) end end
			c.says = M:pick(other)
		end
	else
		c.mark = nil
		local odd = M:pick(INNOCENT)
		if odd.tell then table.insert(c.tells, odd.tell) end
		if odd.talk then c.talk = clue(odd.talk, "odd") or c.talk end
		if odd.candle then c.candle = clue(odd.candle, "odd") or c.candle end
	end
	if c.a then c.a:SetAttribute("Tells", table.concat(c.tells, ",")) end
end
local function shelter(M, k) -- by the fire side of the front room, out of the way
	local a, b = M:marker("SpawnShop2").Position, M:marker("SpawnShop1").Position
	local side = V3(-1, 0, 0) * (if a.X < M:marker("Till").Position.X then 1 else -1)
	return M:ground(a:Lerp(b, ((k - 1) % 5) / 4 * 1.9) + side * (0.4 + (k % 2) * 1.9) + V3(0, 1, 0), 4)
end
local function fireSide(M, c)
	local d = M.data
	c.state = "in"
	table.insert(d.inside, c)
	local at = shelter(M, #d.inside)
	H.go(M, c.a, { M:marker("Queue3").Position, at }, 9, nil, H.facing(at, M:marker("Till").Position))
end
local function away(M, c) -- out through the door and off
	c.state = "out"
	local door = M:marker("Door").Position
	local out = Allies.street(M, 14)
	H.go(M, c.a, { door, out }, 7, function()
		M:fx("ghost", CFrame.new(c.a.Position + V3(0, 3, 0)))
		c.a:Destroy()
	end)
end
local function letIn(M, c, by)
	local d = M.data
	if c.state ~= "waiting" then return end
	if c.bad then
		d.mistakes += 1
		d.wrongIn += 1
		M:toast("in_bad", "info", { name = c.name }) -- not an alarm: a sentence with something missing from it
	else
		d.right += 1
		H.voices(M, TUNE.good)
		M:toast("in_good", "good", { name = c.name })
		M:sound("murmur", M:marker("SpawnShop1").Position)
	end
	c.by = by
	fireSide(M, c)
end
local function turnOut(M, c)
	local d = M.data
	if c.state ~= "waiting" then return end
	if c.bad then
		d.right += 1
		table.insert(d.angry, c)
		M:toast("out_good", "info", { name = c.name })
	else
		d.mistakes += 1
		d.wrongOut += 1
		table.insert(d.lost, c)
		H.voices(M, TUNE.wrong)
		M:toast("out_bad", "bad", { name = c.name })
		M:sound("sting_wrong", M:marker("Door").Position)
	end
	away(M, c)
end
local function twinChoice(M, keep) -- keep = the one who stays
	local d = M.data
	local t = d.twin
	if not t or t.done then return end
	t.done = true
	local other = if keep == t.door then t.inside else t.door
	keep.state, other.state = "in", "out"
	if keep.bad then
		d.mistakes += 1
		d.wrongIn += 1
		H.voices(M, TUNE.wrong)
		M:toast("twin_wrong", "bad", { name = keep.name })
		table.insert(d.lost, other)
		away(M, other)
	else
		d.right += 1
		H.voices(M, TUNE.good)
		M:toast("twin_right", "good", { name = keep.name })
		other.state = "in" -- it does not go: it is unmasked where it stands
		d.unmask = other
	end
	local i = table.find(d.inside, other)
	if i then table.remove(d.inside, i) end
	if keep == t.door then fireSide(M, keep) end
end
-- one conversation: checks as often as you like, until you decide or walk off
local function talk(M, c, p)
	local d = M.data
	c.greet = c.greet or if c.twin then M:line(if c == d.twin.door then "twin_door" else "twin_in") elseif c.says then M:line("caller", { name = c.name, wand = c.says }) else M:line("caller_plain", { name = c.name })
	local found = c.greet
	c.a:SetAttribute("LookAt", M:pos(p) + V3(0, 1.5, 0))
	local asked = {}
	while c.state == "waiting" and M:isUp(p) and not (c.twin and d.twin.done) and d.deadline > os.clock() do
		local cs = {}
		if c.twin then table.insert(cs, { id = "keep", text = M:line("twin_keep") }) else
			table.insert(cs, { id = "in", text = M:line("let_in") })
			table.insert(cs, { id = "out", text = M:line("turn_out") })
		end
		if not asked.ask then table.insert(cs, { id = "ask", text = M:line("ask") }) end
		if not asked.candle then table.insert(cs, { id = "candle", text = M:line("candle") }) end
		if not asked.book and not c.twin then table.insert(cs, { id = "book", text = M:line("book") }) end
		table.insert(cs, { id = "leave", text = M:line("leave") })
		local left = math.clamp(d.deadline - os.clock(), 2, 25)
		local r = M:choice(p, { speaker = if found == c.greet then c.name else "narrator", text = found, actor = c.a, choices = cs, auto = left }, { timeout = left + 0.5, default = "leave" })
		if r == "leave" or c.state ~= "waiting" then break end
		if r == "in" then letIn(M, c, p) break elseif r == "out" then turnOut(M, c) break elseif r == "keep" then twinChoice(M, c) break end
		asked[r] = true
		d.checks += 1
		if r == "ask" then
			M:anim(c.a, "talk")
			found = c.talk
		elseif r == "candle" then
			M:sound("candle", c.a.Position)
			M:cue("fin_candle", { a = c.a, mark = c.bad and c.mark or nil })
			found = c.candle
		else
			M:sound("paper", M:pos(p))
			found = if not c.wand then M:line("book_none") else M:line(if c.says == c.wand then "book_same" else "book_wrong", { name = c.name, wand = c.wand })
		end
	end
end
local function make(M, bad, cf)
	local d = M.data
	local who = person(M)
	d.used[who.name] = true
	local c = { name = who.name, wand = who.wand, state = "coming", look = nil }
	c.look = lookOf(M, who)
	c.a = M:actor("customer", cf, { Look = c.look, Mood = "afraid" }, nil, "caller")
	character(M, c, bad)
	return c
end
local function promptFor(M, c, at) -- at chest height, where they stand
	local d = M.data
	c.h = M:prompt(CFrame.new((at or c.a.Position) + V3(0, 3.4, 0)), { action = "Speak to them", object = c.name, dist = 8 }, function(p)
		if d.talking[p] or c.state ~= "waiting" then return end -- one conversation at a time; friends may question the same person
		d.talking[p] = c
		talk(M, c, p)
		d.talking[p] = nil
	end)
end
local function arrive(M, c, spot, i)
	local cf = M:marker(spot)
	M:sound("knock_wood", M:marker("Door").Position)
	H.go(M, c.a, { M:marker("Door").Position, cf.Position }, 7.5, function()
		if c.state ~= "coming" then return end
		c.state = "waiting"
		c.a:SetAttribute("Mood", if c.bad then "cold" else "afraid")
	end, H.facing(cf.Position, M:marker("Till").Position))
	c.spot, c.i = cf, i
	promptFor(M, c, cf.Position)
end
local function foeFrom(M, c, kind, at, group, hp)
	return Foes.spawn(M, kind, at, { look = c and c.look, hp = hp, group = group, wandColor = "#b46bff" })
end
-- the fight after each queue: those you refused, those you let in, those you sent back into the dark
local function fight(M, k)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local list = {}
	M:goal("fight")
	local spots = {}
	for _, i in { 1, 3, 2 } do if M:has("Raid" .. i) then table.insert(spots, M:marker("Raid" .. i)) end end
	local half = k == 1 and Allies.wood(M)
	local n = 0
	local function from(c, kind, hp, key)
		n += 1
		local at = spots[(n - 1) % #spots + 1]
		local g = M:ground(at.Position + V3(M:rand(-2, 2), 0, M:rand(-2, 2)))
		M:fx("shadowBurst", CFrame.new(g + V3(0, 3, 0)))
		if key and c then M:toast(key, "bad", { name = c.name }) end
		foeFrom(M, c, kind, Kit.face(g, at.LookVector), list, hp)
		M:wait(0.4)
	end
	-- the ones by the fire take their faces off first: that is what a mistake costs
	local masks = {}
	if d.unmask then table.insert(masks, d.unmask) d.unmask = nil end
	for i = #d.inside, 1, -1 do
		if d.inside[i].bad then table.insert(masks, table.remove(d.inside, i)) end
	end
	for i, c in masks do
		if not d.maskShown then
			d.maskShown = true
			Kit.Net.all("Cutscene", "Hushed", { actor = c.a, seconds = 3 })
			M:wait(3)
		end
		local cf = c.a.CFrame
		H.halt(c.a)
		c.a:Destroy()
		M:toast("mask", "bad", { name = c.name })
		M:sound("hushed_reveal", cf.Position)
		H.voices(M, TUNE.lost)
		foeFrom(M, c, if i == 1 then "duelist" else "hushed", cf, list, 0.95 - easy * 0.1)
	end
	M:toast("break" .. k, "bad")
	M:sound("sting_raid", M:marker("Door").Position)
	local angry, lost = d.angry, d.lost
	d.angry, d.lost = {}, {}
	if half then -- the Wood lets one in, to be polite
		while #angry > 1 do table.remove(angry) end
	end
	for _, c in angry do from(c, "hushed", 0.6 - easy * 0.08) end
	for _, c in lost do from(c, "hushed", 0.8 - easy * 0.08, "back") end
	local extra = (if half then 0 else k - 1) + math.floor((Combat.scale().n - 1) * 0.75)
	if easy >= 2 then extra -= 1 end
	for i = 1, extra do from(nil, if k == 3 and i == 1 then "duelist" else "hushed", 0.8 - easy * 0.08) end
	local helped = k == 2 and Allies.troll(M, list)
	if #list == 0 then M:toast("nobody", "good") M:wait(1.5) end
	local t = 0
	while Foes.count(list) > 0 and t < 42 and not helped do
		local dt = M:wait(0.25)
		t += dt
		if t > 6 then H.voices(M, -TUNE.drain * dt * math.min(3, Foes.count(list))) end
	end
	if Foes.waitClear(M, list, 0.1) then d.cleared += 1 M:toast("clear", "good") else H.voices(M, TUNE.lost) end
	if d.tree then
		M:cue("fin_roots", { on = false })
		M:anim(d.tree, "plant")
		d.tree = nil
	end
end
-- the short rest: tea, and one laugh from the Watch
local function rest(M, k)
	local d = M.data
	M:goal("breathe")
	M:wait(0.8)
	M:toast("tea", "good")
	M:sound("teacup", M:marker("Till").Position)
	H.heal(M, 45 + 10 * (M.ctx.mercy or 0), true)
	if d.brack and k <= 2 then M:say("brack", (M:line("brack_bucket")), { raw = true, actor = d.brack, mood = "jolly", wait = 0.5 }) end
	M:wait(2.4)
end
local function queue(M, k)
	local d = M.data
	local easy = M.ctx.mercy or 0
	local n = Combat.scale().n
	local plan = if k == 1 then { true, false } elseif k == 2 then { true, false, M:rand() < 0.5 } else { true, false } -- true = one of his
	if n >= 3 and k >= 2 then table.insert(plan, k == 3) end
	plan = M:shuffle(plan)
	d.callers, d.twin = {}, nil
	local span = TUNE.time[k] + easy * 10 + (if n == 1 then 8 else 0)
	d.deadline = os.clock() + span + 6
	local spots, door = { "Customer", "Queue1", "Queue2", "Queue3" }, Allies.street(M, 8)
	-- one of them is already in
	local host = nil
	if k == 3 then
		for _, c in d.inside do if not c.bad and c.a.Parent then host = c break end end
	end
	if host then
		local a = M:actor("customer", Kit.face(M:ground(door), Vector3.zAxis), { Look = host.look, Mood = "afraid" }, nil, "caller")
		local double = { name = host.name, wand = host.wand, look = host.look, a = a, state = "coming", twin = true }
		host.twin, host.greet = true, nil
		local falseIn = M:rand() < 0.5
		character(M, host, falseIn)
		character(M, double, not falseIn)
		for _, c in { host, double } do -- the wand settles nothing between these two
			c.says = nil
			if c.mark == "lie" then
				c.mark, c.tells = "absent", { "NoShadow", "LateBlink" }
				c.talk, c.candle = clue("talk_behind", "text"), clue("candle_behind", "text")
				c.a:SetAttribute("Tells", "NoShadow,LateBlink")
			end
		end
		host.state = "waiting"
		promptFor(M, host)
		d.twin = { inside = host, door = double }
		table.insert(d.callers, double)
		arrive(M, double, "Queue3", 0)
		spots = { "Customer", "Queue1", "Queue2" }
	end
	for i, bad in plan do
		if i > #spots then break end
		local c = make(M, bad, Kit.face(M:ground(door + V3(i * 2 - 3, 0, 0)), Vector3.zAxis))
		table.insert(d.callers, c)
		arrive(M, c, spots[i], i)
		M:wait(1.1)
	end
	M:goal(if host then "twin" else "door")
	if host then
		M:sound("sting_hushed", M:marker("Door").Position)
		M:toast("twin_text", "info", { name = host.name })
	end
	if k == 3 then
		local all = table.clone(d.callers)
		if host then table.insert(all, host) end
		M:spawn(function()
			M:wait(3)
			Allies.serpent(M, all)
		end)
	end
	local function open()
		local left = 0
		for _, c in d.callers do if c.state == "waiting" or c.state == "coming" then left += 1 end end
		return left
	end
	while open() > 0 and os.clock() < d.deadline do
		M:wait(0.2)
		H.bars(M, { label = "Their patience", value = math.max(0, d.deadline - os.clock()), max = span, color = "#7a4b9c" })
	end
	d.deadline = 0
	H.bars(M, false)
	for _, c in d.callers do if c.h then c.h.destroy() end end
	if host and host.h then host.h.destroy() end
	-- nobody decided: it gets decided
	if d.twin and not d.twin.done then
		d.twin.done = true
		d.mistakes += 1
		local fake = if host.bad then host else d.twin.door
		local real = if host.bad then d.twin.door else host
		d.unmask = fake
		fake.state = "in"
		if real == d.twin.door then fireSide(M, real) end
		local i = table.find(d.inside, fake)
		if i then table.remove(d.inside, i) end
	end
	for _, c in d.callers do
		if c.state == "waiting" or c.state == "coming" then
			d.mistakes += 1
			if c.bad then
				M:toast("forced", "bad", { name = c.name })
				c.state = "in"
				table.insert(d.inside, c)
			else
				H.voices(M, TUNE.lost)
				M:toast("taken", "bad", { name = c.name })
				table.insert(d.lost, c)
				away(M, c)
			end
		end
	end
	M:wait(1.6)
	fight(M, k)
	-- the twins' question is over; the survivor is just somebody by the fire
	for _, c in d.inside do c.twin = nil end
end
function Siege.run(M)
	local d = M.data
	d.inside, d.angry, d.lost, d.callers = {}, {}, {}, {}
	d.talking = {}
	d.right, d.mistakes, d.wrongIn, d.wrongOut, d.checks, d.cleared = 0, 0, 0, 0, 0, 0
	d.used, d.pool, d.wandNames = {}, M:shuffle(served()), {}
	for _, x in d.pool do if x.wand and not table.find(d.wandNames, x.wand) then table.insert(d.wandNames, x.wand) end end
	if #d.wandNames < 3 then for _, w in WANDS do table.insert(d.wandNames, w) end end
	-- somebody who bought something comes first: the first knock should be a name you know
	table.sort(d.pool, function(a, b) return (a.wand and 0 or 1) < (b.wand and 0 or 1) end)
	local again = (M.flags.finaleReached or 0) >= 2
	for k = if again then 2 else 1, 3 do -- a second night starts nearer to where the last one ended
		if k == 3 and M:left() < 400 then break end -- the duel needs its six minutes: a slow night gets a shorter queue
		queue(M, k)
		rest(M, k)
	end
end
return Siege
