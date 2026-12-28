--!nonstrict
-- The shop goes wrong, as this player sees it. Owner: shop. Reads State.odd (server/ShopOdds) and moves this player's copy of the Odd_ groups in world/lib/shop_one.luau.
-- Changes are made at once, never eased: the server waited until nobody was looking. Bolder steps (1..3) turn further, breathe deeper. The chalk ring stays all day in the colour of the Mark.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Odd = require(Shared.ShopOdd)
local ClientState = require("./ClientState")
local View = {}
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, rad, pi = math.sin, math.rad, math.pi
local Audio
local b, count, t, creak = nil, -1, 0, 0
local rings = {}
local function partsOf(m) local l = {} for _, d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(l, d) end end return l end
local function group(m, n, only)
	local x = m:FindFirstChild(n, true)
	if not x then return nil end
	local e = { pivot = x:GetAttribute("Pivot"), list = {}, lights = {} }
	for _, p in partsOf(x) do if not only or p.Name == only then table.insert(e.list, { p = p, rest = p.CFrame }) end end
	for _, d in x:GetDescendants() do if d:IsA("Light") then table.insert(e.lights, { l = d, full = d.Brightness }) end end
	return if #e.list > 0 then e else nil
end
local function turn(e, cf) for _, q in e.list do if q.p.Parent then q.p.CFrame = cf * q.rest end end end
local function about(e, r) return e.pivot * r * e.pivot:Inverse() end
local function toggle(m, key, on)
	local x = m:FindFirstChild("Toggle_" .. key, true)
	if not x then return end
	for _, d in x:GetDescendants() do
		if d:IsA("BasePart") then d.Transparency = if on then d:GetAttribute("ShowT") or 0 else 1 elseif d:IsA("Light") then d.Enabled = on elseif d:IsA("SurfaceGui") then d.Enabled = on end
	end
end
local function restore()
	if not b then return end
	for _, e in b.g do
		turn(e, CF())
		for _, l in e.lights do if l.l.Parent then l.l.Brightness = l.full end end
	end
