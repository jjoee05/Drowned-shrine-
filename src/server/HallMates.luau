--!nonstrict
-- THE THREE WHO STAND IN FOR OTHER PLAYERS when Jamie tries the Guild Hall alone (his test mode, 2 Jan 14:10). Owner: nights. They exist only between Mates.start and Mates.stop, and only the tour calls those.
--   Mates.start()   the hall must be loaded and server/HallRoom started      Mates.stop()
--   Mates.kit(save) → the same copy with things to test with: 500 coins, six wands, a bag of woods and cores, a high rank. Never give it a save that is written anywhere (HallSaves.lend)
-- Wren sits at the second table and trades: he lays a wand, takes a fair offer, shakes his head at a poor one. Oswin stands in the ring and fights back. Tilda walks the hall, bows back, hangs a wand with a history in
-- a case, and calls a carriage: whoever asks gets a seat, and sees how far the carriage goes in a test.
-- How it is done: each is a table that answers to what the server asks of a Player. What the server tells a player (Net.fire) a mate HEARS, and he presses the same buttons anybody has. No rule of the hall is bent for them.
local Shared = game:GetService("ReplicatedStorage").Shared
local Actor = require(Shared.Actor)
local Looks = require(Shared.Looks)
local Items = require(Shared.Items)
local WandMath = require(Shared.WandMath)
local Players = require("./Players")
local Maps = require("./Maps")
local State = require("./State")
local Cast = require("./Cast")
local Gate = require("./LoadGate")
local Combat = require("./Combat")
local Saves = require("./HallSaves")
local Table = require("./TradeTable")
local Cases = require("./WallCases")
local Duel = require("./HallDuel")
local People = require("./HallPeople")
local MAP = "Area_hall"
local V3, CF = Vector3.new, CFrame.new
local FLAT = V3(1, 0, 1)
local UP = V3(0, 3.1, 0) -- a player's middle stands this high over his feet (Players.teleport)
local Mates: any = { on = false, list = {} }
local run = 0
local function rnd(a, b) return a + math.random() * (b - a) end
local function wand(id, wood, core, rune, handle, skill, name, more)
	local w = WandMath.make({ id = id, wood = wood, core = core, rune = rune, handle = handle, scores = { carve = skill, core = skill, bind = skill, flick = skill }, roll = 0.3, maker = "?" })
	w.name = name
	for k, v in more or {} do w[k] = v end
	return w
end
local function day(n) return os.time() - n * 86400 end
function Mates.kit(s)
	s.coins = math.max(500, s.coins or 0)
	s.materials, s.wands, s.flags = s.materials or {}, s.wands or {}, s.flags or {}
	for id, n in { ash = 12, oak = 12, birch = 8, willow = 6, yew = 5, heartwood = 2, feather = 8, whisker = 3, serpent = 1, resin = 6 } do s.materials[id] = math.max(n, s.materials[id] or 0) end
	for i, q in { { "ash", "feather", "none", "bare", 0.3, "The Test Twig" }, { "birch", "feather", "spark", "cord", 0.45, "The Plain Birch" }, { "willow", "whisker", "leaf", "cord", 0.6, "The Patient Willow" },
		{ "oak", "whisker", "clover", "resin", 0.75, "The Stubborn Oak" }, { "yew", "serpent", "needle", "brass", 0.88, "The Cold Yew" }, { "heartwood", "phoenix", "moon", "carved", 0.98, "The Morning Wand" } } do
		local id = "test" .. i
		s.wands[id] = wand(id, q[1], q[2], q[3], q[4], q[5], q[6], { maker = "You", no = i })
	end
	s.stage = 6 -- everything in the hall is open to a Master, and to nobody less
	s.flags.sold, s.flags.duels = math.max(200, s.flags.sold or 0), math.max(6, s.flags.duels or 0)
	s.flags.missions = s.flags.missions or {}
	for _, id in { "oak", "wood", "bridge", "glade", "church", "cliffs" } do s.flags.missions[id] = s.flags.missions[id] or { n = 1, tries = 1 } end
	return s
