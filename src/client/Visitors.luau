--!nonstrict
-- WHAT A VISITOR DOES TO THE PLACE. Owner: cast. Server: server/Visitors, server/Visits. Hears MissionCue:
--   visit_dark {t0, from, speed, spare?, all?}   the lights go out, one after another, as the wave passes them (studs a second from `from`). spare = the counter: its own flame only cowers. all = that one too
--   visit_relight {t0, from, speed}              and come back the same way, each with a little jump, the way a wick catches
--   visit_lock {a, k, at, color, mine?} | nil    two spells against each other: k 0..1 = how far his has been pushed back. The lamps of the street come on with it. {a, burst = true} = it broke, on you
-- A light is put out by taking it out of the world (Parent = nil) and lit by putting it back. LaneLight, Flames and the shop front go on writing brightness into it meanwhile and need to know nothing of this.
-- Visitors.gust(at, r) every flame within r lies down and gets up again     Visitors.level() → 0..1 how dark it is      Visitors.count() → out, all
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RS = game:GetService("ReplicatedStorage")
local Shared = RS:WaitForChild("Shared")
local Net = require(Shared.Net)
local Draw = require("./Missions/_draw")
local V3, CF = Vector3.new, CFrame.new
local Visitors = {}
local set = nil -- { items = {{list = {inst, parent}, panes, at, out}}, grade }
local wave = nil -- { on = going out, from, speed, t0, spare, all }
local dark, goal = 0, 0
local grade
local lock = nil
local function sib(name)
	local s = script.Parent:FindFirstChild(name)
	local ok, m = pcall(function() return s and require(s) end)
	return if ok then m else nil
end
local Camera, FX, Audio, Viewmodel
local function now() return workspace:GetServerTimeNow() end
local function since(t) return if type(t) == "number" and math.abs(now() - t) < 6 then t else now() end -- a late or lost clock starts the wave when the news arrives
local function belongs(m) -- places and the lamps other modules made for them. Never people, spells or the player's own hands
	local n = m.Name
	return n == "Street" or n == "LaneLight" or n == "LaneMirror" or n == "Flames" or string.match(n, "^Shop%d") ~= nil or string.match(n, "^Area_road") ~= nil or string.match(n, "^Wagon") ~= nil
end
local function whereIs(d)
	if d:IsA("Beam") then return d.Attachment0 and d.Attachment0.WorldPosition end
	local p = d.Parent
	if p and p:IsA("Attachment") then return p.WorldPosition end
	return p and p:IsA("BasePart") and p.Position or nil
