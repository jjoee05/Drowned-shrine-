--!nonstrict
-- THE PROVING FLOOR on this screen: two names, two bars, the rounds won, three-two-one, who took it. Owner: hands. Server: server/HallDuel (Net "Duel").
-- The two in the ring see it always, everybody else within 70 studs of the ring. My own side is always the left one. Somebody asking for a duel: the slip UI/Ask, as soon as I am free.
-- View.show(v) draws a state (tests and pictures)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Theme = require("./UI/Theme")
local C, F, box, text = Theme.C, Theme.F, Theme.box, Theme.text
local View: any = { v = nil }
local NEAR, WAITS, W = 70, 20, 1060 -- a duel is watched from all over the floor; one who only waits for somebody is news at the ring and nowhere else
local gui, canvas, top, big, sub, bigS, sides, mid, clock
local me = Players.LocalPlayer
local shown, lastN, lastState, lastRound = nil, nil, nil, nil
local function opt(n) local m = script.Parent:FindFirstChild(n) local ok, r = pcall(function() return m and require(m) end) return ok and r or nil end
local function build()
	gui = Theme.new("ScreenGui", { Name = "Duel", ResetOnSpawn = false, DisplayOrder = 6, ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, ClipToDeviceSafeArea = false, Enabled = false, Parent = me:WaitForChild("PlayerGui") })
	canvas = Theme.canvas(gui, "DuelCanvas")
	top = box(canvas, 0, 0, W, 150, { name = "Top", z = 2 })
	top.AnchorPoint, top.Position = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 14)
	box(top, 20, 4, W - 40, 112, { grad = { C.glass, C.glassLow }, corner = 14, trans = 0.25, stroke = 2, strokeColor = C.gilt, strokeTrans = 0.5, z = 1 })
	sides = {}
	for i = 1, 2 do
		local x = if i == 1 then 44 else W / 2 + 62
		local s = { won = {} }
		s.name = text(top, "", x, 12, 424, 46, { font = F.head, size = 36, color = C.cream, align = if i == 1 then "l" else "r", v = "m", scaled = true, min = 24, z = 3 })
		s.set, s.bar = Theme.meter(top, x, 60, 424, 34, { color = Theme.hex(if i == 1 then "#5fae7c" else "#e2503a"), z = 3 })
		if i == 2 then s.bar.Rotation = 180 end -- it empties towards the middle
		for k = 1, 2 do -- a round won
			s.won[k] = box(top, if i == 1 then x + (k - 1) * 34 else x + 424 - 24 - (k - 1) * 34, 92, 20, 20, { rot = 45, color = C.honey, stroke = 2, strokeColor = C.gilt, z = 4 })
		end
		sides[i] = s
	end
	mid = box(top, W / 2, 60, 104, 104, { anchor = { 0.5, 0.5 }, grad = { C.glass, C.glassLow }, corner = 0.5, stroke = 2.5, strokeColor = C.gilt, z = 4 })
	clock = text(mid, "", 0, 0, 104, 104, { font = F.title, size = 52, color = C.honey, align = "c", v = "m", z = 5 })
	big = text(canvas, "", 0, 0, 1400, 170, { font = F.title, size = 130, color = C.honey, align = "c", v = "m", stroke = 3, strokeColor = C.shadow, z = 6, scaled = true, min = 50, name = "Big" })
	big.AnchorPoint, big.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.36)
	bigS = Theme.new("UIScale", { Parent = big })
	sub = text(canvas, "", 0, 0, 1200, 56, { font = F.hand, size = 42, color = C.cream, align = "c", v = "m", stroke = 2, strokeColor = C.shadow, z = 6, scaled = true, min = 28, name = "Sub" })
	sub.AnchorPoint, sub.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.47)
end
local function say(a: string, b: string?, pop)
	local new = big.Text ~= a
	Theme.put(big, "Text", a)
	Theme.put(sub, "Text", b or "")
	if new and a ~= "" and pop ~= false then
		bigS.Scale = 1.5
		Theme.tween(bigS, 0.22, { Scale = 1 }, Enum.EasingStyle.Back)
	end
