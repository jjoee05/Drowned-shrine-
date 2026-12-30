--!nonstrict
-- THE MAKER'S BOARD, client side. Owner: away team (shop look). Map: world/Inspect.luau (must be loaded by the server: src/server/InspectStage.luau).
-- When a player selects, finishes or looks up a wand, the camera goes to a dark bench: the lamp creaks round and finds the wand, and the player may EMPOWER it,
-- a short test of what it can do, different for every core and wood, strong or feeble with the wand's grade.
--   WandInspect.show(wand, opts?)   wand = a Wand record (Types.luau). opts = { view = "board"|"grip"|"tip", empower = false to forbid the test, own = true to handle buttons itself }
--   WandInspect.hide()              back to the player's eyes
--   WandInspect.lean(view?)         next view, or the named one
--   WandInspect.empower() → bool    runs the test (false if busy or closed)
--   WandInspect.isOpen() → bool     WandInspect.busy → bool (true during a test)
--   WandInspect.changed:Connect(fn(what, data))   "open" | "lamp" | "view" | "empower" (data = style name) | "settled" | "close"
--   WandInspect.hints() → { {action, text}, ... }   what the buttons do now, for whoever draws the panel
-- With opts.own = true: Cast = empower, Next = lean in, Back = close. Otherwise the panel that opened it calls the functions above.
-- Everything is made in code from built-in particle textures; nothing here needs an uploaded asset. If the stage is missing it warns once and does nothing.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Signal = require(Shared.Signal)
local Styles = require(Shared.WandPower)

local WandInspect = { busy = false }
WandInspect.changed = Signal.new()

local function opt(name)
	local m = script.Parent:FindFirstChild(name)
	if not m then return nil end
	local ok, r = pcall(require, m)
	return ok and r or nil
end
local Camera, Controls, Audio
local V3, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local TEX = { spark = "rbxasset://textures/particles/sparkles_main.dds", smoke = "rbxasset://textures/particles/smoke_main.dds", fire = "rbxasset://textures/particles/fire_main.dds" }
local VIEWS = { "board", "grip", "tip" }
local MARK = { board = "InspectCam", grip = "InspectGrip", tip = "InspectTip" }
local FOV = { board = 34, grip = 26, tip = 28 }

local st: any = nil -- everything about the open board
local warned = false
local meshes: any = nil

local function sound(name, pos, o) if Audio and Audio.play then pcall(Audio.play, name, pos, o) end end
local function ease(t) t = math.clamp(t, 0, 1) return t * t * (3 - 2 * t) end
local function backOut(t) t = math.clamp(t, 0, 1) - 1 return t * t * (2.6 * t + 1.6) + 1 end
local function hex(c) return typeof(c) == "Color3" and c or Color3.fromHex(c) end

local function stage()
	local map = workspace:FindFirstChild("Inspect")
	local marks = map and map:FindFirstChild("Markers")
	if not (marks and marks:FindFirstChild("WandRest") and marks:FindFirstChild("InspectCam")) then
		if not warned then
			warned = true
			warn("[WandInspect] the Inspect map is not loaded: the wand close-up is switched off")
		end
		return nil
	end
	return map, marks
end

-- ── the lamp: every part of LampArm turns about LampPivot ──────────────────────────────────────────────────────────────
local function lampSetup(map, marks)
	local pivot = marks:FindFirstChild("LampPivot")
	local arm = map:FindFirstChild("LampArm", true)
	if not (pivot and arm) then return nil end
	local L = { pivot = pivot.CFrame, off = (pivot:GetAttribute("SwingOff") or 60), parts = {}, rel = {}, cfs = {}, angle = 0, vel = 0, light = nil, base = 3 }
	for _, d in arm:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(L.parts, d)
			table.insert(L.rel, L.pivot:ToObjectSpace(d.CFrame))
		elseif d:IsA("SpotLight") then
			L.light = d
			L.base = d:GetAttribute("Base") or d.Brightness
			d:SetAttribute("Base", L.base)
		end
	end
	L.angle = math.rad(L.off)
	return L
