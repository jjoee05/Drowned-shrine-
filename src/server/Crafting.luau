--!nonstrict
-- Wand making: one job per maker, or a shared job where 2–4 players each do some of the four steps. Owner: core.
-- The skill games run on the clients; the server owns materials, checks times and scores and makes the wand.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Items = require(Shared.Items)
local Balance = require(Shared.Balance)
local WandMath = require(Shared.WandMath)
local Luck = require(Shared.Luck)
local Link = require(Shared.CraftLink)
local Signal = require(Shared.Signal)
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local InspectStage = require("./InspectStage")
local Cast = require("./Cast")
local Patterns = require("./Patterns")
local Mark = require(Shared.GuildMark)
local Crafting = {}
Crafting.made = Signal.new() -- (wand|nil, player, exploded)
local STEPS = { "carve", "core", "bind", "flick" }
Crafting.quit = Signal.new() -- (player) has left the bench of his own will
Crafting.REST = 1 -- seconds after a wand, or after leaving one, in which a press starts nothing
Crafting.ALONE = 60 -- seconds in which somebody who has just left is not called to a friend's wand. He can go himself
local stopped = setmetatable({}, { __mode = "k" }) :: any
local again = setmetatable({}, { __mode = "k" }) :: any -- what lay on the bench when he left it
local away = setmetatable({}, { __mode = "k" }) :: any
local SPLIT = { -- who does what with n crafters
	[1] = { { 1, 2, 3, 4 } }, [2] = { { 1, 3 }, { 2, 4 } }, [3] = { { 1, 4 }, { 2 }, { 3 } }, [4] = { { 1 }, { 2 }, { 3 }, { 4 } },
}
local WORK = { carve = "the carving", core = "the core", bind = "the binding", flick = "the first spell" }
local ROLES = { carve = "Carver", core = "Threader", bind = "Binder", flick = "Flicker" }
local jobs: { [string]: any } = {}
local serial = 0
local last = setmetatable({}, { __mode = "k" }) :: any -- what each player did last time, so that it is something else now
Crafting.jobs = jobs
local function publish()
	local t = {}
	for id, j in jobs do
		t[id] = { maker = j.uid, coop = j.coop, lobby = j.lobby, roles = j.roles, done = j.done, pattern = j.design.pattern, wood = j.design.wood, core = j.design.core, at = j.at }
	end
	State.patch({ crafting = t })
end
function Crafting.busy(p: Player?): any -- the job this player works on (nil player = any job at all)
	for _, j in jobs do
		if not p or table.find(j.crew, p) then return j end
	end
	return nil
end
local function begin(j, p, steps)
	Net.fire(p, "CraftBegin", {
		jobId = j.id, wood = j.design.wood, core = j.design.core, design = { pattern = j.design.pattern, rune = j.design.rune, handle = j.design.handle, length = j.design.length }, steps = steps,
		role = if j.coop then ROLES[steps[1]] else nil, coop = j.coop, lucky = Luck.of(State.data).tenth or nil, tutorial = State.data.day == 1 and State.data.flags.firstMade ~= true,
	})
	if p.SetAttribute and Players.info(p) then p:SetAttribute("Anim", "work") end
end
local function rest(p) if Players.isUp(p) then p:SetAttribute("Anim", "idle") end end
local function drop(j, refund)
	if jobs[j.id] ~= j then return end
	jobs[j.id] = nil
	InspectStage.release()
	if refund then for id, n in j.cost do Economy.give(id, n) end end
	for _, p in j.crew do rest(p) end
	publish()
end
-- TWO FROM ONE BRANCH (day, 31 Dec): well made, and there was enough for a second one, the same wood and heart. The mornings of the big shops were four or five wands long; whoever is good at it is now done in half the time,
-- and has two alike for a wedding. Not for the very rare: there is never a second of those. How many in a morning: TWINS
Crafting.TWIN = 0.7
Crafting.TWINS = { 0, 1, 2, 3, 3, 4 } -- so many in a morning, by shop: more people come to a big one, and the morning is to stay as long as it was
local named = { day = 0, set = {} } -- the names given today: a wand that is sold this morning is still talked of this evening
local function number(w) -- "No. 14 by Jimponio" (Shared/GuildMark); only for a wand that holds
	local f = State.data.flags
	if named.day ~= State.data.day then named = { day = State.data.day, set = {} } end
	local taken = table.clone(named.set)
	for _, o in State.data.wands do if o.id ~= w.id then taken[o.name] = true end end
	named.set[WandMath.christen(w, taken)] = true
	w.no, w.day = Mark.next(f, w.maker, State.data.wands), State.data.day
	State.patch({ flags = f })