end
local WHO = {
	wren = { id = -901, name = "Wren", coat = 2, rank = 3, stage = 3, day = 31 },
	oswin = { id = -902, name = "Oswin", coat = 3, rank = 3, stage = 4, day = 44 },
	tilda = { id = -903, name = "Tilda", coat = 4, rank = 4, stage = 5, day = 70 },
}
local function save(key)
	local q = WHO[key]
	local s = { v = 1, day = q.day, stage = q.stage, coins = 220, rep = 60, materials = { oak = 6, yew = 4, feather = 5, whisker = 2, serpent = 1 }, wands = {}, upgrades = {}, flags = { sold = 90, wandsMade = 120, duels = 4, missions = {} } }
	if key == "wren" then
		s.wands.wren1 = wand("wren1", "yew", "whisker", "leaf", "cord", 0.72, "The Quiet Yew", { maker = "Wren", no = 88, owned = { { n = "Wren", t = day(20) } } })
		s.wands.wren2 = wand("wren2", "willow", "feather", "spark", "cord", 0.5, "The Second Best", { maker = "Wren", no = 61 })
	elseif key == "oswin" then
		s.wands.oswin1 = wand("oswin1", "oak", "feather", "spark", "resin", 0.7, "The Door Knocker", { maker = "Oswin", no = 140, won = 17 })
	else
		s.wands.tilda1 = wand("tilda1", "heartwood", "serpent", "moon", "brass", 0.9, "The Long Way Home", { maker = "Agnes Pell", no = 3, won = 4, passed = 2, owned = { { n = "Agnes Pell", t = day(300) }, { n = "A ferryman", t = day(140) }, { n = "Tilda", t = day(12) } } })
		s.case = "tilda1"
	end
	return s
end
-- ── a body that answers like a player ──
local M: any = {}
M.__index = M
function M:GetAttribute(k) return self.part:GetAttribute(k) end
function M:SetAttribute(k, v)
	if not self.part.Parent then return end
	if k == "Chair" then -- a player's own screen seats him (client/HallPose); this one is sat down here
		if v then
			self.seat = v
			Actor.move(self.part, v, 0)
			Actor.anim(self.part, "sit")
		elseif self.seat then
			self.seat = nil
			Actor.anim(self.part, "idle")
		end
	end
	self.part:SetAttribute(k, v)
end
function M:IsFriendsWith() return false end
function M:IsA() return false end
function M:hear(name, a, b) -- what would have gone to his screen
	local f = self["on" .. name]
	if f then task.spawn(f, self, a, b) end
end
local function later(s, fn)
	local mine = run
	task.delay(s, function() if Mates.on and run == mine then fn() end end)
end
local function mate(key, cf)
	local q = WHO[key]
	local part = Actor.spawn("customer", cf, { Look = Looks.pc(q.coat), Coat = q.coat, Rank = q.rank }, nil, "mate_" .. key)
	local m = setmetatable({ key = key, Name = q.name, DisplayName = q.name, UserId = q.id, part = part, Parent = part.Parent, said = {} }, M)
	m.Character = {
		FindFirstChild = function(_, n) return if n == "HumanoidRootPart" and part.Parent then part else nil end,
		PivotTo = function(_, to) -- somebody stands him somewhere: onto his feet, and he does not fall
			part.Anchored = true
			local at = to - UP
			Actor.move(part, CFrame.lookAt(at.Position, at.Position + (at.LookVector * FLAT).Unit), 0)
		end,
	}
	Saves.lend(Players.uid(m), save(key))
	Players.guest(m, { player = m, uid = tostring(q.id), coat = q.coat, hp = 100, maxHp = 100, down = false, ready = false, where = "Hall", active = os.clock() })
	Cases.take(m)
	People.mark(m)
	Mates.list[key] = m
	return m
end
local function face(m, pos)
	if m.seat then return end
	local d = (pos - m.part.Position) * FLAT
	if d.Magnitude > 0.2 then Actor.move(m.part, CFrame.lookAt(m.part.Position, m.part.Position + d), 0) end
end
local function near(m, r) -- who of the real ones is with him
	local best, bd = nil, r
	for _, p in Players.list() do
		local q = Players.root(p)
		local d = q and ((q.Position - m.part.Position) * FLAT).Magnitude
		if d and d < bd then best, bd = p, d end
	end
	return best