end
local WHY = { out = "out of the ring", time = "on time", left = "the other one has left" }
local function order(v) -- mine on the left
	if v.b and v.b.uid == tostring(me.UserId) then return v.b, v.a, true end
	return v.a, v.b, false
end
local function near(v): boolean
	local id = tostring(me.UserId)
	if v.a.uid == id or (v.b and v.b.uid == id) then return true end
	if View.ring == nil then
		local map = workspace:FindFirstChild("Area_hall")
		local m = map and map:FindFirstChild("Ring", true)
		View.ring = m and m.Position or nil
	end
	local c = me.Character
	local r = c and c:FindFirstChild("HumanoidRootPart")
	return View.ring ~= nil and r ~= nil and (r.Position - View.ring).Magnitude < (if v.state == "wait" then WAITS else NEAR)
end
-- THE THREE STRAW MEN get out of the way: one after the other they hop over the rail and watch from behind it; when it is over they hop back. Only the picture moves, on this screen (they have no collision).
local MEN = { HOP = 0.75, GAP = 0.16, OUT = 11.05, HIGH = 4.6 }
View.MEN = MEN
local men, menAt, menTo, menStep = nil, 0, 0, nil
function View.hop(rest: CFrame, ring: Vector3, u: number): CFrame -- 0 = in the ring, 1 = behind the rail
	local back = -rest.LookVector
	local far = MEN.OUT - (rest.Position - ring):Dot(back)
	local k = u * u * (3 - 2 * u)
	local lift = MEN.HIGH * 4 * u * (1 - u)
	local squash = math.sin(u * math.pi * 2) * 0.16 -- he leans into it, and back as he lands
	return CFrame.new(back * (far * k) + Vector3.new(0, lift, 0)) * rest * CFrame.Angles(squash, 0, 0)
end
function View.men(out: boolean)
	local to = if out then 1 else 0
	if menTo == to then return end
	local map = workspace:FindFirstChild("Area_hall")
	local marks = map and map:FindFirstChild("Markers")
	local ring = marks and marks:FindFirstChild("Ring")
	if not ring then return end
	if not men or men.map ~= map then
		men = { map = map, ring = ring.Position }
		for i = 1, 3 do
			local mark = marks:FindFirstChild("Straw" .. i)
			local best, d0 = nil, 3
			for _, m in map:GetDescendants() do
				if mark and m:IsA("Model") and string.find(m.Name, "straw_man", 1, true) then
					local p = m:FindFirstChildWhichIsA("BasePart", true)
					local d = p and ((p.Position - mark.Position) * Vector3.new(1, 0, 1)).Magnitude
					if d and d < d0 then best, d0 = m, d end
				end
			end
			if best then
				local parts = {}
				for _, p in best:GetDescendants() do if p:IsA("BasePart") then table.insert(parts, { p = p, off = mark.CFrame:ToObjectSpace(p.CFrame) }) end end
				table.insert(men, { rest = mark.CFrame, parts = parts, u = 0 })
			end
		end
		if #men == 0 then men = nil return end -- not here yet: asked again at the next word
	end
	menTo, menAt = to, 0
	if menStep then return end
	menStep = RunService.Heartbeat:Connect(function(dt)
		menAt += dt
		local busy = false
		if not men.map.Parent then busy = false
		else
			for i, m in men do
				if type(i) ~= "number" then continue end
				if menAt > (i - 1) * MEN.GAP and m.u ~= menTo then
					m.u = if menTo == 1 then math.min(1, m.u + dt / MEN.HOP) else math.max(0, m.u - dt / MEN.HOP)
					local cf = View.hop(m.rest, men.ring, m.u)
					for _, e in m.parts do if e.p.Parent then e.p.CFrame = cf * e.off end end
				end
				if m.u ~= menTo then busy = true end
			end
		end
		if not busy then
			menStep:Disconnect()
			menStep = nil
			if not men.map.Parent then men, menTo = nil, 0 end
		end
	end)