end
local function lampPose(L, angle, dip)
	local cf = L.pivot * A(0, angle, 0) * A(dip or 0, 0, 0)
	for i, r in L.rel do L.cfs[i] = cf * r end
	workspace:BulkMoveTo(L.parts, L.cfs, Enum.BulkMoveMode.FireCFrameChanged)
end

-- ── small makers ────────────────────────────────────────────────────────────────────────────────────────────────────
local function anchor(cf, parent)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency, p.Size = true, false, false, false, 1, V3(0.2, 0.2, 0.2)
	p.CFrame = cf
	p.Parent = parent
	return p
end
local function nseq(list) -- {{t, v}, ...}
	local k = {}
	for _, e in list do table.insert(k, NumberSequenceKeypoint.new(e[1], e[2])) end
	return NumberSequence.new(k)
end
local function emitter(part, o)
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX[o.tex or "spark"]
	e.Color = ColorSequence.new(hex(o.color), hex(o.color2 or o.color))
	e.LightEmission = o.glow or 0.8
	e.LightInfluence = o.lit or 0
	e.Size = nseq(o.size or { { 0, 0.6 }, { 1, 0 } })
	e.Transparency = nseq(o.fade or { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } })
	e.Lifetime = NumberRange.new(o.life and o.life[1] or 0.8, o.life and o.life[2] or 1.6)
	e.Speed = NumberRange.new(o.speed and o.speed[1] or 2, o.speed and o.speed[2] or 6)
	e.SpreadAngle = Vector2.new(o.spread or 180, o.spread or 180)
	e.Acceleration = o.accel or V3(0, 0, 0)
	e.Drag = o.drag or 1.5
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-(o.spin or 60), o.spin or 60)
	e.Rate = o.rate or 0
	e.EmissionDirection = Enum.NormalId.Top
	e.Parent = part
	return e
end

-- ── opening and closing ─────────────────────────────────────────────────────────────────────────────────────────────
local function restCF() return st.rest * CF(0, st.lift, 0) * st.wobble end
local function place()
	st.rig:apply(restCF())
	local tip = st.rig:boneCF("Tip")
	if tip and st.tip then st.tip.CFrame = tip end
end

function WandInspect.isOpen() return st ~= nil end
function WandInspect.hints()
	if not st then return {} end
	local h = { { action = "Next", text = "Look closer" }, { action = "Back", text = "Put it down" } }
	if st.canEmpower and not WandInspect.busy then table.insert(h, 1, { action = "Cast", text = "Test its power" }) end
	return h
end