end
local function speak(m, key, text, gap) -- over his head; each thing not again before its time
	local t = os.clock()
	if (m.said[key] or -99) > t then return end
	m.said[key] = t + (gap or 20)
	local p = near(m, 24)
	if p then Cast.say(m.DisplayName, text, { actor = m.part, mood = "warm", to = { p }, wait = false, anim = if m.seat then "sit" else "talk" }) end
end
-- ── what any of them does when he is asked ──
function M:onSlip(a) -- "would you...": a moment, then yes
	if a.gone then return end
	later(rnd(0.9, 1.6), function() People.answer(self, a.id, true) end)
end
function M:onDuel(a)
	if type(a) ~= "table" or not a.ask then return end
	later(rnd(0.8, 1.4), function() Duel.answer(self, true) end)
end
-- ── the trade: is it fair? ──
function Mates.worth(side) -- what lies on one side of the cloth, in coins
	local n = side.coins or 0
	for _, q in side.things or {} do
		if q.kind == "wand" and q.wand then n += WandMath.value(q.wand) else
			local m = Items.materials[q.id]
			if m then n += (q.n or 0) * 2 * (m.tier or 1) ^ 1.6 end
		end
	end
	return n
end
function M:onTrade(v)
	if v == false then self.cloth = nil return end
	if type(v) ~= "table" or v.state == "waiting" or v.state == "writing" or v.state == "done" or v.state == "off" then return end
	local turn = (self.turn or 0) + 1
	self.turn = turn
	later(rnd(1.2, 2), function()
		if self.turn ~= turn then return end -- it has changed since: he looks again
		local mine, theirs = Mates.worth(v.mine), Mates.worth(v.theirs)
		if mine == 0 and v.state == "open" then -- his move: the best he has to give, and he says what for
			if self.cloth == v.id then return end
			self.cloth = v.id
			local w = Cases.shown(Players.uid(self))
			if w then
				Table.press(self, "lay", { kind = "wand", id = w.id, n = 1 })
				speak(self, "offer", `{w.name}. I'd part with her for something like {math.ceil(WandMath.value(w) / 5) * 5} coins, or as much in wood, or a wand as good.`, 8)
			end
			return
		end
		if theirs == 0 then return end
		if v.mine.sealed then return end
		if theirs >= mine * 0.8 then
			Table.press(self, "seal", { rev = v.rev })
			speak(self, "fair", "That's fair. My seal's on it.", 6)
		else speak(self, "poor", if theirs < mine * 0.4 then "I'm fond of you, but not that fond. More." else "Nearly. A little more on your side.", 5) end
	end)
end
-- ── the three ──
local function wrens(m)
	while Mates.on do
		if not Table.seated(Players.uid(m)) then
			local c = Maps.marker("Trade2B", MAP)
			if c then
				m.Character:PivotTo(c + UP)
				Table.sit(m, 2, c.Position)
			end
		elseif near(m, 13) and not (m.cloth or Table.pair(Players.uid(m))) then speak(m, "sit", "Sit down, sit down. I've a wand here that wants a new home.", 45) end
		task.wait(1.5)
	end