end
function View.show(v)
	if not gui then build() end
	View.men(type(v) == "table" and v.b ~= nil)
	View.v = v
	if not v or not v.a then
		gui.Enabled = false
		shown, lastState = nil, nil
		return
	end
	local a, b, turned = order(v)
	for i, e in { a, b or false } do
		local s = sides[i]
		Theme.put(s.name, "Text", if e then e.name else "who steps in?")
		s.set(if e then e.hp / 100 else 0, lastRound ~= v.round)
		for k = 1, 2 do s.won[k].BackgroundTransparency = if e and e.wins >= k then 0 else 0.85 end
	end
	lastRound = v.round
	local id = tostring(me.UserId)
	local inIt = a.uid == id
	local last = v.last
	local winner = if last == 1 then v.a elseif last == 2 then v.b else nil
	if v.state == "wait" then say("", if inIt then "You have the ring. Whoever steps in opposite has a duel with you." else "", false)
	elseif v.state == "between" then say(if not winner then "Nobody's round" elseif winner.uid == id then "Your round" else `{winner.name}'s round`, WHY[v.why or ""])
	elseif v.state == "over" then say(if not winner then "Even" elseif winner.uid == id then "You have won" else `{winner.name} has won`, WHY[v.why or ""] or `{math.max(a.wins, b and b.wins or 0)} to {math.min(a.wins, b and b.wins or 0)}`)
	elseif v.state == "fight" and lastState ~= "fight" then say("Go") task.delay(0.8, function() if View.v == v or (View.v and View.v.state == "fight") then say("") end end) end
	if v.state ~= lastState then
		if v.state == "over" or v.state == "between" then Theme.sound(if winner and inIt and winner.uid ~= id then "bad" else "good", { vol = 0.7 }) elseif v.state == "fight" then Theme.sound("bell", { vol = 0.7 }) end
	end
	lastState = v.state
	View.step()
end
function View.isUp(): boolean return gui ~= nil and gui.Enabled == true end -- the bar is on the screen (client/Hud: notes go under it on a phone)
function View.mine(): boolean -- I am one of the two, and it has begun
	local v, id = View.v, tostring(me.UserId)
	return type(v) == "table" and v.a ~= nil and v.b ~= nil and v.b ~= false and (v.a.uid == id or v.b.uid == id)
end
function View.step()
	local v = View.v
	if not v or not v.a then return end
	local on = near(v)
	if on then -- somebody else's duel never lies over the trading cloth or any other page of mine
		local UI = opt("UI")
		if UI and UI.busy and UI.busy() then on = false end
	end
	if gui.Enabled ~= on then gui.Enabled = on end
	if not on then return end
	local left = math.max(0, v.t - workspace:GetServerTimeNow())
	if v.state == "count" then
		Theme.put(clock, "Text", if v.round > 0 then `{({ "I", "II", "III", "IV", "V" })[v.round] or v.round}` else "")
		local k = math.ceil(left)
		if k > 3 then say(`Round {v.round}`) elseif k >= 1 then
			if lastN ~= k then Theme.sound("tick", { vol = 0.8 }) end
			say(tostring(k), "Stay in the ring")
		end
		lastN = k
	elseif v.state == "fight" then Theme.put(clock, "Text", tostring(math.ceil(left)))
	else Theme.put(clock, "Text", "") end
end
function View.asked(q) -- somebody wants a duel with me
	local UI = opt("UI")
	if not UI then return end
	task.spawn(function()
		local t = os.clock()
		while UI.busy() and os.clock() - t < 14 do task.wait(0.3) end
		local left = 19 - (os.clock() - t)
		if UI.busy() or left < 4 then return Net.send("Duel", "no") end
		UI.open("Ask", { title = `{q.name} asks you for a duel`, text = "A friendly one, best of three. Nobody loses anything.", yes = "Step into the ring", no = "Not now", seconds = left, on = function(yes) Net.send("Duel", if yes then "yes" else "no") end })
	end)
end
function View.start()
	Net.on("Duel", function(v)
		if type(v) == "table" and v.ask then return View.asked(v.ask) end
		View.show(v)
	end)
	local due = 0
	RunService.Heartbeat:Connect(function(dt)
		if not View.v then return end
		due -= dt
		if due > 0 then return end
		due = 0.1
		View.step()
	end)
end
return View