end
local twins = { day = 0, n = 0 }
local function twin(wand, skill: number, made: { [string]: number }) -- made = how well each part of it was done. A wand does not carry that with it: for half a day every twin was a dud of 24 (31 Dec, tools/day_money)
	local d = State.data
	local pair = 0 -- TWIN SHOOTS, carried by anybody: a second one comes more easily, and once more in a morning
	for _, p in Players.list() do local held = Players.wandOf(p) if held and held.pattern == "twins" then pair = 1 end end
	if d.phase ~= "Dawn" or d.stage < 2 or skill < Crafting.TWIN - 0.12 * pair or (wand.rarity or 1) > 4 then return end
	if twins.day ~= d.day then twins.day, twins.n = d.day, 0 end
	if twins.n >= (Crafting.TWINS[d.stage] or 0) + pair then return end
	twins.n += 1
	local scores = {}
	for k, v in made do scores[k] = math.clamp(v - 0.06, 0, 1) end
	local w = WandMath.make({ id = Economy.wandId(), wood = wand.wood, core = wand.core, rune = wand.rune, pattern = wand.pattern, scores = scores, maker = wand.maker, day = d.day, roll = Cast.rng() })
	w.rarity, w.marks = wand.rarity, {}
	task.delay(3.5, function() -- when the first has been looked at
		if State.data.phase ~= "Dawn" and State.data.phase ~= "Day" then return end
		number(w)
		Economy.addWand(w)
		local at = Cast.spot("Bench") + Vector3.new(0, 3.6, 0)
		Net.all("FX", "sparkle", at, { color = Items.materials[w.core].color })
		Net.all("Sound", "wisp", at.Position, { vol = 0.6, pitch = 1.2 })
		Cast.toast("twin", { wand = w.name }, "So well cut that there was enough for two! {wand} is its twin.", "good", "wand")
		publish()
	end)