end
local function fight(m, foe) -- one bout, with the blows of the night: a wind-up one can see, a bolt one can ward, parry or step out of
	local part = m.part
	local ring = Maps.marker("Ring", MAP).Position
	local e = Combat.enemy(part, { hp = 1e6, radius = 1.3, height = 3.2, slack = 1 })
	e.filter = function(_, n, info) -- what reaches him counts on the floor's own bar, as between two players
		n = (if info.parry then 14 elseif info.kind == "heavy" then 17 else 9) * rnd(0.9, 1.1)
		Combat.struck(m, n, info.by, info)
		return n
	end
	local turn, way, nextAt, t = rnd(0, 6), 1, os.clock() + 1.4, os.clock()
	Actor.anim(part, "idle")
	while Mates.on and part.Parent and m:GetAttribute("Rival") ~= nil and foe.Parent do
		local dt = task.wait(0.05)
		t = os.clock()
		local r = Players.root(foe)
		if not r then continue end
		if math.random() < dt * 0.5 then way = -way end
		-- round the ring, his face to you, never out of it
		local off = (part.Position - ring) * FLAT
		local d = (r.Position - part.Position) * FLAT
		local side = if d.Magnitude > 0.1 then V3(-d.Unit.Z, 0, d.Unit.X) * way else V3(way, 0, 0)
		local want = side * 4.2 + (if d.Magnitude > 9 then d.Unit * 2.4 elseif d.Magnitude > 0.1 and d.Magnitude < 5.5 then -d.Unit * 3 else V3())
		local to = part.Position + want * (if e:stunned() or t > nextAt - 0.55 then 0 else 1) * dt
		local o2 = (to - ring) * FLAT
		if o2.Magnitude > Duel.R - 3.2 then to = V3(ring.X, to.Y, ring.Z) + o2.Unit * (Duel.R - 3.2) way = if off:Cross(want).Y > 0 then way else -way end
		Actor.move(part, CFrame.lookAt(V3(to.X, part.Position.Y, to.Z), V3(r.Position.X, part.Position.Y, r.Position.Z)), (want * FLAT).Magnitude)
		if t >= nextAt and not e:stunned() then
			turn += 1
			local heavy = turn % 4 == 0
			nextAt = t + (if heavy then 2.6 else rnd(1.5, 2.2))
			Combat.tell(part, { time = if heavy then 0.85 else 0.5, kind = "cast", color = "#9fc4ff" })
			Actor.anim(part, "cast")
			task.spawn(function()
				task.wait(if heavy then 0.85 else 0.5)
				local q = Players.root(foe)
				if not (q and part.Parent and m:GetAttribute("Rival")) or e:stunned() then return end
				local from = part.Position + V3(0, 3.6, 0) + part.CFrame.LookVector * 1.4
				Combat.bolt({ owner = e, from = from, to = q.Position + V3(rnd(-0.6, 0.6), 0.2, rnd(-0.6, 0.6)), dmg = if heavy then 17 else 10, speed = if heavy then 44 else 36, color = "#9fc4ff", life = 1.2 })
				task.wait(0.35)
				if part.Parent and part:GetAttribute("Anim") == "cast" then Actor.anim(part, "idle") end
				if math.random() < 0.35 then e:guard(0.8) end
			end)
		end
	end
	e:remove()
	if part.Parent then
		Actor.move(part, part.CFrame, 0)
		Actor.anim(part, "idle")
	end
end
local function oswins(m)
	while Mates.on do
		task.wait(0.2)
		local rival = m:GetAttribute("Rival")
		if rival then
			local foe = Players.byUid(tostring(rival))
			if foe then fight(m, foe) end
			speak(m, "after", "Good. Again? Step in whenever you like.", 4)
		elseif not Duel.busy(m) then
			if not Duel.on() then
				local c = Maps.marker("RingB", MAP)
				if c and (c.Position - m.part.Position).Magnitude > 1.5 then m.Character:PivotTo(c + UP) end
				Duel.step(m)
			end
		else
			local p = near(m, 16)
			if p then
				face(m, (Players.root(p) :: any).Position)
				speak(m, "come", "Step in on the other side. I'll go easy. Easier.", 40)
			end
		end
	end
