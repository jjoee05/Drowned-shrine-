--!nonstrict
-- Ordinary life on Lantern Lane: people walking past the shop, and the cat. Owner: core.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.Net)
local Actor = require(Shared.Actor)
local Prompt = require(Shared.Prompt)
local CaseGen = require(Shared.CaseGen)
local Regulars = require(Shared.Story.Regulars)
local Maps = require("./Maps")
local State = require("./State")
local Players = require("./Players")
local Economy = require("./Economy")
local Cast = require("./Cast")
local Town = {}
local rng = Cast.rng
local WALKERS = 2 -- the first of them is often two people
local function awake(): boolean
	local p = State.data.phase
	return p == "Demo" and State.data.stage > 1 or p == "Title" or p == "Dawn" or p == "Day" or p == "Closing"
end
local function points(): { Vector3 }
	local r = {}
	for i = 1, 6 do
		local cf = Maps.marker("WalkA" .. i, if Cast.onRoad() then Cast.shop() else "Street")
		if cf then table.insert(r, cf.Position) end
	end
	return r
end
-- YOUR WANDS LIVE HERE (31 Dec). Who bought one comes past again on another day with it in his hand, and does something with it when you are near: what it does depends on how well you made it. Owner of this part: cast
local WELL = { "Look! LOOK! It does it every time! I've stopped using matches!", "I showed my sister. She's coming on market day. She's bringing the good purse.", "Still humming. I hold it when I can't sleep. Don't tell anyone.",
	"The dog follows it about. I think he likes it better than me.", "I found my spectacles with it! They were on my head. But it KNEW.", "Best thing I own. I own a cow." }
local FAIR = { "It works if you ask it twice. So does my husband.", "A bit of a lean to the left. I've started standing on the right.", "It lit the stove! And the tea towel. But it lit the stove!" }
local BADLY = { "It's never done that in the house.", "It's all right! It's all right. It was an old hat.", "That's the third eyebrow this week." }
local told = {} -- who has shown off already today
local function here(person) -- nobody is in two places at once: not in the street twice, nor strolling by on the day he comes to the counter
	if State.data.phase == "Day" then
		for _, c in require("./Customers").today or {} do if type(c.look) == "table" and c.look.person == person then return true end end
	end
	for _, a in Actor.folder():GetChildren() do
		local l = a:GetAttribute("Look")
		if type(l) == "string" and string.find(l, `"{person}"`, 1, true) then return true end
	end
	return false