function WandInspect.lean(view)
	if not st then return end
	if not view then view = VIEWS[(table.find(VIEWS, st.view) or 0) % #VIEWS + 1] end
	local m = st.marks:FindFirstChild(MARK[view] or "")
	if not m then return end
	st.view = view
	if Camera then Camera.lock(m.CFrame, 0.7, FOV[view]) end
	sound("paper_" .. math.random(1, 3), nil, { vol = 0.25, pitch = 0.8 })
	WandInspect.changed:Fire("view", view)
end

function WandInspect.hide()
	local s = st
	if not s then return end
	st = nil
	WandInspect.busy = false
	for _, c in s.conns do c:Disconnect() end
	if Camera then
		Camera.release(0.6)
		Camera.setUIMode(false, "inspect")
	end
	-- the lamp swings away and the wick is turned down; then everything we made goes
	task.spawn(function()
		local L = s.lamp
		local t0, a0 = os.clock(), L and L.angle or 0
		while L and os.clock() - t0 < 0.5 do
			local k = ease((os.clock() - t0) / 0.5)
			L.angle = a0 + (math.rad(L.off) - a0) * k
			lampPose(L, L.angle)
			if L.light then L.light.Brightness = L.base * (1 - k) * 0.9 end
			RunService.RenderStepped:Wait()
		end
		if s.sample then for _, p in s.sample do p.LocalTransparencyModifier = 0 end end
		s.rig:destroy()
		s.folder:Destroy()
	end)
	WandInspect.changed:Fire("close")
end

function WandInspect.show(wand, o)
	o = o or {}
	if st then WandInspect.hide() end
	local map, marks = stage()
	if not map or type(wand) ~= "table" then return false end
	local Items = require(Shared.Items)
	local plain = Items.wandModel(wand)
	local name = Rig.exists(plain .. "_fine") and plain .. "_fine" or plain
	if not Rig.exists(name) then return false end
	local S = map:GetAttribute("Scale") or 4
	local style = Styles.of(wand, Items)
	local folder = Instance.new("Folder")
	folder.Name = "WandInspect"
	folder.Parent = workspace
	local colors = {}
	local core = Items.materials[wand.core]
	if core and wand.core ~= "none" then colors.core = core.color end
	local rig = Rig.new(name, { colors = colors, scale = S }, folder, meshes)
	if not rig then
		folder:Destroy()
		return false
	end
	local burnt = require(Shared.ForgeMark).look(wand)
	if burnt then
		burnt.near = true
		require(Shared.ForgeMark).dress(rig, burnt)
	end
	for _, p in rig.model:GetDescendants() do if p:IsA("BasePart") then p.CanQuery = false end end
	st = { map = map, marks = marks, S = S, wand = wand, style = style, rig = rig, folder = folder, rest = marks.WandRest.CFrame, lift = 2.2 * S, wobble = CF(), view = "board",
		canEmpower = o.empower ~= false, lamp = lampSetup(map, marks), conns = {}, t0 = os.clock(), coreBase = colors.core and hex(colors.core) or nil }
	-- the stand-in wand that the viewer uses must not show under the real one
	local sample = map:FindFirstChild("Sample", true)
	if sample then
		st.sample = {}
		for _, p in sample:GetDescendants() do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = 1
				table.insert(st.sample, p)
			end
		end
	end
	st.tip = anchor(st.rest, folder)
	st.glow = Instance.new("PointLight")
	st.glow.Color, st.glow.Brightness, st.glow.Range, st.glow.Shadows = hex(style.color), 0, 3 * S, false
	st.glow.Parent = st.tip
	-- dust in the lamp beam: a little life while nothing happens
	local air = anchor(st.rest * CF(0, 1.2 * S, 0), folder)
	air.Size = V3(4 * S, 0.2, 4 * S)
	st.dust = emitter(air, { tex = "spark", color = "#ffe2b8", glow = 0.4, size = { { 0, 0.05 * S }, { 1, 0.03 * S } }, fade = { { 0, 1 }, { 0.2, 0.72 }, { 0.8, 0.8 }, { 1, 1 } }, life = { 5, 9 }, speed = { 0.05, 0.3 }, rate = 5, drag = 0, spin = 20 })
	st.dust.EmissionDirection = Enum.NormalId.Bottom
	place()
	if Camera then
		Camera.setUIMode(true, "inspect")
		Camera.lock(marks.InspectCam.CFrame, o.cut and 0 or 0.8, FOV.board)
	end
	if o.view and o.view ~= "board" then task.delay(1.6, function() if st and st.wand == wand then WandInspect.lean(o.view) end end) end
	local s = st
	-- the lamp: a short creak back (anticipation), the swing with a little overshoot, the wick catching; meanwhile the wand is laid down and settles
	local L = s.lamp
	if L then
		if L.light then L.light.Brightness = 0 end
		lampPose(L, L.angle)
	end
	local bound = "WandInspect" .. tostring(s)
	table.insert(s.conns, { Disconnect = function() RunService:UnbindFromRenderStep(bound) end })
	RunService:BindToRenderStep(bound, Enum.RenderPriority.Camera.Value, function(dt) -- before the camera, so nothing trails it
		if st ~= s then return end
		local t = os.clock() - s.t0
		if L then
			local off = math.rad(L.off)
			local target
			if t < 0.22 then target = off * (1 + 0.07 * ease(t / 0.22)) else target = off * (1.07 - 1.07 * backOut((t - 0.22) / 0.95)) end
			if t > 1.25 then target = 0 end
			L.angle = target + (s.lampKick or 0)
			lampPose(L, L.angle, (s.lampDip or 0))
			if L.light then
				local on = math.clamp((t - 0.5) / 0.7, 0, 1)
				local flick = 1 + 0.035 * math.noise(t * 7, 3) + (t < 1.5 and 0.25 * math.noise(t * 23, 9) * (1 - on) or 0)
				L.light.Brightness = L.base * on * flick * (s.lampDim or 1)
			end
		end
		-- laying the wand down: it comes in from above, touches at 0.75 s, and rocks twice
		if not WandInspect.busy then
			local k = math.clamp((t - 0.15) / 0.6, 0, 1)
			s.lift = 2.2 * s.S * (1 - ease(k)) ^ 2
			local rock = t > 0.75 and math.exp(-(t - 0.75) * 5) * math.sin((t - 0.75) * 22) * 0.05 or 0
			s.wobble = A(0, 0, rock + (1 - ease(k)) * 0.5)
		end
		place()
	end)
	task.delay(0.22, function() if st == s then sound("creak_" .. math.random(1, 3), nil, { vol = 0.5, pitch = 1.15 }) end end)
	task.delay(0.75, function()
		if st ~= s then return end
		sound("step_wood_" .. math.random(1, 4), nil, { vol = 0.35, pitch = 1.7 })
		WandInspect.changed:Fire("lamp")
	end)
	if o.own then
		Controls = Controls or opt("Controls")
		if Controls and Controls.pressed then
			table.insert(s.conns, Controls.pressed:Connect(function(action)
				if st ~= s then return end
				if action == "Cast" then WandInspect.empower() elseif action == "Next" then WandInspect.lean() elseif action == "Back" then WandInspect.hide() end
			end))
		end
	end
	WandInspect.changed:Fire("open", { model = name, style = style.id })
	return true
end

-- ── EMPOWER ─────────────────────────────────────────────────────────────────────────────────────────────────────────
-- Four beats, as CRAFT.md asks: gather (the lamp is turned down, the wand lifts and its core wakes), burst (the core's own magic, the bench answers), hold, settle.
local function curios(s)
	local g = s.map:FindFirstChild("Curios", true)
	local list = {}
	if not g then return list end
	for _, prop in g:GetChildren() do
		local parts, cfs = {}, {}
		for _, p in prop:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(parts, p)
				table.insert(cfs, p.CFrame)
			end
		end
		if #parts > 0 then table.insert(list, { name = prop.Name, parts = parts, home = cfs, now = table.create(#parts), centre = cfs[1].Position, seed = #list * 1.7 }) end
	end
	return list
end
local function lightning(s, from, to, color, life)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	local p0, p1 = anchor(CF(from), s.folder), anchor(CF(to), s.folder)
	a0.Parent, a1.Parent = p0, p1
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = ColorSequence.new(hex(color))
	b.LightEmission, b.LightInfluence, b.FaceCamera, b.Segments = 1, 0, true, 12
	b.Width0, b.Width1 = 0.05 * s.S, 0.02 * s.S
	b.Transparency = NumberSequence.new(0)
	b.Parent = p0
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < life do
			a0.CFrame = A(math.random() * 6, math.random() * 6, 0)
			a1.CFrame = A(math.random() * 6, math.random() * 6, 0)
			b.CurveSize0 = (math.random() - 0.5) * 1.6 * s.S
			b.CurveSize1 = (math.random() - 0.5) * 1.6 * s.S
			b.Transparency = NumberSequence.new(math.random() < 0.25 and 1 or (os.clock() - t0) / life * 0.6)
			task.wait(0.04)
		end
		p0:Destroy()
		p1:Destroy()
	end)
end

function WandInspect.empower()
	local s = st
	if not s or WandInspect.busy or not s.canEmpower or os.clock() - s.t0 < 1.4 then return false end
	WandInspect.busy = true
	local style, S = s.style, s.S
	local power = style.power -- 0..1 from the grade
	local wild = style.wild -- 0..1 from temper and how the core was won
	local list = curios(s)
	local tipPart = s.tip
	local col, col2 = hex(style.color), hex(style.color2)
	WandInspect.changed:Fire("empower", style.id)
	task.spawn(function()
		local t0 = os.clock()
		local alive = function() return st == s end
		-- 1 GATHER 0 → 0.9 s
		sound("rune_loop", nil, { vol = 0.3, pitch = 0.7 + power * 0.5 })
		local gather = emitter(tipPart, { tex = "spark", color = style.color, color2 = style.color2, size = { { 0, 0.02 * S }, { 0.6, 0.09 * S }, { 1, 0 } }, life = { 0.5, 0.9 }, speed = { -3 * S * 0.2, -1.2 * S * 0.2 }, spread = 180, rate = 0, drag = 0 })
		while alive() and os.clock() - t0 < 0.9 do
			local k = (os.clock() - t0) / 0.9
			s.lampDim = 1 - 0.3 * ease(k)
			s.lift = (0.35 + 0.25 * power) * S * ease(k)
			s.wobble = A((math.noise(k * 30, 1) * 0.02 + 0.06 * ease(k)) * (0.4 + wild), math.noise(k * 26, 4) * 0.02 * (0.4 + wild), math.noise(k * 34, 7) * 0.03 * (0.3 + wild))
			s.glow.Brightness = 2.5 * power * k * k
			if s.coreBase then s.rig:setColor("core", s.coreBase:Lerp(Color3.new(1, 1, 1), 0.6 * k)) end
			if math.random() < 0.5 then gather:Emit(1) end
			RunService.RenderStepped:Wait()
		end
		if not alive() then return end
		gather:Destroy()
		-- 2 BURST
		local feeble = power < 0.22
		if Camera and Camera.shake then Camera.shake(feeble and 0.03 or 0.08 + 0.2 * power * (0.6 + wild), 0.5) end
		if Camera and Camera.punchFov then Camera.punchFov(feeble and 0.4 or 1 + 2.5 * power) end
		for _, sn in style.sounds do sound(sn[1], nil, { vol = (sn[2] or 0.5) * (0.4 + 0.6 * power), pitch = sn[3] or 1 }) end
		local n = function(x) return math.max(1, math.floor(x * (0.25 + 0.75 * power) + 0.5)) end
		local made = {}
		for _, e in style.emit do
			local em = emitter(tipPart, { tex = e.tex, color = e.color or style.color, color2 = e.color2 or style.color2, glow = e.glow, lit = e.lit, size = { { 0, (e.size or 0.12) * S * (e.grow and 0.3 or 1) }, { 0.5, (e.size or 0.12) * S }, { 1, e.grow and (e.size or 0.12) * S * 1.6 or 0 } },
				fade = e.fade, life = e.life, speed = { (e.speed and e.speed[1] or 1) * S * 0.25, (e.speed and e.speed[2] or 3) * S * 0.25 }, spread = e.spread, accel = (e.accel and V3(e.accel[1], e.accel[2], e.accel[3]) or V3(0, 0, 0)) * S * 0.25, drag = e.drag, spin = e.spin })
			if e.along then
				local bar = anchor(s.rest * CF(0, s.lift + 0.1 * S, -1.2 * S), s.folder)
				bar.Size = V3(0.2 * S, 0.1, 2.6 * S)
				em.Parent = bar
			end
			em:Emit(n(feeble and (e.burst or 12) * 0.2 or (e.burst or 12)))
			em.Rate = feeble and 0 or (e.rate or 0) * (0.3 + 0.7 * power)
			table.insert(made, em)
		end
		if feeble then
			-- a dud coughs: one grey puff, the lamp does not even flinch
			local puff = emitter(tipPart, { tex = "smoke", color = "#8a8078", glow = 0, lit = 1, size = { { 0, 0.1 * S }, { 1, 0.5 * S } }, fade = { { 0, 0.5 }, { 1, 1 } }, life = { 1.2, 1.8 }, speed = { 0.3, 0.8 }, spread = 25, accel = V3(0, 0.6, 0) })
			puff:Emit(6)
			table.insert(made, puff)
		end
		if style.arcs and not feeble then
			-- lightning looks for brass: the censer, the lamp, the foot of the glass
			local targets = {}
			for _, c in list do if string.find(c.name, "censer") or string.find(c.name, "orb") or string.find(c.name, "anise") then table.insert(targets, c.centre) end end
			if s.lamp and s.lamp.parts[1] then table.insert(targets, s.lamp.parts[1].Position) end
			for i = 1, math.min(#targets, n(style.arcs)) do
				task.delay((i - 1) * 0.12, function() if alive() then lightning(s, tipPart.Position, targets[i], style.color, 0.28 + 0.2 * power) end end)
			end
		end
		-- the wand's rune writes itself in the air above the grip, stroke by stroke, and hangs there while the test lasts
		local runeDots = {}
		local Items = require(Shared.Items)
		local glyph = nil
		for _, r in Items.runes or {} do if r.id == s.wand.rune and r.id ~= "none" then glyph = r.glyph end end
		if glyph and not feeble then
			local pts, total = {}, 0
			for i = 1, #glyph - 1 do
				local a, b = glyph[i], glyph[i + 1]
				local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
				local steps = math.max(1, math.floor(len * 16))
				for j = 0, steps - 1 do table.insert(pts, { a[1] + (b[1] - a[1]) * j / steps, a[2] + (b[2] - a[2]) * j / steps }) end
				total += len
			end
			local centre = s.rest * CF(0, 0.9 * S, 0.1 * S)
			local flat = CF(centre.Position) * A(0, math.atan2(-s.rest.LookVector.X, -s.rest.LookVector.Z), 0)
			for i, p in pts do
				if i > 48 then break end
				local d = Instance.new("Part")
				d.Shape, d.Material, d.Color, d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.CastShadow = Enum.PartType.Ball, Enum.Material.Neon, col, true, false, false, false, false
				d.Size = V3(0.001, 0.001, 0.001)
				d.CFrame = flat * CF((p[1] - 0.5) * 0.9 * S, 0, (p[2] - 0.5) * 0.9 * S)
				d.Parent = s.folder
				table.insert(runeDots, { part = d, at = i / #pts * 0.55 })
			end
			sound("quill_" .. math.random(1, 3), nil, { vol = 0.3, pitch = 1.3 })
		end
		local ring = nil
		if style.ring and not feeble then
			ring = anchor(CF(s.rest.Position.X, s.rest.Position.Y - 0.25 * S, s.rest.Position.Z) * CF(0, 0, -1.2 * S), s.folder)
			ring.Shape, ring.Transparency, ring.Material, ring.Color = Enum.PartType.Cylinder, 0.35, Enum.Material.Neon, col2
			ring.CastShadow = false
		end
		-- 3 HOLD: the bench answers. Each curio moves in its own way; how far depends on power and on how wild the wand is
		local hold = feeble and 0.5 or 1.5 + 1.2 * power
		local tb = os.clock()
		while alive() and os.clock() - tb < hold do
			local t = os.clock() - tb
			local k = t / hold
			local env = math.sin(math.min(1, k * 1.15) * math.pi) ^ 0.6
			s.lampDim = math.max(0.02, 1 + ((style.dim or 0.25) - 1) * math.min(1, t * 3) + 0.2 * math.noise(t * 9, 2) * style.flicker)
			s.lampKick = math.rad(style.lampLean or 0) * env * power + math.rad(1.2) * math.noise(t * 6, 5) * wild * env
			s.lift = (0.35 + 0.25 * power) * S + math.sin(t * style.bob) * 0.04 * S * env
			s.wobble = A(0.06 + math.noise(t * 5, 1) * 0.05 * wild * env, t * style.spin * env * power, math.noise(t * 6, 7) * 0.08 * wild * env)
			s.glow.Brightness = (feeble and 0.4 or 2.5 + 3 * power) * env * (1 + 0.3 * math.noise(t * 17, 3) * style.flicker)
			s.glow.Color = col:Lerp(col2, 0.5 + 0.5 * math.sin(t * 3))
			if ring then
				local r = ease(math.min(1, t / 0.9)) * 7 * S
				ring.Size = V3(0.03 * S, r, r)
				ring.CFrame = CF(ring.Position) * A(0, 0, math.pi / 2)
				ring.Transparency = 0.35 + 0.65 * math.min(1, t / 0.9)
			end
			for _, rd in runeDots do
				local g = math.clamp((t - rd.at) / 0.12, 0, 1) * math.clamp((hold - t) / 0.35, 0, 1)
				local sz = 0.035 * S * g * (1 + 0.15 * math.sin(t * 9 + rd.at * 40))
				rd.part.Size = V3(sz, sz, sz)
				rd.part.Color = col:Lerp(col2, 0.5 + 0.5 * math.sin(t * 2 + rd.at * 12))
			end
			for _, c in list do
				local d = (c.centre - s.rest.Position).Magnitude / S
				local late = math.clamp(t * 3 - d * 0.5, 0, 1) -- the wave reaches near things first
				local amt = env * late * power * (feeble and 0.15 or 1)
				local m = style.move
				local hop = math.abs(math.sin(t * (m.hopRate or 5) + c.seed)) * (m.hop or 0) * S * amt
				local sway = A(math.sin(t * 7 + c.seed) * (m.shiver or 0) * amt, math.sin(t * 2.3 + c.seed) * (m.turn or 0) * amt, math.cos(t * 6 + c.seed) * (m.shiver or 0) * amt)
				local rise = (m.float or 0) * S * amt * (0.6 + 0.4 * math.sin(t * 1.7 + c.seed))
				local piv = CF(c.centre)
				local delta = piv * CF(0, hop + rise, 0) * sway * piv:Inverse()
				for i, h in c.home do c.now[i] = delta * h end
				workspace:BulkMoveTo(c.parts, c.now, Enum.BulkMoveMode.FireCFrameChanged)
			end
			RunService.RenderStepped:Wait()
		end
		-- 4 SETTLE
		for _, em in made do em.Rate = 0 end
		local ts, lift0 = os.clock(), s.lift
		while alive() and os.clock() - ts < 0.8 do
			local k = ease((os.clock() - ts) / 0.8)
			s.lampDim = 0.3 + 0.7 * k
			s.lampKick = (s.lampKick or 0) * (1 - k)
			s.lift = lift0 * (1 - k) ^ 2
			s.wobble = A(0, 0, math.exp(-k * 5) * math.sin(k * 20) * 0.04)
			s.glow.Brightness = s.glow.Brightness * (1 - k)
			if s.coreBase then s.rig:setColor("core", s.coreBase:Lerp(Color3.new(1, 1, 1), 0.6 * (1 - k))) end
			RunService.RenderStepped:Wait()
		end
		for _, c in list do workspace:BulkMoveTo(c.parts, c.home, Enum.BulkMoveMode.FireCFrameChanged) end
		if ring then ring:Destroy() end
		for _, rd in runeDots do rd.part:Destroy() end
		task.delay(3, function() for _, em in made do if em.Parent then em:Destroy() end end end)
		if alive() then
			s.lampDim, s.lampKick, s.lift, s.wobble = 1, 0, 0, CF()
			sound("step_wood_" .. math.random(1, 4), nil, { vol = 0.3, pitch = 1.8 })
			WandInspect.busy = false
			WandInspect.changed:Fire("settled", style.id)
		end
	end)
	return true
end

function WandInspect.init()
	Camera, Controls, Audio = opt("Camera"), opt("Controls"), opt("Audio")
end
function WandInspect.start()
	task.spawn(function()
		meshes = RS:WaitForChild("Meshes", 30)
		local t = os.clock()
		while meshes and not meshes:GetAttribute("Ready") and os.clock() - t < 25 do task.wait(0.1) end
	end)
end
return WandInspect
