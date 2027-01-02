--!nonstrict
-- THE GRAPHICS DEMO, server side (Shared/DemoMode). Takes the place of the game's own loop: puts up one place at a time, moves everybody there, and brings the customers out one by one. Nothing is saved. Owner: people chat.
-- Net "Demo": "up" | "back" | "town" | "shop" | "next" | "prev"      State.demo = { i, last, name, sub, mode = "shop"|"town"|"people", who?, trade?, line?, busy? }
local RS = game:GetService("ReplicatedStorage")
local Shared = RS.Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Set = require(Shared.DemoMode)
local Regulars = require(Shared.Story.Regulars)
local CaseGen = require(Shared.CaseGen)
local Way = require(Shared.PeopleWay) :: any
local State = require("./State")
local Meshes = require("./Meshes")
local Maps = require("./Maps")
local Players = require("./Players")
local Cast = require("./Cast")
local Town = require("./Town")
local Items = require(Shared.Items)
local WandMath = require(Shared.WandMath)
local Economy = require("./Economy")
local Crafting = require("./Crafting")
local InspectStage = require("./InspectStage")
local Night = require("./Night")
local Demo = {}
local V, CF = Vector3.new, CFrame.new
local at, mode, who, busy = 1, "shop", 0, false
local actor, lamp, turn = nil, nil, 0
local people = {}
for _, r in Regulars.list do table.insert(people, { id = r.id, name = r.name, trade = r.trade, line = r.hello, more = r.back, look = r.cover }) end
for _, s in Set.small do table.insert(people, { id = s.id, name = s.name, trade = s.trade, line = s.line, more = s.more }) end
Demo.people = people
local function road(i) return Set.stages[i].stage == nil end
local function say(extra)
	local s, p = Set.stages[at], people[who]
	local t = { i = at, last = #Set.stages, name = s.name, sub = s.sub, mode = mode, busy = busy, n = #people }
	if mode == "people" and p then t.name, t.sub, t.line, t.k = p.name, p.trade, p.line, who end
	if mode == "town" then t.name, t.sub = "Lantern Lane", "Walk about. Go into the shop if the door is open" end
	for k, v in extra or {} do t[k] = v end
	State.patch({ demo = t })
end
-- where one stands to look at it
local function stand(): (CFrame, string)
	local map = Set.stages[at].map
	if mode == "town" then return CFrame.lookAt(V(-52, 0, -18.5), V(0, 0, -18.5)), Cast.shop() end
	if road(at) then
		local cart, a = Maps.marker("Cart", map), Maps.marker("Arrive1", map)
		if cart and a then
			local p, c = a.Position + V(-4, 0, -4), cart.Position
			return CFrame.lookAt(p, V(c.X, p.Y, c.Z)), map
		end
		return a or CF(20000, 1, 4000), map
	end
	return CFrame.lookAt(V(-3, 0, -25), V(-1, 0, 0)), Cast.shop()
end
local function gone()
	turn += 1
	if actor then actor:Destroy() end
	if lamp then lamp:Destroy() end
	actor, lamp = nil, nil
end
local function gather()
	local cf, key = stand()
	for i, p in Players.list() do Players.teleport(p, cf * CF((i - 1) * 2.4 - (if #Players.list() > 1 then 2 else 0), 0, 0), key) end
end
local function floor(p: Vector3): Vector3 -- the ground under a spot, if the engine can tell us
	local ok, hit = pcall(function() return workspace:Raycast(p + V(0, 5, 0), V(0, -14, 0)) end)
	return if ok and hit then V(p.X, hit.Position.Y, p.Z) else p
end
local function spot(): (CFrame, CFrame) -- where a customer is shown, facing the players; and where he comes from
	local cf = stand()
	local at0 = floor((cf * CF(0, 0, -8)).Position)
	local face = CFrame.lookAt(at0, V(cf.Position.X, at0.Y, cf.Position.Z))
	return face, CF(floor((cf * CF(8, 0, -9)).Position))
end
local function meet(k: number)
	gone()
	who = (k - 1) % #people + 1
	local mine, p = turn, people[who]
	local shelf = RS:FindFirstChild("People") -- the bodies come in behind the maps; wait a little for this one
	if shelf and next((require(Shared.gen.AssetIds) :: any).people or {}) and not shelf:FindFirstChild(p.id) then
		say({ line = "On the way" })
		shelf:WaitForChild(p.id, 12)
		if mine ~= turn then return end
	end
	local face, from = spot()
	local look = CaseGen.look(Cast.rng, p.look)
	look.person = p.id
	local a = Actor.spawn("customer", CFrame.lookAt(from.Position, V(face.X, from.Y, face.Z)), { Look = look, Who = "demo" }, nil, "Shown")
	actor = a
	-- a lantern in the players' hands, so to speak: warm, from the side, high enough to get under a hat
	local l = Instance.new("Part")
	l.Name, l.Anchored, l.CanCollide, l.CanQuery, l.CanTouch, l.Transparency, l.Size = "ShowLamp", true, false, false, false, 1, V(0.2, 0.2, 0.2)
	l.CFrame = face * CF(3.4, 5.2, -5)
	local b = Instance.new("PointLight")
	b.Color, b.Brightness, b.Range, b.Shadows, b.Parent = Color3.fromRGB(255, 196, 138), 0.95, 14, true, l
	l.Parent = workspace
	lamp = l
	say()
	task.spawn(function()
		local w = Way[p.id]
		Actor.walk(a, { face.Position }, if w then w.pace else 4.4, face)
		if mine ~= turn or not a.Parent then return end
		a.CFrame = face
		local here = function() return mine == turn and a.Parent ~= nil end
		local function rest(anim, secs)
			Actor.anim(a, anim)
			local t = os.clock()
			while here() and os.clock() - t < secs do
				local near = Players.list()[1] and Players.root(Players.list()[1])
				if near then a:SetAttribute("LookAt", near.Position + V(0, 1.6, 0)) end
				task.wait(0.2)
			end
			return here()
		end
		local function tell(text) -- out loud, and the hands with it, for about as long as it takes to say
			p.said = text
			say({ line = text })
			Actor.say(a, text)
			return rest("talk", 1 + #text / (14 * (if w then w.voice[3] else 1)))
		end
		if not rest("idle", 0.7) or (p.line and not tell(p.line)) then return end
		local acts, i, m = { "idle", "nod", "idle", "warm", "idle", "say", "idle", "think", "idle", "lookback", "idle", "say", "idle", "breathe" }, 0, 0
		while here() do
			i = i % #acts + 1
			if acts[i] == "say" then
				if p.more and #p.more > 0 then
					m = m % #p.more + 1
					tell(p.more[m])
				end
			else rest(acts[i], if acts[i] == "idle" then 3.5 else 4) end
		end
	end)
end
local function go(i: number)
	local old, new = Set.stages[at], Set.stages[i]
	busy = true
	say({ busy = true, name = new.name, sub = "One moment" })
	gone()
	local wasTown = not road(at)
	if new.stage then
		Maps.load("Street")
		State.patch({ stage = new.stage, chapter = new.stage })
	end
	Maps.load(new.map)
	task.wait(0.4)
	at = i
	Players.world = true
	gather()
	task.wait(0.6)
	if old.map ~= new.map then Maps.unload(old.map) end
	if wasTown and road(i) then Maps.unload("Street") end
	busy = false
	say()
end
-- to a server where the real game runs. Whoever presses Play here, on this server, comes to the same one, up to four: that is how friends play together
local code = nil :: string?
local sent = 0
local leaving = setmetatable({}, { __mode = "k" }) :: any -- who is on his way, since when
local asking = false -- a server is being reserved just now
local function noGo(p)
	leaving[p] = nil
	sent = math.max(0, sent - 1)
	if p.Parent then Net.fire(p, "Demo", { sub = "The game would not open. Try again in a moment" }) end
end
local function play(p: Player)
	if leaving[p] then return end -- five taps are one journey
	local began = os.clock()
	leaving[p] = began
	local TS = game:GetService("TeleportService")
	while asking do task.wait(0.1) end -- two friends press together: the second waits for the same server, or each would get a game of his own
	if code == nil or sent >= 4 then
		asking = true
		local ok, c = pcall(function() return (TS:ReserveServer(game.PlaceId)) end)
		asking = false
		if not ok then
			warn("[Demo] no server to play on: " .. tostring(c))
			leaving[p] = nil
			return Net.fire(p, "Demo", { sub = "The game would not open. Try again in a moment" })
		end
		code, sent = c, 0
	end
	sent += 1
	Net.fire(p, "Demo", { sub = "Opening your shop. This takes a few seconds" })
	local function go()
		local o = Instance.new("TeleportOptions")
		o.ReservedServerAccessCode = code :: string
		TS:TeleportAsync(game.PlaceId, { p }, o)
	end
	local ok, e = pcall(go)
	if not ok then -- Roblox turns away the odd one: once more before we say so
		task.wait(2)
		if p.Parent then ok, e = pcall(go) end
	end
	if not ok then
		warn("[Demo] could not go: " .. tostring(e))
		return noGo(p)
	end
	task.delay(9, function() if leaving[p] == began and p.Parent then Net.fire(p, "Demo", { sub = "Still opening. Roblox is slow just now" }) end end)
	task.delay(30, function() if leaving[p] == began and p.Parent then noGo(p) end end) -- it took the order and did nothing with it: he stood there for ever with "a few seconds"
end
-- THE WORKBENCH AND THE NIGHT (Jamie, 29 Dec 22:42: "make it so I can do all the wand making stuff now", "give me buttons to go and see and try those out too"). The game's own bench and its own seven jobs, on a full
-- cupboard. Player attribute Away = "craft" | "night" while he is at one: the demo's own buttons keep out of the way (client/Demo). Nothing is saved: the demo has no Save.
local function cupboard()
	for id, m in Items.materials do if id ~= "none" and (m.kind == "wood" or m.kind == "core") then State.data.materials[id] = 99 end end
	for _, id in { "rope", "resin", "wax", "brass", "twig" } do if Items.materials[id] then State.data.materials[id] = 99 end end
	local known = {}
	for _, q in Items.patterns do if q.art then known[q.id] = 1 end end
	State.data.flags.patterns, State.data.flags.firstMade, State.data.flags.fine = known, true, true
	State.patch({ materials = State.data.materials, flags = State.data.flags, coins = 5000 })
end
local function arm(p: Player) -- nobody goes out at night without a wand: the last one he made here, or a good one off the shelf
	local info = Players.info(p)
	if not info or (info.wandId and State.data.wands[info.wandId]) then return end
	local mine, first = nil, nil
	for id, w in State.data.wands do
		first = first or id
		if w.maker == p.DisplayName then mine = id end
	end
	if not mine and not first then
		local w = WandMath.make({ id = Economy.wandId(), wood = "oak", core = "phoenix", rune = "spark", pattern = "twig", scores = { carve = 0.85, core = 0.85, bind = 0.85, flick = 0.85 }, maker = "The shelf" })
		Economy.addWand(w)
		first = w.id
	end
	Players.equip(p, mine or first)
end
local function home(p: Player)
	local root = Players.root(p)
	if root then Players.teleport(p, stand(), if road(at) then Set.stages[at].map else "Street") end
end
local function making(p: Player)
	cupboard()
	p:SetAttribute("Away", "craft")
	InspectStage.want() -- the close-up stages come in while the wand is being chosen
	Net.fire(p, "Open", "Craft", {})
	task.spawn(function() -- he may close the book without starting: the client says "back"; or he starts, and it ends when the wand does
		local idle = 0
		while p.Parent and p:GetAttribute("Away") == "craft" do
			task.wait(0.5)
			if Crafting.busy(p) then idle = 0 else idle += 0.5 end
			if idle > 600 then p:SetAttribute("Away", nil) end
		end
	end)
end
local function night(p: Player, id: string)
	if Night.live then return Net.fire(p, "Demo", { sub = "Somebody is already out tonight. Try again in a moment" }) end
	arm(p)
	p:SetAttribute("Away", "night")
	task.spawn(function()
		local ok, done = pcall(Night.tour, p, id)
		if not ok then warn("[Demo] night " .. id .. ": " .. tostring(done)) end
		if not p.Parent then return end
		p:SetAttribute("Away", nil)
		task.wait(0.2)
		home(p)
		if not ok or done ~= true then Net.fire(p, "Demo", { sub = "That one would not start. Try another" }) end
	end)
end
-- THE OWNER'S TEST HALL from the first screen (server/HallTest): a server of its own, and "My game (go home)" on its card brings him back here
local function hall(p: Player)
	local Test = require("./HallTest")
	if not Test.may(p) or p:GetAttribute("Away") ~= nil or leaving[p] or Test.going then return end
	Net.fire(p, "Demo", { sub = "Opening the Guild Hall. This takes a few seconds" })
	task.spawn(function()
		-- "demo": he came from the first screen, and "My game (go home)" brings him back to it (old PM: the join of Craft's and Hands' halves had lost the word)
		if not Test.go(p, "demo") and p.Parent then Net.fire(p, "Demo", { sub = "The Guild Hall would not open. Try again in a moment" }) end
	end)
end
function Demo.press(what: any, p: Player?)
	if what == "hall" then return if p then hall(p) else nil end
	if what == "play" and p then return play(p) end
	if what == "hall" and p then return hall(p) end -- "Guild Hall", the owner's fourth gold button (Jamie, 2 Jan 16:05)
	if p and type(what) == "string" and Players.info(p) then
		local away = p:GetAttribute("Away")
		if what == "hall" then -- the Guild Hall to try things in, for the owner alone (server/HallTest)
			if away == nil and not busy and require("./Owner").is(p) then task.spawn(function() require("./HallTest").go(p, "demo") end) end
			return
		end
		if what == "make" then return if away == nil and not busy then making(p) else nil end
		if what == "skip" then return Crafting.skip(p) end
		if what == "back" and away == "craft" then return if Crafting.busy(p) then nil else p:SetAttribute("Away", nil) end
		if what == "home" then
			if away == "night" then task.spawn(Night.tour, p, nil) elseif away == "craft" then p:SetAttribute("Away", nil) end
			return
		end
		local id = string.match(what, "^night:(%a+)$")
		if id then return if away == nil and not busy then night(p, id) else nil end
		if away ~= nil then return end
	end
	if busy or type(what) ~= "string" then return end
	if what == "up" or what == "back" then
		mode = "shop"
		go(if what == "up" then at % #Set.stages + 1 else (at - 2) % #Set.stages + 1)
	elseif what == "town" then
		mode = "town"
		if road(at) then go(4) else
			gone()
			gather()
			say()
		end
	elseif what == "shop" then
		mode = "shop"
		gone()
		gather()
		say()
	elseif what == "next" or what == "prev" then
		local first = mode ~= "people"
		mode = "people"
		if first then gather() end
		meet(if first and who > 0 then who elseif what == "next" then who + 1 else who - 1)
	end
end
function Demo.start()
	Cast.start()
	Players.home = function(p)
		local cf, key = Night.home(p)
		if cf then return cf, key end
		return stand()
	end
	Crafting.quit:Connect(function(p) if p.Parent and p:GetAttribute("Away") == "craft" then p:SetAttribute("Away", nil) end end) -- he has left the bench: the buttons of this screen are back at once
	Crafting.made:Connect(function(_, lead) if lead and lead.Parent and lead:GetAttribute("Away") == "craft" then lead:SetAttribute("Away", nil) end end)
	Players.left:Connect(function(p) if Night.live and Night.live.tour == p then Night.live.stop = 0 end end)
	Net.on("Demo", function(p, what) Demo.press(what, p) end)
	local Owner = require("./Owner")
	for _, p in Players.list() do Owner.mark(p) end
	Players.joined:Connect(Owner.mark)
	pcall(function() game:GetService("TeleportService").TeleportInitFailed:Connect(function(p, _, why)
		warn("[Demo] teleport: " .. tostring(why))
		if leaving[p] then noGo(p) else Net.fire(p, "Demo", { sub = "The Guild Hall would not open. Try again in a moment" }) end
	end) end)
	task.spawn(function()
		pcall(Economy.fresh)
		State.patch({ phase = "Demo", stage = 1, day = 1 })
		cupboard()
		Meshes.wait(45)
		Maps.load(Set.stages[1].map)
		Players.world = true
		gather()
		say()
		Town.start()
	end)
end
return Demo