end
-- everything that shines within reach, gathered into lamps: whatever stands within 2 studs of each other goes out together
local function gather(centre, reach)
	local cells, items = {}, {}
	local function at(pos)
		local k = string.format("%d,%d,%d", pos.X // 3, pos.Y // 3, pos.Z // 3)
		if not cells[k] then
			cells[k] = { lights = {}, panes = {}, at = pos, out = false }
			table.insert(items, cells[k])
		end
		return cells[k]
	end
	for _, m in workspace:GetChildren() do
		if belongs(m) then
			for _, d in m:GetDescendants() do
				if d:IsA("Light") or d:IsA("Beam") then
					local p = whereIs(d)
					if p and (p - centre).Magnitude < reach then table.insert(at(p).lights, { d, d.Parent }) end
				elseif d:IsA("BasePart") and d.Material == Enum.Material.Neon and d.Transparency < 1 and (d.Position - centre).Magnitude < reach then
					table.insert(at(d.Position).panes, d)
				end
			end
		end
	end
	return items
end
local function put(e, on, quiet)
	if e.out == not on then return end
	e.out = not on
	for _, q in e.lights do pcall(function() q[1].Parent = if on then q[2] else nil end) end
	for _, p in e.panes do if p.Parent then p.LocalTransparencyModifier = if on then 0 else 0.94 end end -- a dead wick is still there: it is only not light any more
	if not quiet and #e.panes > 0 and (e.at - workspace.CurrentCamera.CFrame.Position).Magnitude < 60 then
		if Audio and Audio.play then Audio.play(if on then "match_light" else "wand_fizzle", e.at, { vol = 0.35, pitch = 0.8 + 0.4 * math.random() }) end
		if FX and FX.play and not on then FX.play("smoke", CF(e.at), { small = true, n = 2 }) end
	end
end
local function begin(centre)
	if set then return end
	set = { items = gather(centre, 150) }
	if not grade then
		grade = Instance.new("ColorCorrectionEffect")
		grade.Name = "VisitorDark"
		grade.Parent = Lighting
	end
end
local function finish()
	if not set then return end
	for _, e in set.items do put(e, true, true) end
	set, wave, goal = nil, nil, 0
end
function Visitors.level() return dark end
function Visitors.count()
	local n = 0
	for _, e in set and set.items or {} do if e.out then n += 1 end end
	return n, set and #set.items or 0
end
function Visitors.gust(at, r)
	if set then return end
	local items = gather(at, r)
	for i, t in { 0, 0.09, 0.16, 0.42, 0.5, 0.62 } do
		task.delay(t, function() if not set then for _, e in items do put(e, i % 2 == 0, true) end end end)
	end
	task.delay(0.8, function() if not set then for _, e in items do put(e, true, true) end end end)
end

-- ── the lock ─────────────────────────────────────────────────────────────────────────
local SEG = 7
local function unlock(burst)
	if not lock then return end
	lock.his.free()
	lock.ours.free()
	if lock.ball then lock.ball:Destroy() end
	if burst and Camera and Camera.shake then Camera.shake(1.1, 0.6) end
	lock = nil
end
local function onLock(d)
	if type(d) ~= "table" then return unlock() end
	if d.burst then return unlock(true) end
	if not lock then
		lock = { his = Draw.arc(d.color or "#7d5bd6", SEG), ours = Draw.arc(d.mine or "#ffb46b", SEG), k = 0.5, seed = math.random() * 99 }
		local b = Instance.new("Part")
		b.Name, b.Shape, b.Size, b.Material, b.Color = "Lock", Enum.PartType.Ball, V3(0.4, 0.4, 0.4), Enum.Material.Neon, Color3.fromRGB(255, 244, 224)
		b.Anchored, b.CanCollide, b.CanQuery, b.CanTouch, b.CastShadow = true, false, false, false, false
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Shadows, l.Color = 34, 3, true, Color3.fromRGB(255, 236, 206)
		l.Parent = b
		Draw.halo(b, Color3.fromRGB(255, 226, 190), 6, 0.15)
		b.Parent = workspace
		lock.ball, lock.light = b, l
	end
	lock.a, lock.goal, lock.t = d.a, d.k or 0.5, os.clock()
end
local function jag(arc, a, b, power, t, seed, wild)
	local d = b - a
	local len = d.Magnitude
	if len < 0.1 then return end
	local dir = d.Unit
	local side = dir:Cross(V3(0, 1, 0))
	side = if side.Magnitude > 0.01 then side.Unit else V3(1, 0, 0)
	local up = side:Cross(dir)
	local P = { a }
	for i = 1, SEG do
		local k = i / SEG
		local amp = wild * math.sin(math.pi * k)
		-- one long swimming bend, and only a shiver on top of it: seven joints cannot carry a quick wave without an elbow
		P[i + 1] = a + d * k + side * ((math.noise(k * 1.7, t * 2.6, seed) + 0.12 * math.noise(k * 4, t * 9, seed + 7)) * amp * 1.25) + up * ((math.noise(k * 1.7 + 40, t * 2.6, seed) + 0.12 * math.noise(k * 4 + 40, t * 9, seed + 7)) * amp * 1.25)
	end
	arc.set(P, power)
end
local function stepLock(dt)
	local a = lock.a
	if not a or not a.Parent or os.clock() - lock.t > 1.2 then return unlock() end
	lock.k += (lock.goal - lock.k) * math.min(1, dt * 9)
	local t = os.clock()
	local from = a.CFrame * V3(-0.2, 4.1, -1.9)
	local me = Players.LocalPlayer.Character
	local root = me and me:FindFirstChild("HumanoidRootPart")
	local tip = Viewmodel and Viewmodel.tip and Viewmodel.tip()
	local home = tip or (root and root.Position + V3(0, 1, 0)) or from + a.CFrame.LookVector * 14
	local meet = home:Lerp(from, 0.12 + 0.76 * lock.k) + V3(0, 0.6 * math.sin(math.pi * lock.k), 0)
	local w = 0.5 + 1.1 * math.abs(lock.k - 0.5)
	jag(lock.his, from, meet, 0.7 + 0.8 * (1 - lock.k), t, lock.seed, 1.5 * w)
	jag(lock.ours, home, meet, 0.7 + 0.8 * lock.k, t + 30, lock.seed + 9, 1.3 * w)
	lock.ball.CFrame = CF(meet)
	local s = 0.34 + 0.2 * math.noise(t * 11, 3, lock.seed)
	lock.ball.Size = V3(s, s, s)
	lock.light.Brightness = 2.6 + 1.2 * math.noise(t * 13, 7, lock.seed)
	if t > (lock.spark or 0) then
		lock.spark = t + 0.14
		if FX and FX.play then FX.play("castHit", CF(meet), { small = true }) end
		if Camera and Camera.shake then Camera.shake(0.12 + 0.25 * math.abs(lock.k - 0.5), 0.2) end
	end
	-- every yard you win back is a lamp, and the nearest come first
	if set then
		if not lock.order then
			lock.order = table.clone(set.items)
			local at = root and root.Position or home
			table.sort(lock.order, function(x, y) return (x.at - at).Magnitude < (y.at - at).Magnitude end)
		end
		local want = math.floor(#lock.order * math.clamp((lock.k - 0.45) / 0.55, 0, 1) * 0.8)
		for i, e in lock.order do put(e, i <= want, true) end
		goal = 1 - 0.75 * math.clamp((lock.k - 0.4) / 0.6, 0, 1)
	end
end

local function step(dt)
	if lock then stepLock(dt) end
	if set and wave and not lock then
		local r = (now() - wave.t0) * wave.speed
		local left = 0
		for _, e in set.items do
			local d = (e.at - wave.from).Magnitude
			if wave.on then
				local spared = wave.spare and not wave.all and (e.at - wave.spare).Magnitude < 9
				if d < r and not spared then put(e, false) end
			elseif d < r then put(e, true) else left += 1 end
		end
		local n, all = Visitors.count()
		goal = if wave.on then (if wave.all then 1 else 0.62) * math.clamp(r / 90, 0, 1) else (if all > 0 then n / all else 0)
		if not wave.on and (left == 0 or now() - wave.t0 > 9) then finish() end
	end
	if set and now() - (set.t or now()) > 260 then finish() end -- whatever happened, nobody is left in the dark for good
	dark += (goal - dark) * math.min(1, dt * 2.4)
	if grade then
		grade.Enabled = dark > 0.004
		grade.Brightness, grade.Contrast, grade.Saturation = -0.045 * dark, 0.12 * dark, -0.35 * dark
		grade.TintColor = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(104, 122, 158), dark * 0.85) -- what is left when lamps are gone is sky, and the sky is blue
	end
end
local function onCue(kind, d)
	if kind == "visit_dark" and type(d) == "table" and typeof(d.from) == "Vector3" then
		local me = Players.LocalPlayer.Character
		local root = me and me:FindFirstChild("HumanoidRootPart")
		begin(d.spare or root and root.Position or d.from)
		set.t = now()
		wave = { on = true, from = d.from, speed = d.speed or 10, t0 = since(d.t0), spare = d.spare, all = d.all }
	elseif kind == "visit_relight" and type(d) == "table" and typeof(d.from) == "Vector3" then
		unlock()
		if set then wave = { on = false, from = d.from, speed = d.speed or 20, t0 = since(d.t0) } end
	elseif kind == "visit_lock" then onLock(d) end
end
function Visitors.init()
	Camera, FX, Audio, Viewmodel = sib("Camera"), sib("FX"), sib("Audio"), sib("Viewmodel")
	Net.on("MissionCue", onCue)
end
function Visitors.start() RunService:BindToRenderStep("Visitors", Enum.RenderPriority.Camera.Value + 7, step) end
return Visitors