end
local function tildas(m)
	local way = {}
	for _, n in { "View3", "View5", "View12", "View10", "BoardSpot" } do local c = Maps.marker(n, MAP) if c then table.insert(way, { n = n, cf = c }) end end
	local middle = {}
	for _, n in { "Arrive12", "Plinth1" } do local c = Maps.marker(n, MAP) if c then table.insert(middle, c.Position) end end
	local k = 0
	while Mates.on do
		-- a carriage of hers stands at the Board whenever there is none
		local hall = require("./Hall") :: any
		if not hall.party(m) and (m.rest or 0) < os.clock() then hall.press(m) end
		local p = near(m, 11)
		if p and not m.seat then
			face(m, (Players.root(p) :: any).Position)
			speak(m, "hello", "Hello. Mine is the one with four owners. Read its story. And I've seats in my carriage: it's on the Board.", 60)
			task.wait(1)
		elseif not m.seat and not Table.seated(Players.uid(m)) and not Duel.busy(m) then
			k = k % #way + 1
			local to = way[k].cf
			local from = m.part.Position
			local list = {}
			if (to.Position.X - from.X) ^ 2 > 400 then table.insert(list, V3(from.X, from.Y, middle[1].Z)) table.insert(list, V3(to.Position.X, from.Y, middle[1].Z)) end -- round the benches, by the doors
			table.insert(list, V3(to.Position.X, from.Y, to.Position.Z))
			m.busy = true
			if Actor.walk(m.part, list, function() return if near(m, 7) then 0.6 else 3.4 end, CFrame.lookAt(list[#list], list[#list] + to.LookVector)) and m.part.Parent then Actor.anim(m.part, "peer") end
			m.busy = false
			for _ = 1, 12 do if not Mates.on or near(m, 8) then break end task.wait(0.5) end
		end
		if m.part.Parent and m:GetAttribute("Anim") == "peer" and near(m, 8) then Actor.anim(m.part, "idle") end
		task.wait(0.5)
	end
end
-- her carriage: when everybody in it is ready she drives, as far as a test goes
local function carriage(m)
	local hall = require("./Hall") :: any
	local board = require("./HallBoard") :: any
	while Mates.on do
		task.wait(0.5)
		local q = hall.party(m)
		if q and q.leader == m and #q.members > 1 and not q.going and board.may(q) then
			local who = {}
			for _, p in q.members do if p ~= m then table.insert(who, p) end end
			hall.leave(m)
			m.rest = os.clock() + 12
			Gate.cover(`{m.DisplayName}'s shop`, "Mind the step.", who)
			task.wait(3.5)
			Gate.lift(who)
			Cast.toast("hall_say", {}, "In the real hall you would be standing in Tilda's shop now. This was the test: you are back in the hall.", "good", "bell", who)
		end
	end
end
function Mates.start()
	if Mates.on then return end
	local a, b, c = Maps.marker("Trade2B", MAP), Maps.marker("RingB", MAP), Maps.marker("View3", MAP)
	if not (a and b and c) then return warn("[HallMates] the hall is not here") end
	Mates.on = true
	run += 1
	for key, cf in { wren = a, oswin = b, tilda = c } do mate(key, cf) end
	local function go(fn, m) task.spawn(function() local ok, e = pcall(fn, m) if not ok then warn("[HallMates] " .. m.key .. ": " .. tostring(e)) end end) end
	-- whoever fights needs his wand in the hall's own list, as everybody's is (server/HallRoom: hand)
	local m = Mates.list.oswin
	local w = table.clone(Cases.shown(Players.uid(m)))
	w.was, w.id = w.id, "hand_" .. Players.uid(m)
	local list = State.data.wands or {}
	list[w.id] = w
	State.patch({ wands = list })
	Players.equip(m, w.id)
	People.seen = function(p, what) -- somebody bows: whoever stands near bows back
		for _, x in Mates.list do
			local r = Players.root(p)
			if r and not x.seat and not Duel.busy(x) and (r.Position - x.part.Position).Magnitude < 15 then
				later(1.1, function()
					face(x, r.Position)
					if x.part.Parent then Actor.anim(x.part, "idle") end
					People.greet(x, if what == "present" and Cases.shown(Players.uid(x)) then "present" elseif what == "beckon" then "wave" else what)
				end)
			end
		end
	end
	go(wrens, Mates.list.wren)
	go(oswins, m)
	go(tildas, Mates.list.tilda)
	go(carriage, Mates.list.tilda)
end
function Mates.stop()
	if not Mates.on then return end
	Mates.on = false
	People.seen = nil
	local hall = require("./Hall") :: any
	for key, m in Mates.list do
		pcall(hall.leave, m)
		Table.rise(m)
		Duel.leave(m)
		Combat.arena(m, nil)
		Cases.drop(m)
		Saves.unlend(Players.uid(m))
		Players.guest(m, nil)
		local list = State.data.wands or {}
		list["hand_" .. Players.uid(m)] = nil
		m.Parent = nil
		m.part:Destroy()
		Mates.list[key] = nil
	end
	State.patch({ wands = State.data.wands })
end
return Mates