end
Crafting._twin = twin -- for the test
local function finish(j)
	if jobs[j.id] ~= j then return end
	jobs[j.id] = nil
	InspectStage.release()
	for _, p in j.crew do rest(p) stopped[p] = os.clock() end
	local tutorial = State.data.day == 1 and State.data.flags.firstMade ~= true
	local scores = {}
	for _, s in STEPS do
		local v = j.scores[s] or 0.3
		scores[s] = math.clamp(v + Economy.effect("skill_" .. s) - (if State.data.flags.cursed == State.data.day then 0.08 else 0), if tutorial then 0.3 else 0, 1)
	end
	local names = {}
	for _, p in j.crew do table.insert(names, p.DisplayName) end
	for _, p in j.helped or {} do if p.Parent and not table.find(j.crew, p) then table.insert(names, p.DisplayName) end end -- he did a part of it before somebody took the rest: his name is on it too
	-- what it becomes: luck (Shared/Luck). The bench, the cupboard, the lucky tenth, and how well it was made
	local f = State.data.flags
	local mine = Luck.of(State.data)
	local luck = mine.total * Luck.skill(WandMath.skill(scores)) * (if tutorial then 2.5 else 1)
	local r = Luck.roll(luck, Cast.rng)
	if tutorial then r = 2 end -- nobody's first wand is a disappointment, and none is a marvel: he has asked for the worst one, and "Epic" over a hedge twig that does nothing made no sense. Luck begins with the second
	local d = Luck.wand(r, Cast.rng, State.data)
	if tutorial and j.design then -- the very first one is what they put into it: a feather in willow does not come out as a whisker in oak. Luck begins with the second
		local q = j.design
		d.wood, d.core, d.rune = q.wood, q.core, q.rune
		if not Items.holds(d.wood, d.pattern) then d.pattern = "twig" end
	end
	f.wandsMade = (f.wandsMade or 0) + 1
	f.found = f.found or {}
	local key = d.wood .. "|" .. d.core
	local new = f.found[key] == nil
	f.found[key] = (f.found[key] or 0) + 1
	State.patch({ flags = f })
	local wand = WandMath.make({ id = Economy.wandId(), wood = d.wood, core = d.core, rune = d.rune, pattern = d.pattern, scores = scores, maker = if #names > 0 then table.concat(names, " & ") else j.makerName, coop = math.max(1, #names), roll = Cast.rng() })
	wand.rarity = r
	local roll = { r = r, luck = math.floor(luck * 100 + 0.5) / 100, skill = Luck.skill(WandMath.skill(scores)), oneIn = Luck.oneIn(r, luck), tenth = mine.tenth, left = Luck.of(State.data).left, new = new } -- left = how many more before the next lucky tenth; 0 = the next one is it
	-- the slips stay on the wand: they change nothing about its grade, but the maker's board shows them and the label tells
	wand.marks = Link.merge(j.marks or {})
	if wand.rune == nil or wand.rune == "none" then -- it came out with no rune: nothing on the label about how the rune was burnt
		for i = #wand.marks, 1, -1 do if wand.marks[i].kind == "hasty" then table.remove(wand.marks, i) end end
	end
	wand.history ..= ". " .. Link.history(wand.marks)
	local exploded = not tutorial and (State.data.day > 1 or State.data.phase == "Demo") and Balance.explodes(scores) -- never on the first day, whichever wand it is (shared/Balance says so)
	local lead = j.crew[1]
	for _, p in j.crew do
		if exploded then Economy.stat(p, "exploded", 1) else
			Economy.stat(p, "made", 1)
			Economy.stat(p, "bestGrade", wand.grade, "max")
		end
		if (j.scores.carve or 1) < 0.2 and table.find(j.roles[Players.uid(p)] or {}, "carve") then Economy.stat(p, "cracked", 1) end
		for _, s in j.roles[Players.uid(p)] or {} do if (j.scores[s] or 0) >= 0.95 then Economy.stat(p, "perfect", 1) end end
	end
	local at = Cast.spot("Bench") + Vector3.new(0, 3.6, 0)
	if exploded then
		Economy.day.exploded += 1
		Net.all("FX", "explodeWand", at, { color = Items.materials[d.core].color })
		Net.all("Sound", "wand_explode", at.Position)
		Cast.toast("exploded", { player = names[1] or "Somebody" }, "{player} has made a noise instead of a wand.", "bad", "soot")
	else
		if not State.data.flags.firstMade then Cast.flag("firstMade", true) end
		number(wand)
		Economy.addWand(wand)
		twin(wand, WandMath.skill(scores), scores)
		if wand.grade >= 60 and not State.data.flags.fine then Cast.flag("fine", true) end
		local L = Economy.day
		if not L.best or wand.grade > L.best.grade then L.best = { name = wand.name, tier = wand.tier, grade = wand.grade, maker = wand.maker, no = wand.no } end
		Net.all("FX", if wand.grade >= 78 then "levelup" else "sparkle", at, { color = Items.materials[d.core].color })
	end
	Net.all("CraftReveal", { wand = wand, exploded = exploded, by = wand.maker, coop = #names > 1, roll = roll, made = j.design })
	publish()
	Patterns.check()
	Crafting.made:Fire(if exploded then nil else wand, lead, exploded)
end
local function missing(j)
	local r = {}
	for _, s in STEPS do if not j.done[s] then table.insert(r, s) end end
	return r
end
local function check(j) if #missing(j) == 0 then finish(j) end end
-- his bench says every few seconds that his hands are moving (client/UI/Bench: CraftStart { at = job }). Somebody who is slow is not somebody who is away
function Crafting.working(j, p): boolean
	local t = j.hands and j.hands[p]
	if not t or os.clock() - t > 20 then return false end
	for _, s in j.roles[Players.uid(p)] or {} do if not j.done[s] then return true end end
	return false
end
local partTold: { [any]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local PART = { carve = "the shaping", core = "the core", bind = "the handle", flick = "the first spell" }
-- lobby over: hand out the steps
local function launch(j)
	if jobs[j.id] ~= j or not j.lobby then return end
	j.lobby = false
	j.at = workspace:GetServerTimeNow()
	j.t0 = os.clock()
	j.coop = #j.crew > 1
	local split = SPLIT[math.clamp(#j.crew, 1, 4)]
	for i, p in j.crew do
		local mine = {}
		for _, k in split[i] do table.insert(mine, STEPS[k]) end
		j.roles[Players.uid(p)] = mine
		if i > 1 and not partTold[p] and mine[1] then -- he was walking about, and all at once his hands are at a bench: once he is told why
			partTold[p] = true
			Cast.toast("craft_part", { maker = j.makerName, part = PART[mine[1]] or "the next part" }, "{maker} began a wand, and we all make it. You do {part}.", "info", "wand", { p })
		end
		begin(j, p, mine)
	end
	publish()
	if j.coop then task.spawn(function() -- nobody waits two minutes for somebody who is not there
		while jobs[j.id] == j and #j.crew > 1 do
			task.wait(1)
			local late, behind = nil, 0
			for _, p in j.crew do
				local open = 0
				for _, s in j.roles[Players.uid(p)] or {} do if not j.done[s] then open += 1 end end
				if open > 0 then
					behind += 1
					if not Crafting.working(j, p) and os.clock() - math.max(j.seen and j.seen[p] or 0, j.since and j.since[p] or j.t0) > Crafting.LATE[1] + Crafting.LATE[2] * open then late = p end
				end
			end
			if late and behind < #j.crew and jobs[j.id] == j then -- somebody has his hands free (two dawdlers of three used to hold him for the whole 150 seconds)
				rest(late)
				Crafting.hand(late, j)
			end
		end
	end) end
	local limit = if j.coop then Balance.time.craftCoop else Balance.time.craftSolo
	task.delay(limit, function()
		local more = if j.coop then 50 else limit -- slow is not away: whoever still has his hands in it is let finish (a clumsy first wand takes over four minutes, and all of it went back on the shelf)
		while jobs[j.id] == j and more > 0 do
			local at = false
			for _, p in j.crew do if Crafting.working(j, p) then at = true end end
			if not at then break end
			task.wait(2)
			more -= 2
		end
		if jobs[j.id] ~= j then return end
		if next(j.done) == nil then -- nobody touched it: everything goes back on the shelf
			drop(j, true)
		else
			for _, s in missing(j) do j.done[s] = true end
			finish(j)
		end
	end)
end
local function join(p, id)
	local j = jobs[id]
	if not j or not j.lobby or #j.crew >= 4 or Crafting.busy(p) then return false end
	table.insert(j.crew, p)
	j.roles[Players.uid(p)] = {}
	publish()
	Cast.toast("craft_join", { player = p.DisplayName }, "{player} picks up a tool.", "info", "wand")
	if #j.crew >= math.min(4, #Players.list()) then task.delay(0.4, launch, j) end
	return true
end
Crafting.AWAY = 40 -- seconds without a step or a press: he is not counted on at the bench
Crafting.LATE = { 15, 25 } -- the others are done and his part still lies there: after 15 seconds and 25 for each of his steps somebody else takes it
Crafting.asked = false -- the first day: somebody stands there and has asked, and there is no wand (server/Customers.firstAsk). Then the bench is open though the day has begun
function Crafting.joinAny(p): boolean
	for id, j in jobs do if j.lobby and join(p, id) then return true end end
	return false
end
local function start(p, d)
	if type(d) ~= "table" or not Players.isUp(p) then return end
	if type(d.join) == "string" then
		join(p, d.join)
		return
	end
	if type(d.leave) == "string" then return Crafting.leave(p, d.leave) end -- "Leave" at the bench (Jamie, 2 Jan 16:29)
	if type(d.at) == "string" then -- his hands are at it
		local j = jobs[d.at]
		if j and table.find(j.crew, p) then
			j.hands = j.hands or {}
			j.hands[p] = os.clock()
		end
		return
	end
	if type(d.leave) == "string" then -- he would rather not (Jamie, 2 Jan: "no option to cancel either"): alone, the wood goes back on the shelf; with friends, his part goes to them
		local j = jobs[d.leave]
		if j and table.find(j.crew, p) then
			rest(p)
			Crafting.hand(p, j)
		end
		return
	end
	local phase = State.data.phase
	if (phase ~= "Dawn" or State.data.day == 1) and phase ~= "Demo" and not Crafting.asked then -- Jamie: wands are made in the morning, all together; the day is for customers
		Cast.toast("craft_morning", {}, if State.data.day == 1 and State.data.flags.firstMade ~= true and next(State.data.wands) == nil then "Nobody has asked for a wand yet. Somebody will." elseif phase == "Day" and (State.data.customersLeft or 0) > 0 then "There is somebody waiting. Serve them first." else "Wands are made before we open.", "info", "wand", { p })
		return
	end
	if Crafting.busy(p) then return end
	if os.clock() - (stopped[p] or -9) < Crafting.REST then return end -- the tap that ended the last one is not meant for a new one
	-- nothing is chosen and nothing runs out: what lies on the bench today is what the shop has unlocked
	last[p] = last[p] or {}
	local design = again[p] or Luck.task(State.data, Cast.rng, last[p]) -- what he left lying is still there: leaving is no way to be dealt something else
	again[p] = nil
	design.length = Items.pattern[design.pattern].len
	local cost = {}
	serial += 1
	local j = { id = "j" .. serial, uid = Players.uid(p), makerName = p.DisplayName, crew = { p }, roles = { [Players.uid(p)] = {} }, done = {}, scores = {}, design = design, cost = cost, coop = d.coop == true and #Players.list() > 1, lobby = true, at = workspace:GetServerTimeNow(), t0 = os.clock() }
	jobs[j.id] = j
	InspectStage.hold() -- the close-up stages stay in the world while a wand is being made
	-- everybody makes it: whoever is on their feet gets a step, wherever they are standing. Not somebody who has put his telephone down: every wand lay there for 150 seconds and waited for him (front, 2 Jan)
	local here = {}
	for _, q in Players.list() do if q ~= p and Players.isUp(q) and not Crafting.busy(q) and os.clock() - (away[q] or -999) > Crafting.ALONE and Players.awake(q, Crafting.AWAY) then table.insert(here, q) end end
	if #here > 0 and phase ~= "Demo" then
		for _, q in here do if #j.crew < 4 then
			table.insert(j.crew, q)
			j.roles[Players.uid(q)] = {}
		end end
		j.lobby = true
		publish()
		task.delay(0.2, launch, j)
	elseif j.coop then
		publish()
		Cast.toast("craft_coop", { player = p.DisplayName }, "{player} needs hands at the bench!", "info", "wand")
		task.delay(Balance.time.lobby, launch, j)
	else
		launch(j)
	end
end
local function done(p, d)
	if type(d) ~= "table" or type(d.jobId) ~= "string" then return end
	local j = jobs[d.jobId]
	if not j or j.lobby or not table.find(j.crew, p) then return end
	local mine = j.roles[Players.uid(p)] or {}
	local sent = {}
	for _, s in mine do
		local v = d[s]
		if not j.done[s] and type(v) == "number" and v == v then table.insert(sent, s) end
	end
	if #sent == 0 then return end
	-- nobody carves faster than a hand can move
	local hurry = os.clock() - (j.since and j.since[p] or j.t0) < #sent * Balance.time.craftMin
	for _, s in sent do
		j.done[s] = true
		j.scores[s] = math.min(math.clamp(d[s], 0, 1), if hurry then 0.35 else 1)
	end
	j.seen = j.seen or {}
	j.seen[p] = os.clock() -- he is at it: his time begins anew
	j.marks = j.marks or {}
	table.insert(j.marks, Link.clean(d.marks, sent)) -- only for the steps just handed in, in our words
	local part = Crafting.share(j, p)
	publish()
	if part then begin(j, p, { part }) end
	check(j)
end
-- HANDS FREE: he is done and a friend still has two parts before him. He takes the last of them, instead of standing there for half a minute reading that his friend is still at it
function Crafting.share(j, p): string?
	if not j.coop or #j.crew < 2 then return nil end
	local function open(c)
		local l = {}
		for _, s in STEPS do if not j.done[s] and table.find(j.roles[Players.uid(c)] or {}, s) then table.insert(l, s) end end
		return l
	end
	if #open(p) > 0 then return nil end
	for _, c in j.crew do
		local l = open(c)
		if c ~= p and #l >= 2 then
			local s, his = l[#l], j.roles[Players.uid(c)]
			table.remove(his, table.find(his, s))
			table.insert(j.roles[Players.uid(p)], s)
			j.since = j.since or {}
			j.since[p] = os.clock()
			Cast.toast("craft_share", { player = p.DisplayName, part = WORK[s] }, "{player} takes {part}.", "info", "wand", { c })
			return s
		end
	end
	return nil
end
-- somebody left, or has wandered off from his part (only): their unfinished steps go to a friend, or the wood goes back on the shelf
local function left(p, only)
	for _, j in if only then { only } else table.clone(jobs) do
		local k = table.find(j.crew, p)
		if k then
			table.remove(j.crew, k)
			local uid = Players.uid(p)
			local mine = j.roles[uid] or {}
			j.roles[uid] = nil
			for _, s in mine do if j.done[s] then
				j.helped = j.helped or {}
				if not table.find(j.helped, p) then table.insert(j.helped, p) end
			end end
			if #j.crew == 0 then
				drop(j, true)
			elseif not j.lobby then
				local open = {}
				for _, s in mine do if not j.done[s] then table.insert(open, s) end end
				if #open > 0 then
					local heir = j.crew[1]
					local function load(c) -- whoever has his hands free comes first, then whoever has done least; never by chance the next dawdler
						local n, all = 0, j.roles[Players.uid(c)] or {}
						for _, s in all do if not j.done[s] then n += 1 end end
						return n * 10 + #all + (if Players.awake(c, Crafting.AWAY) then 0 else 5)
					end
					for _, c in j.crew do if load(c) < load(heir) then heir = c end end
					for _, s in open do table.insert(j.roles[Players.uid(heir)], s) end
					j.since = j.since or {}
					j.since[heir] = os.clock()
					begin(j, heir, open)
				end
				publish()
				check(j)
			else
				publish()
			end
		end
	end
end
Crafting.hand = left
-- HE WANTS OUT. Alone: everything goes back on the shelf, whatever had been done to it. With friends: what he had still to do goes to them, what he has done stays done, and he is not called to the next one for a minute
function Crafting.leave(p, id: string): boolean
	local j = jobs[id]
	if not j or not table.find(j.crew, p) then return false end
	stopped[p] = os.clock()
	if #j.crew == 1 then again[p] = j.design else away[p] = os.clock() end
	if #j.crew == 1 then drop(j, true) else
		rest(p)
		left(p, j)
	end
	Crafting.quit:Fire(p)
	return true
end
-- the demo's Skip: whatever is left of this player's wand is done, and done well
function Crafting.skip(p: Player)
	local j = Crafting.busy(p)
	if not j or j.lobby then return end
	for _, s in missing(j) do j.done[s], j.scores[s] = true, 0.9 end
	finish(j)
end
-- puts everything down (moving house, going out at night). Finished steps are not lost: the wand is completed as it is.
function Crafting.stopAll()
	for _, j in table.clone(jobs) do
		if next(j.done) and #missing(j) <= 2 then
			for _, s in missing(j) do j.done[s] = true end
			finish(j)
		else
			drop(j, true)
		end
	end
end
-- the assistant's own work, done before anybody is up
function Crafting.assistant(): number
	if State.data.stage < 5 then return 0 end
	local a = Balance.assistant[math.min(1, Economy.effect("assistant"))]
	local shapes = {} -- it copies the simple shapes the shop knows, in wood that holds them
	for _, q in Items.patterns do if q.row <= 2 and Patterns.known(q.id) and Items.holds(a.wood, q.id) then table.insert(shapes, q.id) end end
	local runes, made = { "mending", "needle", "clover", "leaf", "spark" }, 0
	for _ = 1, a.n do
		local sk = a.skill + (Cast.rng() - 0.5) * 0.16
		local w = WandMath.make({ id = Economy.wandId(), wood = a.wood, core = a.core, rune = runes[math.min(#runes, 1 + math.floor(Cast.rng() * #runes))], pattern = shapes[math.clamp(math.ceil(Cast.rng() * #shapes), 1, #shapes)] or "twig", scores = { carve = sk, core = sk, bind = sk, flick = sk }, maker = "the assistant", roll = Cast.rng() })
		number(w)
		Economy.addWand(w)
		made += 1
	end
	return made
end
function Crafting.start()
	Players.left:Connect(function(p) left(p) end)
	Net.on("CraftStart", function(p, d)
		Players.touch(p)
		if Players.info(p) then start(p, d) end
	end)
	Net.on("CraftDone", function(p, d)
		Players.touch(p)
		if Players.info(p) then done(p, d) end
	end)
end
return Crafting