end
local function buyer()
	local can = {}
	for _, r in State.data.records or {} do
		if r.outcome == "sold" and r.model and type(r.look) == "table" and r.look.person and r.day < State.data.day and not told[r.name .. State.data.day] and not here(r.look.person) then table.insert(can, r) end
	end
	return can[math.max(1, math.ceil(rng() * #can))]
end
local function someone()
	local from = math.floor(rng() * #Regulars.list)
	for i = 1, #Regulars.list do -- everybody is asked, not eight of them
		local r = Regulars.list[(from + i * 5) % #Regulars.list + 1]
		if not here(r.id) then return r.id end
	end
	return nil
end
local function shows(a, r, near: BasePart)
	told[r.name .. State.data.day] = true
	a:SetAttribute("LookAt", near.Position + Vector3.new(0, 1.6, 0))
	local good = r.grade or 50
	local tip = a.CFrame * CFrame.new(0.5, 3.9, -2.2)
	Actor.anim(a, "flick")
	task.wait(0.55)
	if not a.Parent then return end
	if good >= 60 then
		Net.all("Sound", "sparkle", tip.Position, { vol = 0.6 })
		Net.all("FX", "sparkle", tip, {})
		if good >= 78 then Net.all("FX", "confetti", tip * CFrame.new(0, 1.5, 0), {}) end
	elseif good >= 35 then
		Net.all("Sound", "flick", tip.Position)
		Net.all("FX", "embers", tip, {})
	else
		Net.all("Sound", "wand_fizzle", tip.Position)
		Net.all("FX", "soot", tip, {})
	end
	task.wait(0.7)
	if not a.Parent then return end
	local list = if good >= 60 then WELL elseif good >= 35 then FAIR else BADLY
	local text = list[math.floor(rng() * #list) + 1]
	a:SetAttribute("Mood", if good >= 60 then "jolly" elseif good >= 35 then "happy" else "nervous")
	if State.data.customer == nil and State.data.mission == nil then Cast.say(r.name, text, { actor = a, wait = false, anim = if good >= 35 then "show" else "startle" }) -- nobody is being served: it may be read as well as heard
	else
		Actor.anim(a, if good >= 35 then "cheer" else "startle")
		Actor.say(a, text)
	end
	Net.all("Toast", { text = `{r.name} still has {r.wand or "your wand"}`, tone = "good", icon = "wand" })
	if good >= 60 then Economy.rep(0.3) end
	task.wait(3.4)
	if a.Parent then
		a:SetAttribute("LookAt", nil)
		Actor.anim(a, "idle")
	end
end
-- one passer-by: a new face every time they have gone round the corner
local function passer(k: number)
	task.wait(4 * k + rng() * 5)
	while true do
		local pts = points()
		if not awake() or #pts < 2 or Cast.onRoad() and k > 1 then -- a forest road is not a high street: one traveller at a time
			task.wait(3)
			continue
		end
		local dir = if rng() < 0.5 then 1 else -1
		local i = if dir == 1 then 1 else #pts
		local side = Vector3.new((rng() - 0.5) * 2, 0, rng() - 0.5)
		local mine = if State.data.phase == "Day" and rng() < 0.55 then buyer() else nil
		local look = if mine then mine.look else CaseGen.look(rng)
		if not mine then look.person = someone() or look.person end -- the same faces that come to the counter, but never one who stands there now
		local a = Actor.spawn("customer", CFrame.new(pts[i] + side), { Look = look, Who = "passer", Holding = mine and mine.model or nil }, nil, "Passer")
		local speed = 3.9 + rng() * 1.3
		-- two who go together: side by side, at one pace, looking at each other now and then more than at the road
		local b, sideB = nil, nil
		if k == 1 and not Cast.onRoad() and rng() < 0.6 then
			local ahead = pts[i + dir] - pts[i]
			local apart = Vector3.new(-ahead.Z, 0, ahead.X).Unit * (if rng() < 0.5 then 0.97 else -0.97)
			side, sideB = side - apart, side + apart -- the middle of the way is between them
			local lookB = CaseGen.look(rng)
			lookB.person = someone() or lookB.person
			b = Actor.spawn("customer", CFrame.new(pts[i] + sideB), { Look = lookB, Who = "passer" }, nil, "Passer")
			speed = math.min(speed, 4.1)
			a:SetAttribute("With", true)
			Actor.mate[a], Actor.mate[b] = b, a
			b:SetAttribute("With", true)
			task.spawn(function()
				while a.Parent and b.Parent do
					task.wait(2.5 + rng() * 4)
					local x, y = a, b
					if rng() < 0.5 then x, y = b, a end
					if not (x.Parent and y.Parent) then break end
					if not x:GetAttribute("LookAt") then
						local t = 0
						while t < 1.6 and x.Parent and y.Parent do -- where the other is while both go on
							x:SetAttribute("LookAt", y.Position + Vector3.new(0, 4.6, 0))
							if t == 0 and rng() < 0.4 then Net.all("Sound", "murmur", x.Position, { vol = 0.3 }) end
							t += task.wait(0.2)
						end
						if x.Parent then x:SetAttribute("LookAt", nil) end
					end
				end
			end)
		end
		local met = false
		while a.Parent and pts[i + dir] and awake() do
			i += dir
			local there = true
			if b and b.Parent then -- whoever was held up (a puddle, somebody in the way) catches up, and the one in front dawdles: they arrive together
				there = false
				local on = ((pts[i] - a.Position) * Vector3.new(1, 0, 1)).Unit
				local mate = b
				local function keep(x, y) return function() return speed * math.clamp(1 + 0.45 * (y.Position - x.Position):Dot(on), 0.45, 1.5) end end
				task.spawn(function()
					Actor.walk(mate, { pts[i] + sideB }, keep(mate, a))
					there = true
				end)
				if not Actor.walk(a, { pts[i] + side }, keep(a, mate)) then break end
			elseif not Actor.walk(a, { pts[i] + side }, speed) then break end
			for _ = 1, 30 do if there or not (b and b.Parent) then break end task.wait(0.1) end
			-- stop at the window, wave at whoever is about, or just get on with it
			local near = nil
			for _, p in Players.list() do
				local r = Players.root(p)
				if r and (r.Position - a.Position).Magnitude < 14 then near = r end
			end
			if near and mine and not met then
				met = true
				if b and b.Parent then
					b:SetAttribute("LookAt", a.Position + Vector3.new(0, 4, 0))
					task.delay(1.6, function() if b.Parent then Actor.anim(b, if (mine.grade or 50) >= 35 then "clap" else "startle") end end)
				end
				shows(a, mine, near)
				if b and b.Parent then b:SetAttribute("LookAt", nil) end
			elseif near and not met and rng() < 0.6 then
				met = true
				a:SetAttribute("LookAt", near.Position + Vector3.new(0, 1.6, 0))
				Actor.anim(a, if rng() < 0.6 then "wave" else "nod")
				task.wait(1.8)
				a:SetAttribute("LookAt", nil)
			elseif rng() < 0.3 then
				local shop = Cast.spot("Door").Position
				a:SetAttribute("LookAt", shop + Vector3.new(0, 6, 0))
				Actor.anim(a, if rng() < 0.5 then "point" else "think")
				task.wait(2 + rng() * 2)
				a:SetAttribute("LookAt", nil)
			end
		end
		Actor.mate[a] = nil
		if b then Actor.mate[b] = nil end
		a:Destroy()
		if b then b:Destroy() end
		task.wait(3 + rng() * 14)
	end
end
-- the cat: owns the lane, sits where it likes, may be stroked
local function cat()
	task.wait(3)
	local home = (if Cast.onRoad() then Cast.spot("PipSpot") else Maps.marker("QueueEnd", "Street")) or Cast.spot("PipSpot")
	local a = Actor.spawn("cat", home, { Who = "cat" }, nil, "Cat")
	local strokes = 0
	local handle = Instance.new("Part") -- the prompt needs something with a little height
	handle.Name = "CatPrompt"
	handle.Size = Vector3.new(1, 1, 1)
	handle.Transparency = 1
	handle.Anchored = true
	handle.CanCollide, handle.CanQuery, handle.CanTouch = false, false, false
	handle.Parent = a
	local busy = false
	Prompt.make(handle, { action = "Stroke", object = "The cat", dist = 6 }, function(p)
		if busy then return end
		busy = true
		strokes += 1
		Economy.stat(p, "cat", 1)
		local bite = strokes % 7 == 0
		Actor.anim(a, if bite then "hiss" else "purr")
		Net.all("Sound", if bite then "cat_hiss" else "cat_purr", a.Position)
		Cast.toast(if bite then "cat_bite" else "cat_stroke", { player = p.DisplayName }, if bite then "The cat has decided that was enough." else "The cat permits it.", "info", "heart", { p })
		task.wait(3)
		busy = false
	end)
	while a.Parent do
		if not busy then
			local spots = {}
			local inside = State.data.stage >= 3 and State.data.upgrades.cat_basket
			for _, n in if inside then { "Queue2", "Bench", "AmbroseSpot", "Till", "Door" } else { "QueueEnd", "PipSpot", "BrackSpot", "TansySpot", "QueueStart" } do table.insert(spots, Cast.spot(n)) end
			local to = spots[math.max(1, math.ceil(rng() * #spots))].Position + Vector3.new((rng() - 0.5) * 4, 0, (rng() - 0.5) * 2)
			local corner = nil
			if corner then to = corner.Position + Vector3.new(4, 0, -3) end
			if (to - a.Position).Magnitude > 400 then Actor.move(a, CFrame.new(to)) end -- we have moved to town: the cat was there first
			Actor.anim(a, "walk")
			for _, target in Cast.path(to, a.Position) do
				while a.Parent and not busy do
					local d = (target - a.Position) * Vector3.new(1, 0, 1)
					if d.Magnitude < 0.3 then break end
					local dt = task.wait(0.06)
					local pos = a.Position + d.Unit * math.min(d.Magnitude, 4.5 * dt)
					pos = Vector3.new(pos.X, a.Position.Y + (target.Y - a.Position.Y) * math.min(1, dt * 2), pos.Z)
					Actor.move(a, CFrame.lookAt(pos, pos + (a.CFrame.LookVector * Vector3.new(1, 0, 1)):Lerp(d.Unit, math.min(1, dt * 7)) + d.Unit * 0.01), 4.5)
					handle.CFrame = a.CFrame * CFrame.new(0, 0.8, 0)
				end
			end
			if not busy then
				a:SetAttribute("Speed", 0)
				if corner then
					Actor.move(a, CFrame.lookAt(a.Position, Vector3.new(corner.Position.X, a.Position.Y, corner.Position.Z)), 0)
					Actor.anim(a, "hiss")
				else
					Actor.anim(a, if rng() < 0.4 then "sleep" else "sit")
				end
			end
		end
		local t = 0
		local stay = 8 + rng() * 22
		local function watching() return State.data.odd ~= nil and (State.data.odd.on or {}).S8 ~= nil end
		local was = watching()
		while (t < stay or was) and was == watching() and not (busy and t > 4) do t += task.wait(0.5) end
	end
end
function Town.start()
	for k = 1, WALKERS do task.spawn(passer, k) end
	task.spawn(cat)
	require("./Crowd").start() -- they watch you practise
end
return Town