end
local function bind(m)
	restore()
	b = { m = m, g = {}, on = {} }
	for id, q in { S3 = { "Odd_Lantern1" }, S4 = { "Odd_Portrait" }, S6 = { "Odd_Box6" }, S7 = { "Odd_Floorboard" }, S9 = { "Odd_ClockHour" }, S9m = { "Odd_ClockMinute" }, S14 = { "Odd_Skeleton", "skull" } } do b.g[id] = group(m, q[1], q[2]) end
	local mine = m:FindFirstChild("Name7", true) -- everybody reads their own name on the seventh lamp
	local gui = mine and mine:FindFirstChildOfClass("SurfaceGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label and Players.LocalPlayer then label.Text = Players.LocalPlayer.DisplayName end
	View.apply(true)
end
-- ── S5: the tall mirror. Real doubles behind the glass, turned over left for right; when it goes wrong they are late ─────────────────────────────
local GLASS = V3(37.35, 4.8, 23.2)
local doubles, StandIns, Rig = {}, nil, nil
local function flipX(cf) -- the same pose on the other side of the glass
	local p, x, y, z = cf.Position, cf.XVector, cf.YVector, cf.ZVector
	return CFrame.fromMatrix(V3(2 * GLASS.X - p.X, p.Y, p.Z), V3(x.X, -x.Y, -x.Z), V3(-y.X, y.Y, y.Z), V3(-z.X, z.Y, z.Z))
end
View.flipX = flipX
View.late = { 0.6, 1.1, 1.9 }
local function dropDouble(p)
	if doubles[p] then doubles[p].rig:destroy() doubles[p] = nil end
end
local function animOf(model)
	local f = script.Parent:FindFirstChild("Anim")
	f = f and f:FindFirstChild(model)
	local ok, fn = false, nil
	if f then ok, fn = pcall(require, f) end
	return ok and fn or StandIns.anim(model)
end
local function newDouble(p)
	local meshes = RS:FindFirstChild("Meshes")
	if not meshes or not meshes:GetAttribute("Ready") then return nil end
	local ok, look = pcall(function() return game:GetService("HttpService"):JSONDecode(p:GetAttribute("Look")) end)
	local model, l = StandIns.cast(p:GetAttribute("Model") or "apprentice", if ok then look else {}, p)
	local rig = Rig.new(model, l, workspace, meshes)
	if not rig then return nil end
	return { rig = rig, anim = animOf(model), hist = {}, s = { anim = "idle", animT = 0, speed = 0, tells = {}, seed = p:GetAttribute("Seed") or 1, attr = function(n) return p:GetAttribute(n) end } }
end
local function mirror(dt, bold)
	local cam = workspace.CurrentCamera
	local eye = cam and cam.CFrame.Position
	local use = eye and eye.X < GLASS.X and (eye - GLASS).Magnitude < 26 and StandIns ~= nil
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local near = use and r and r.Position.X < GLASS.X and GLASS.X - r.Position.X < 6 and math.abs(r.Position.Z - GLASS.Z) < 9 and r.Position.Y < 8
		if not near then dropDouble(p) continue end
		local d = doubles[p] or newDouble(p)
		if not d then continue end
		doubles[p] = d
		local h = d.hist
		table.insert(h, { t = t, cf = r.CFrame * CF(0, -3, 0), v = (r.AssemblyLinearVelocity * V3(1, 0, 1)).Magnitude, anim = p:GetAttribute("Anim") or "idle", t0 = p:GetAttribute("AnimT0"), now = workspace:GetServerTimeNow() })
		while #h > 2 and h[2].t < t - 2.5 do table.remove(h, 1) end
		local late, q = if bold then View.late[bold] else 0, h[1]
		for i = #h, 1, -1 do if h[i].t <= t - late then q = h[i] break end end
		local s = d.s
		s.speed += (q.v - s.speed) * math.min(1, dt * 10)
		s.anim, s.animT, s.root = q.anim, math.max(0, q.now - (q.t0 or q.now)), q.cf
		if d.anim then pcall(d.anim, d.rig, s, q.now, dt) end
		d.rig:apply(q.cf * (d.rig.mem.rootOffset or CF()))
		local cfs = d.rig._cfs
		for i, c in cfs do cfs[i] = flipX(c) end
		workspace:BulkMoveTo(d.rig._parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local here = Players:GetPlayers()
	for p in doubles do if not table.find(here, p) then dropDouble(p) end end -- he has left the game
end
-- ── S11: from inside, one more in the street than from the step. He is only there for eyes behind the glass ─────────────────────────────
local waiting = nil
local function figure(at)
	local f = Instance.new("Model")
	f.Name = "OneMore"
	local function p(shape, size, cf)
		local q = Instance.new("Part")
		q.Shape, q.Size, q.Material, q.Color = shape, size, Enum.Material.Fabric, Color3.fromHex("#1a1a22")
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
		q.CFrame = CF(at) * cf
		q.Parent = f
	end
	local B, C = Enum.PartType.Ball, Enum.PartType.Cylinder
	p(C, V3(3.4, 1.5, 1.5), CF(0, 1.7, 0) * A(0, 0, pi / 2)) -- a long coat
	p(C, V3(1.5, 1.75, 1.75), CF(0, 3.7, 0) * A(0, 0, pi / 2))
	p(B, V3(1.9, 1.9, 1.9), CF(0, 4.3, 0))
	for _, s in { -1, 1 } do p(C, V3(2.7, 0.55, 0.55), CF(0.95 * s, 3.1, 0.05) * A(0, 0, pi / 2 + 0.08 * s)) end
	p(B, V3(1.1, 1.1, 1.1), CF(0, 5.5, 0))
	p(C, V3(0.12, 2.1, 2.1), CF(0, 5.9, 0) * A(0, 0, pi / 2)) -- and a hat
	p(C, V3(0.9, 1.15, 1.15), CF(0, 6.35, 0) * A(0, 0, pi / 2))
	return f
end
local function oneMore(bold)
	local cam = workspace.CurrentCamera
	local e = cam and cam.CFrame.Position
	local inside = bold and e and e.Z > 1.6 and e.X > -15 and e.X < 15 and e.Y < 12
	if not inside then
		if waiting then waiting.m:Destroy() waiting = nil end
		return
	end
	if waiting and waiting.k == bold then return end
	if waiting then waiting.m:Destroy() end
	waiting = { m = figure(V3(6.4, 0, ({ -9, -6.6, -4.2 })[bold])), k = bold } -- nearer the glass with every customer
	waiting.m.Parent = workspace
end
local CENTRE = V3(1, 5, 12)
local function ring(id, colour)
	if rings[id] then return end
	local at, r, up
	local anchors = { S1 = "Odd_Stool1", S2 = "Odd_PriceBoard", S9 = "Odd_Clock", S10 = "Odd_Records", S12 = "Toggle_Wrong_S12", S13 = "Toggle_Wrong_S13", S5 = "MirrorGlass", S15 = "Odd_DeadLamps", S8 = "CatCorner", S11 = "OddWindow" }
	local e = b.g[id]
	local x = b.m:FindFirstChild(anchors[id] or "", true)
	local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	for _, p in if x then (if x:IsA("BasePart") then { x } else partsOf(x)) elseif e then (function() local l = {} for _, q in e.list do table.insert(l, q.p) end return l end)() else {} do
		local c, s = p.CFrame.Position, p.Size.Magnitude * 0.3
		lo, hi = V3(math.min(lo.X, c.X - s), math.min(lo.Y, c.Y - s), math.min(lo.Z, c.Z - s)), V3(math.max(hi.X, c.X + s), math.max(hi.Y, c.Y + s), math.max(hi.Z, c.Z + s))
	end
	if hi.X < lo.X then return end
	at, r = (lo + hi) / 2, math.clamp((hi - lo).Magnitude * 0.36, 0.9, 3.4)
	if id == "S5" or id == "S11" then r = 2.6 elseif id == "S15" then at, r = V3(29.5, 8.2, at.Z), 2.2 elseif id == "S8" then r = 2 end
	local floor = id == "S8" or lo.Y < 1.2 and hi.Y < 3.2
	local frame
	if floor then frame = CF(at.X, math.max(lo.Y, 0) + 0.09, at.Z) * A(-pi / 2, 0, 0)
	else
		local out = V3(CENTRE.X - at.X, 0, CENTRE.Z - at.Z)
		if id == "S5" then out = V3(-1, 0, 0) elseif id == "S11" then out = V3(0, 0, 1) elseif id == "S15" then out = V3(0, 0, -1) end -- flat on its own glass
		frame = CFrame.lookAt(at, at - (if out.Magnitude > 0.5 then out.Unit else V3(0, 0, -1))) * CF(0, 0, math.min(1, r * 0.5) + 0.25)
	end
	local f = Instance.new("Folder")
	f.Name = "ChalkRing_" .. id
	local n = 22
	for i = 1, n do -- drawn by hand in one go: it does not quite meet
		local a = i / (n + 0.8) * 2 * pi
		local rr = r * (1 + 0.035 * sin(a * 3 + #id) + 0.03 * i / n)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.Color = Enum.Material.Neon, Color3.fromHex(Odd.colors[colour] or "#f6f2e6")
		p.Transparency = 0.12 + 0.3 * math.abs(sin(i * 12.9)) -- chalk skips on a rough surface
		p.Size = V3(2 * pi * rr / n * 1.04, 0.075, 0.03)
		p.CFrame = frame * CF(math.cos(a) * rr, sin(a) * rr, 0) * A(0, 0, a + pi / 2)
		p.Parent = f
	end
	f.Parent = workspace
	rings[id] = f
end
function View.apply(all)
	if not b then return end
	local o = ClientState.data.odd or {}
	local on = o.on or {}
	for _, q in Odd.list do
		local id, k = q.id, on[q.id]
		if all or b.on[id] ~= k then
			b.on[id] = k
			local e = b.g[id]
			if id == "S1" or id == "S12" or id == "S13" or id == "S15" then toggle(b.m, "Wrong_" .. id, k ~= nil)
			elseif id == "S2" or id == "S10" then toggle(b.m, "Wrong_" .. id, k ~= nil) toggle(b.m, "Right_" .. id, k == nil)
			elseif id == "S3" and e then for _, l in e.lights do l.l.Brightness = if k then l.full * (if k >= 2 then 0 else 0.12) else l.full end
			elseif id == "S4" and e then turn(e, if k then about(e, A(0, rad(({ 40, 115, 180 })[k]), 0)) else CF())
			elseif e and not k then
				turn(e, CF())
				if id == "S9" and b.g.S9m then turn(b.g.S9m, CF()) end
			end
		end
	end
	for id, c in o.rings or {} do ring(id, c) end
	for id, f in rings do if not (o.rings or {})[id] then f:Destroy() rings[id] = nil end end
end
local function near() -- whoever the skull points at: the closest player to it, on this screen the same for all
	local best, bd
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
		local d = r and (r.Position - V3(29.5, 30, 14)).Magnitude
		if d and (not bd or d < bd) then best, bd = r, d end
	end
	return best
end
function View.step(dt)
	t += dt
	local m = workspace:FindFirstChild("Shop" .. tostring(ClientState.data.stage or 1))
	if not m then
		if b then b, count = nil, -1 end
		return
	end
	if not b or b.m ~= m then
		local n = #m:GetDescendants() -- wait until its pieces have stopped arriving
		if n == count and m:FindFirstChild("Odd_Stool1", true) then bind(m) end
		count = n
		if not b or b.m ~= m then return end
	end
	local on = b.on
	mirror(dt, on.S5)
	oneMore(on.S11)
	if on.S6 and b.g.S6 then
		local e = b.g.S6
		local k = 0.02 + 0.02 * on.S6
		local breath = math.max(0, sin(t * 1.7)) ^ 0.7 -- in slowly, out, and a pause
		turn(e, about(e, CF(0, k * breath, 0) * A(rad(2.2 * on.S6 * breath), 0, 0)))
	end
	if on.S7 and b.g.S7 then
		creak -= dt
		if creak <= 0 then
			creak = 7 - 1.6 * on.S7
			if Audio and Audio.play then pcall(Audio.play, "creak", b.g.S7.pivot.Position, { vol = 0.35 + 0.15 * on.S7, pitch = 0.8 }) end
		end
		local k = math.clamp((creak - (6.2 - 1.6 * on.S7)) / 0.8, 0, 1) -- it gives, as if somebody had stepped on it
		turn(b.g.S7, about(b.g.S7, CF(0, 0.05 * on.S7 - 0.05 * k, 0) * A(0, 0, rad(0.7 * on.S7)))) -- one end stands proud, for whoever plays without sound
	end
	if on.S9 and b.g.S9 and b.g.S9m then
		local a = t * 0.5 * on.S9
		turn(b.g.S9, about(b.g.S9, A(0, 0, a / 12)))
		turn(b.g.S9m, about(b.g.S9m, A(0, 0, a)))
	end
	if on.S14 and b.g.S14 then
		local r = near()
		if r then
			local l = b.g.S14.pivot:PointToObjectSpace(r.Position)
			turn(b.g.S14, about(b.g.S14, A(0, math.clamp(math.atan2(-l.X, -l.Z), -0.9, 0.9) * on.S14 / 3, 0)))
		end
	end
end
function View.init()
	pcall(function() StandIns, Rig = require("./StandIns"), require(Shared.Rig) end)
	local m = script.Parent:FindFirstChild("Audio")
	local ok, r = pcall(require, m)
	Audio = m and ok and r or nil
end
function View.start()
	ClientState.changed:Connect(function(p) if p.odd ~= nil or p.stage ~= nil then View.apply(false) end end)
	RunService.RenderStepped:Connect(View.step)
end
function View.debugDoubles() local n = 0 for _ in doubles do n += 1 end return n end
function View.debugAt() for _, d in doubles do return d.rig._cfs[1] and d.rig._cfs[1].Position end return nil end
return View
