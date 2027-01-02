--!nonstrict
-- The Walking Wood, the part you see and feel. Owner: nights. Rules and truth: server/Missions/wood; what moves only unseen: Missions/_wood_still.
--   Jump turns your head right round, at once. Cast is a flash: what it lights stands still. That is all there is to press.
--   The dark is real dark: every lamp of yours goes out and only their eyes are left. Your heart says how near the nearest one behind you is; the wood's heart, in your other hand, beats with it.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Wood = require(Shared.night_wood)
local NightWand = require(Shared.NightWand)
local WandMath = require(Shared.WandMath)
local ClientState = require("../ClientState")
local Me = require("../Feel/Me")
local Still = require("./_wood_still")
local V3, CF, ANG, FLAT = Vector3.new, CFrame.new, CFrame.Angles, Vector3.new(1, 0, 1)
local WARM, RED, BONE = Color3.fromHex("#ffb45e"), Color3.fromHex("#ff4a2a"), Color3.fromHex("#f3e9d2")
local function sib(name)
	local ok, m = pcall(require, "../" .. name)
	return ok and type(m) == "table" and m or nil
end
return function(C)
	require("./_nightsky")(C, { moon = Vector3.new(0.34, 0.5, 1), size = 17, clouds = 5, tint = "#2b3a42", lit = "#b4c8cc" }) -- she stands ahead of you, over the firs, the whole way to the hut
	local Camera, Controls, Viewmodel = sib("Camera"), sib("Controls"), sib("Viewmodel")
	local Draw = C.Draw
	local meshes = RS:FindFirstChild("Meshes")
	local trees, byActor = {}, {}
	local phase, pieces, taken = "take", Wood.PIECES, false
	local heldBy = nil -- the tree that has me
	local function hex(s) return Color3.fromHex(s) end

	-- ── a thing of our own, moved by hand ──
	local function thing(model)
		local d = Rig.def(model)
		local h = { parts = {}, rel = {}, cfs = {}, by = {} }
		for _, pc in d and d.pieces or {} do
			local p = Rig.makePart(model, pc, hex(pc.color), 1, meshes)
			table.insert(h.parts, p)
			table.insert(h.rel, V3(pc.pos[1], pc.pos[2], pc.pos[3]))
			h.by[pc.id] = p
			p.Parent = C.folder
		end
		local size = {}
		for i, p in h.parts do size[i] = p.Size end
		function h.put(cf, k, open)
			for i, r in h.rel do
				if k ~= h.k then h.parts[i].Size = size[i] * k end
				local out = if open and open ~= 0 then (r * V3(1, 0, 1)) * open else Vector3.zero
				h.cfs[i] = cf * CF((r + out) * k)
			end
			h.k = k
			if #h.parts > 0 then workspace:BulkMoveTo(h.parts, h.cfs, Enum.BulkMoveMode.FireCFrameChanged) end
		end
		return h
	end

	-- ── the dark ──
	local dark = { k = 0, from = 0, to = 0, was = false }
	do
		local e = Instance.new("ColorCorrectionEffect")
		e.Name, e.Brightness, e.Contrast, e.Saturation = "NightBlink", 0, 0, 0
		e.Parent = Lighting
		C:keep(e)
		dark.e = e
	end
	C:on("gutter", function(d)
		dark.from, dark.to = d.t, d.t + d.time
		C:rumble(0.2, 0, 0.15)
	end)
	local lampsOut = false
	local wayLamps
	local function lanterns(on) -- mine, and every lamp near enough to see by
		if on ~= lampsOut then return end
		lampsOut = not on
		wayLamps(on)
		if Viewmodel and Viewmodel.lantern then pcall(Viewmodel.lantern, on) end
		C:sound(if on then "match_light" else "wind_gust", nil, { vol = if on then 0.8 else 0.5, pitch = if on then 1 else 1.4 })
	end
	local lamps = nil -- the lanterns along the way: they go out too
	function wayLamps(on)
		if not lamps then
			lamps = {}
			local map = workspace:FindFirstChild(C.area or "Area_wood")
			for _, l in map and map:GetDescendants() or {} do if l:IsA("PointLight") or l:IsA("SpotLight") then table.insert(lamps, l) elseif l:IsA("BasePart") and l.Name == "flame" then table.insert(lamps, l) end end
		end
		for _, l in lamps do if l:IsA("Light") then l.Enabled = on else l.LocalTransparencyModifier = if on then 0 else 1 end end
	end
	C:keep(function() if lampsOut then wayLamps(true) end end)
	C:frame(function(dt, t)
		local k = 0
		if t < dark.from then
			local left = dark.from - t
			if left < 1.7 then k = 0.45 * math.max(0, math.sin(t * 31) * math.sin(t * 13)) * (1 - left / 2) end
		elseif t < dark.to then
			k = math.min(1, (t - dark.from) * 14)
			lanterns(false)
		else
			k = math.max(0, 1 - (t - dark.to) / 0.35) ^ 2
			lanterns(true)
		end
		if math.abs(k - dark.k) > 0.002 then
			dark.k = k
			dark.e.Brightness, dark.e.Contrast, dark.e.Saturation = -0.42 * k, 0.75 * k, -0.4 * k
		end
	end)

	-- ── the trees ──
	local function eyesOf(t) -- two sparks. They are what is left when the light goes
		local p = {}
		for i = 1, 2 do p[i] = C:part({ Shape = Enum.PartType.Ball, Size = V3(0.25, 0.29, 0.2) * t.scale, Material = Enum.Material.Neon, Color = WARM, Transparency = 1 }) end
		p.slit = {} -- and a slit in each, that follows you
		for i = 1, 2 do p.slit[i] = C:part({ Shape = Enum.PartType.Ball, Size = V3(0.075, 0.23, 0.08) * t.scale, Material = Enum.Material.SmoothPlastic, Color = hex("#0c0705"), Transparency = 1 }) end
		return p
	end
	local function h_seen(t) return t.h ~= nil and t.h.seen end
	local function setUp(i, a)
		local t = { i = i, a = a, scale = a:GetAttribute("Scale") or 0.75, cf = a.CFrame, hit = 0, glow = 0, near = 999 }
		t.h = Still.hold(C, a, { r = 2.4, h = 33 * t.scale, blind = function() return dark.k > 0.6 or phase == "run" or phase == "in" or a:GetAttribute("Red") == true or C:now() < (C.loose or 0) end, pose = function(cf, _, now)
			local w = t.hit * math.sin(now * 44) * 0.03
			-- its top is far from its feet: it hangs back when it sets off, falls forward when it stops, leans into a turn, and swings past
			local d = math.clamp(now - (t.poseT or now), 0, 0.1)
			t.poseT = now
			if d > 0 then
				local v = cf:VectorToObjectSpace(cf.Position - (t.poseAt or cf.Position)) / d
				if v.Magnitude > 60 then v = Vector3.zero end
				t.sv = (t.sv or v):Lerp(v, math.min(1, d * 9))
				local turn = math.asin(math.clamp((t.poseAt3 or cf.LookVector):Cross(cf.LookVector).Y, -1, 1)) / d
				local want = V3(math.clamp(t.sv.Z * 0.011, -0.2, 0.2) + math.clamp((v.Z - t.sv.Z) * -0.016, -0.14, 0.14), 0, math.clamp(turn * 0.05, -0.12, 0.12))
				t.lean, t.leanV = t.lean or Vector3.zero, (t.leanV or Vector3.zero) + ((want - (t.lean or Vector3.zero)) * 46 - (t.leanV or Vector3.zero) * 6.5) * d
				t.lean += t.leanV * d
			end
			t.poseAt, t.poseAt3 = cf.Position, cf.LookVector
			local l = t.lean or Vector3.zero
			if t.a:GetAttribute("Anim") == "frozen" and h_seen(t) then l = t.leanF or l else t.leanF = l end -- watched, it stands exactly as it was caught
			t.cf = cf * ANG(l.X, 0, w + l.Z)
			return t.cf
		end })
		t.block = C:part({ Size = V3(3.2 * t.scale + 0.2, 14, 3.2 * t.scale + 0.2), Transparency = 1 })
		t.eyes = eyesOf(t)
		trees[i], byActor[a] = t, t
	end
	C:on("wd_begin", function(d) for i, a in d.trees do if a and not byActor[a] then setUp(i, a) end end end)
	local beatT, nearest, stingT, turned = 0, 99, 0, 0
	C:frame(function(dt, now)
		local me = C:me()
		local mine = me and me.Position or V3(0, 1e4, 0)
		local eye = C:eye()
		local behind = 99
		for _, t in trees do
			if not t.a.Parent then continue end
			local h = t.h
			local red, hunt = t.a:GetAttribute("Red") == true, t.a:GetAttribute("Hunt") == true
			local left = (t.a:GetAttribute("Rooted") or 0) - now
			t.hit = math.max(0, t.hit - dt * 1.4)
			local away = ((t.cf.Position - mine) * FLAT).Magnitude
			t.block.CFrame = CF(t.cf.Position + V3(0, 7, 0))
			t.block.CanCollide = away > 2.6 * t.scale + 1.6 and phase ~= "run" and t ~= heldBy
			if not h.seen and left <= 0 and hunt and away < behind then behind = away end
			if h.dist < 60 and now > (t.eyeT or 0) then
				t.eyeT = now + 0.2
				t.a:SetAttribute("LookAt", eye)
			end
			-- it was further off when you last looked. That is the whole game, so say it out loud
			if h.seen and not t.was then
				if t.last and t.last - away > 7 and away < 34 and now > stingT and hunt then
					stingT = now + 2.2
					local k = 1 - away / 34
					C:sound("bench_thump", nil, { pitch = 0.4, vol = 0.5 + 0.5 * k })
					C:sound("tree_groan", t.cf.Position, { pitch = 1.5, vol = 0.35 + 0.4 * k })
					C:shake(0.08 + 0.2 * k, 0.25)
					C:rumble(0.3 + 0.5 * k, 0.1, 0.12)
				end
			elseif not h.seen and t.was then t.last = away end
			t.was = h.seen
			-- eyes: open when it is after you, brighter in the dark, red on the one that must not be looked at
			local want = if t.a:GetAttribute("Anim") == "rooted" and not red then 0 elseif red then 1 elseif hunt then 0.75 else 0.25
			if h.dist > 85 then want = 0 end
			t.glow += (want - t.glow) * math.min(1, dt * 5)
			local rig = C:rig(t.a)
			local show = t.glow > 0.03 and rig ~= nil
			for i, q in ipairs(t.eyes) do
				local slit = t.eyes.slit[i]
				local b = show and rig.boneCF and rig:boneCF(if i == 1 then "EyeR" else "EyeL") or nil
				if b then
					q.CFrame = b * CF(0, 0, -0.14 * t.scale)
					slit.CFrame = b * CF(0, 0, -0.225 * t.scale)
					slit.Transparency = if t.glow > 0.2 then 0 else 1
					q.Transparency = 1 - t.glow * math.min(1, 0.55 + 0.45 * dark.k + (if red then 0.4 else 0))
					q.Color = if red then RED else WARM
				elseif q.Transparency < 1 then q.Transparency, slit.Transparency = 1, 1 end
			end
			if left > 0 then -- held in the light: it runs out, and stutters at the end
				if not t.lamp then
					t.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
					t.light = Instance.new("PointLight")
					t.light.Range, t.light.Shadows = 13, false
					t.light.Parent = t.lamp
				end
				local k = math.min(1, left / 3)
				if left < 1.2 then k *= 0.55 + 0.45 * math.sin(now * 26) end
				t.lamp.CFrame = CF(t.cf.Position + V3(0, 1.2, 0))
				t.light.Color, t.light.Brightness = t.color or WARM, 2.4 * k
			elseif t.light and t.light.Brightness > 0 then t.light.Brightness = 0 end
		end
		nearest = behind
		-- my own heart
		if taken and behind < 26 and now > beatT and phase ~= "in" then
			local k = 1 - behind / 26
			beatT = now + 1.05 - 0.68 * k
			C:sound("bench_thump", nil, { vol = 0.25 + 0.6 * k, pitch = 0.55 })
			C:rumble(0.12 + 0.45 * k, 0, 0.08)
			C.beat = 1
			if behind < 14 and turned < 1 and not C.toldTurn then
				C.toldTurn = true
				C:hint("Jump", "Behind you")
				C:after(4, function() C:hint(nil) end)
			end
		end
		C.beat = math.max(0, (C.beat or 0) - dt * 4)
	end)

	-- ── the heart of the wood ──
	local heart = thing("night_heart")
	local glow = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
	local warm = Instance.new("PointLight")
	warm.Color, warm.Range, warm.Brightness, warm.Shadows = hex("#ff9a44"), 20, 2, false
	warm.Parent = glow
	local stone, carrier, spot = nil, nil, nil
	do
		local function find()
			local map = workspace:FindFirstChild(C.area or "Area_wood")
			local mk = map and map:FindFirstChild("Markers")
			local s = mk and mk:FindFirstChild("HeartStone")
			if s then stone = s.CFrame * CF(0, 2.5, 0) end
			return s ~= nil
		end
		C:every(0.5, function() if find() then return false end return nil end)
	end
	local function showPieces()
		for i = 1, 4 do for _, n in { "wood", "glow" } do local p = heart.by[n .. i] if p then p.LocalTransparencyModifier = if i <= pieces then 0 else 1 end end end
	end
	C:on("wd_heart", function(d)
		if d.n < pieces then
			C:sound("wood_crack", nil, { pitch = 1.3 })
			C:fx("embers", CF((C:eye())), { size = 0.8, time = 0.4 })
		end
		pieces, taken = d.n, true
		showPieces()
	end)
	do -- the first time: what it is one has come for, and that one walks up to it. Its own button shows itself there
		local told, from = nil, C:now() + 1.5
		C:frame(function(_, now)
			if taken or C.late or not stone or now < from or told == "done" then
				if told == "far" and taken then told = "done" C:hint(nil) end
				return
			end
			if (((((ClientState.data.flags or {}).missions or {}).wood or {}).n) or 0) > 0 then told = "done" return end
			local r = C:me()
			local d = r and ((r.Position - stone.Position) * FLAT).Magnitude or 0
			if d > 11 and told ~= "far" then told = "far" C:hint("Move", "Walk up to the burning heart") elseif d < 9 and told == "far" then told = "near" C:hint(nil) end
		end)
	end
	C:on("wd_take", function(d)
		taken, carrier = true, d.by
		phase = "home"
		C:hint(nil)
		C:sound("heal", nil, { pitch = 0.6, vol = 0.8 })
		C:sound("crack", nil, { pitch = 0.5 })
		C:shake(0.5, 1.6)
		C:rumble(0.8, 0.4, 0.8)
		C:after(1.4, function() C:sound("wight_grumble", nil, { pitch = 0.45, vol = 0.7 }) end)
	end)
	C:frame(function(dt, t)
		local at
		local beat = C.beat or 0
		local k = 1
		if not taken then
			if not stone then return end
			beat = math.max(0, math.sin(t * 3.4)) ^ 6
			at = stone * CF(0, 0.1 * math.sin(t * 1.3), 0) * ANG(0, t * 0.3, 0)
		elseif carrier == C.uid or carrier == nil then -- in my left hand, below the lantern
			local cam = workspace.CurrentCamera.CFrame
			at = cam * CF(-0.62 + math.sin(t * 0.9) * 0.02, -0.98 + math.sin(t * 1.7) * 0.02, -1.75) * ANG(0.15, t * 0.25, 0.1)
			k = 0.26
		else
			for _, p in game:GetService("Players"):GetPlayers() do
				local r = p.UserId == carrier and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then at = r.CFrame * CF(-1, 0, -1.6) end
			end
			k = 0.5
		end
		if not at then return end
		spot = spot and at.Rotation + spot.Position:Lerp(at.Position, if k == 0.26 then 1 else math.min(1, dt * 12)) or at
		heart.put(spot, k * (if taken then 1 else 1.5) * (1 + 0.07 * beat), 0.12 * beat)
		glow.CFrame = spot * CF(0, 1.2 * k, 0)
		warm.Brightness = (if taken then 0.9 else 2.4) * (1 + 1.6 * beat) * (0.4 + 0.6 * pieces / Wood.PIECES) * (1 - 0.8 * dark.k)
		warm.Range = (if taken then 15 else 27) + 7 * beat
	end)

	-- ── the lantern that something else is holding ──
	local fake = { i = nil, h = nil }
	C:on("wd_lamp", function(d)
		if d.on then
			fake.i = d.i
			if not fake.h then
				fake.h = thing("lantern_hang")
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows = hex("#ffb066"), 30, 2.6, not C.small
				l.Parent = fake.h.by.flame or fake.h.parts[1]
				fake.l = l
			end
			fake.l.Enabled = true
			for _, p in fake.h.parts do p.LocalTransparencyModifier = 0 end
		elseif fake.i then
			fake.i = nil
			if fake.h then
				fake.l.Enabled = false
				for _, p in fake.h.parts do p.LocalTransparencyModifier = 1 end
			end
			C:sound("wight_screech", nil, { pitch = 0.5, vol = 0.6 })
			C:rumble(0.8, 0.5, 0.3)
		end
	end)
	C:frame(function(_, t)
		local q = fake.i and trees[fake.i]
		if q and fake.h then
			local rig = C:rig(q.a)
			local b = rig and rig.boneCF and rig:boneCF("HandR")
			local at = if b then b.Position else (q.cf * CF(4.5 * q.scale, 14 * q.scale, -2)).Position
			fake.h.put(CF(at + V3(0, -0.4, 0)) * ANG(math.sin(t * 1.1) * 0.05, 0, math.sin(t * 0.8) * 0.07), 0.9)
		end
	end)

	-- ── my two buttons ──
	local seenWand, prof, flash = nil, nil, nil
	local function wand()
		local i = Me.info()
		local w = i and i.wandId and ClientState.data.wands and ClientState.data.wands[i.wandId] or nil
		if not prof or w ~= seenWand then
			local ok, c = pcall(function() return w and WandMath.combat(w) end)
			seenWand, prof = w, NightWand.of(w, ok and c or nil)
			flash = Wood.flash(prof)
		end
		return prof, flash
	end
	local readyAt, cool = 0, 1
	local ring -- a thin circle that closes as the wand gathers itself
	do
		local ok, stage = pcall(function() return C.Ui.stage() end)
		if ok and stage then
			ring = Instance.new("Frame")
			ring.Name, ring.AnchorPoint, ring.Position, ring.Size = "Ready", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(9, 9)
			ring.BackgroundColor3, ring.BackgroundTransparency, ring.BorderSizePixel, ring.ZIndex = BONE, 0.4, 0, 3
			local c = Instance.new("UICorner")
			c.CornerRadius, c.Parent = UDim.new(0.5, 0), ring
			ring.Parent = stage
			C:keep(ring)
		end
	end
	local lit = nil
	local function glare(color, at, dir, power) -- the flash itself: a hard white-gold light with real shadows
		if not lit then
			lit = { p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 }), k = 0 }
			lit.s, lit.o = Instance.new("SpotLight"), Instance.new("PointLight")
			lit.s.Face, lit.s.Range, lit.s.Shadows = Enum.NormalId.Front, 60, true
			lit.o.Range, lit.o.Shadows = 26, false
			lit.s.Parent, lit.o.Parent = lit.p, lit.p
		end
		lit.p.CFrame = CFrame.lookAt(at, at + dir)
		lit.k, lit.power = 1, power
		local c = Draw.color(color):Lerp(Color3.new(1, 1, 1), 0.45)
		lit.s.Color, lit.o.Color = c, c
	end
	C:frame(function(dt)
		if lit and lit.k > 0 then
			lit.k = math.max(0, lit.k - dt / 1.1)
			local e = lit.k * lit.k
			lit.s.Brightness, lit.o.Brightness = 16 * e * lit.power, 5 * e * lit.power
		end
		if ring then
			local k = 1 - math.clamp((readyAt - os.clock()) / cool, 0, 1)
			local s = if k >= 1 then 9 else 26 - 17 * k
			ring.Size = UDim2.fromOffset(s, s)
			ring.BackgroundTransparency = if k >= 1 then 0.35 else 0.85 - 0.3 * k
			if k >= 1 and ring:GetAttribute("Wait") then
				ring:SetAttribute("Wait", nil)
				C:sound("charge_full", nil, { vol = 0.35 })
				C:rumble(0, 0.3, 0.06)
			elseif k < 1 then ring:SetAttribute("Wait", true) end
			ring.Visible = taken and phase ~= "in"
		end
	end)
	local function cast()
		if not taken or phase == "in" then return end
		if os.clock() < readyAt then
			C:sound("flick", nil, { vol = 0.3 })
			return
		end
		local p, f = wand()
		cool = f.cool
		readyAt = os.clock() + cool
		local eye, look = C:eye()
		C:gesture("castbig", 1.7)
		C:sound("cast_big", nil, { vol = 0.8, pitch = 1.15 })
		C:sound("thunder", nil, { vol = 0.25, pitch = 2 })
		glare(p.color, C:tip() or eye, look, 1)
		if Camera and Camera.punchFov then Camera.punchFov(5) end
		C:shake(0.2, 0.3)
		C:rumble(0.6, 0.8, 0.18)
		C:send("flash", { dir = look })
		C:hint(nil)
	end
	-- a turn of the head, right round
	local spin = nil
	local function turn()
		if spin or heldBy or not (Camera and Camera.turn) then return end
		turned += 1
		C:hint(nil)
		spin = { t = 0, side = if C.lastSpin == 1 then -1 else 1 }
		C.lastSpin = spin.side
		C:sound("whoosh", nil, { pitch = 1.5, vol = 0.35 })
	end
	local SPIN = 0.2
	RunService:BindToRenderStep("NightTurn", Enum.RenderPriority.Camera.Value - 1, function(dt)
		if not spin then return end
		local function e(k) return k * k * (3 - 2 * k) end
		local a = e(math.min(1, spin.t / SPIN))
		spin.t += dt
		local b = e(math.min(1, spin.t / SPIN))
		Camera.turn(math.pi * (b - a) * spin.side, 0)
		if spin.t >= SPIN then spin = nil end
	end)
	C:keep(function() RunService:UnbindFromRenderStep("NightTurn") end)
	C:keep(C:grab({ "Cast", "Jump" }, function(a, d)
		if not d then return end
		if a == "Cast" then cast() else turn() end
	end))
	C:on("wd_flash", function(d)
		for _, i in d.hit do
			local t = trees[i]
			if t then
				t.hit, t.color = 1, Draw.color(d.color)
				C:fx("castHit", CF(t.cf.Position + V3(0, 6, 0)), { color = d.color, power = 0.4 })
				C:fx("leafburst", CF(t.cf.Position + V3(0, 18 * t.scale, 0)), { n = 10, size = 1, color = "#b9bab0" })
				C:sound("tree_groan", t.cf.Position, { pitch = 1.3 + math.random() * 0.2, vol = 0.6 })
			end
		end
		if d.by ~= C.uid then glare(d.color, d.at, d.dir, 0.7) end
		if d.trick == "burn" then C:fx("embers", CF(d.at - V3(0, 4, 0)), { size = 3, time = 6 }) end
	end)

	-- ── caught ──
	C:on("wd_grab", function(d)
		local t = trees[d.i]
		if d.by ~= C.uid or not t then
			if t then C:sound("wight_screech", t.cf.Position, { pitch = 0.7 }) end
			return
		end
		heldBy = t
		C:shake(0.9, 0.9)
		C:rumble(1, 0.8, 0.5)
		C:sound("wight_screech", nil, { pitch = 0.55, vol = 1 })
		C:sound("creak", nil, { pitch = 0.5, vol = 1 })
		local me = C:me()
		local from = me and me.Position + V3(0, 1.6, 0) or (C:eye())
		local flat = V3(from.X, t.cf.Position.Y, from.Z)
		if (flat - t.cf.Position).Magnitude > 0.1 then t.h.cf = CFrame.lookAt(t.cf.Position, flat) end
		local function face() -- where its eyes really are: on its roots it stands taller, and it bends down to you
			local rig = C:rig(t.a)
			local r, l = rig and rig.boneCF and rig:boneCF("EyeR"), rig and rig.boneCF and rig:boneCF("EyeL")
			return if r and l then (r.Position + l.Position) / 2 else (t.h.cf * CF(0, 12.4 * t.scale, -2.4 * t.scale)).Position
		end
		local dir = ((from - t.h.cf.Position) * FLAT + V3(0.01, 0, 0)).Unit
		if Camera and Camera.cutscene then -- up you go: its face, and yours
			local handle = Camera.cutscene(function(q)
				local k = math.min(1, q / 0.35)
				k = 1 - (1 - k) ^ 3
				local look = face()
				local at = from:Lerp(look + dir * (7 * t.scale) + V3(0, -0.3, 0), k)
				local jig = 0.05 * math.max(0, 1 - q / d.time)
				return CFrame.lookAt(at + V3(math.sin(q * 41), math.cos(q * 37), 0) * jig, look + V3(0, -0.5 * t.scale, 0)) * ANG(0, 0, math.sin(q * 5) * 0.06), 74
			end, { hold = true, blend = 0.1, sway = 1 })
			C.grabCam = handle
			C:keep(function() handle.stop() end)
		end
	end)
	C:on("wd_free", function(d)
		C.loose = C:now() + 0.5 -- everything has been put somewhere else meanwhile
		if d.by ~= C.uid then return end
		heldBy = nil
		if C.grabCam then
			C.grabCam.stop()
			C.grabCam = nil
		end
		if Camera and Camera.release then Camera.release(0.15) end
		C:shake(0.7, 0.5)
		C:rumble(0.9, 0.6, 0.25)
		C:sound(if d.saved then "explode" else "slam", nil, { vol = 0.8 })
		if Camera and Camera.kick then Camera.kick(-14, 0, 24) end
	end)

	-- ── they run ──
	C:on("wd_run", function()
		phase = "run"
		C:hint(nil)
		C:shake(0.7, 2.4)
		C:rumble(1, 0.6, 1.2)
		C:after(1.6, function()
			C:sound("wight_screech", nil, { pitch = 0.6, vol = 1 })
			C:sound("tree_split", nil, { vol = 0.8, pitch = 0.8 })
		end)
		local A = sib("Audio")
		if A and A.music then
			pcall(A.music, "dragon", 0.6)
			C:keep(function() pcall(A.music, nil, 1.5) end)
		end
		if Controls and Controls.speed then Controls.speed("wood", 1.03) end
	end)
	local stepT = 0
	C:frame(function(dt)
		if phase ~= "run" then return end
		stepT -= dt
		if stepT < 0 then
			local k = math.clamp(1 - nearest / 50, 0.15, 1)
			stepT = 0.17
			C:shake(0.1 + 0.25 * k, 0.2)
			C:rumble(0.3 * k + 0.1, 0.1, 0.1)
			local t = trees[math.random(1, math.max(1, #trees))]
			if t then
				C:sound("tree_crash", t.cf.Position, { vol = 0.35, pitch = 1.5 + math.random() * 0.5, rolloff = 120 })
				C:fx("dust", CF(t.cf.Position), { small = true, size = 2 })
			end
		end
	end)

	-- ── the door ──
	C:on("wd_in", function(d) if d.by == C.uid then C:sound("door_open", nil, { pitch = 0.8 }) end end)
	local door = nil
	local function doorTo(a, time, sound)
		door = door or C:turnGroup("HutDoor")
		if not door then return end
		if not door.hinge then
			local best -- the hinge is where the map hung it
			local map = workspace:FindFirstChild(C.area or "Area_wood")
			local mk = map and map:FindFirstChild("Markers")
			local m = mk and mk:FindFirstChild("Door")
			best = m and m.CFrame * CF(-2.55, 0.15, -0.1) or CF()
			door.hinge, door.a = best, 112
		end
		local from, t0 = door.a, 0
		local stop
		stop = C:frame(function(dt)
			t0 += dt
			local k = math.min(1, t0 / time)
			door.a = from + (a - from) * (if sound == "slam" then k * k * k else k * k * (3 - 2 * k))
			door.set(door.hinge * ANG(0, math.rad(door.a - 112), 0) * door.hinge:Inverse())
			if k >= 1 then
				stop()
				if sound then C:sound(sound, door.hinge.Position, { vol = 1 }) end
			end
		end)
	end
	C:on("wd_shut", function()
		phase = "in"
		C:hint(nil)
		if Controls and Controls.speed then Controls.speed("wood", nil) end
		local A = sib("Audio")
		if A and A.music then pcall(A.music, "", 0.2) end
		-- it slams on an arm that was already inside
		local CAUGHT, OFF = 0.24, 1.62
		doorTo(25, CAUGHT, "slam")
		C:after(CAUGHT, function()
			C:shake(0.8, 0.5)
			C:rumble(1, 0.8, 0.3)
			C:sound("wight_screech", door and door.hinge.Position, { pitch = 0.6, vol = 0.9 })
			if door then C:fx("woodchips", door.hinge * CF(4.6, 4, 0), { size = 2 }) end
		end)
		local g = door and Rig.new("night_arm", { scale = 1.15 }, C.folder, meshes)
		if g then
			C:keep(function() g:destroy() end)
			local t0, stop, knocks = 0, nil, { 0.7, 0.95, 1.3 }
			stop = C:frame(function(dt)
				t0 += dt
				local come, go = math.clamp((t0 - 0.05) / 0.19, 0, 1), math.clamp((t0 - OFF) / 0.16, 0, 1)
				local hit = 0
				for _, at in knocks do if t0 > at then hit = math.max(hit, 1 - (t0 - at) / 0.22) end end
				local z = -5.2 * (1 - come) ^ 2 - 7 * go * go + 0.35 * hit
				local grope = math.clamp((t0 - 0.3) / 0.3, 0, 1)
				local gap = door.hinge * CF(4.78, 4.2 + 0.12 * math.sin(t0 * 23) * hit, -0.9) -- it turns where the door has it, not at the wrist
				local eye = gap:PointToObjectSpace(C:eye()) -- it knows where you are
				local yaw = math.clamp(math.atan2(eye.X, math.max(eye.Z, 0.5)), -0.62, 0.15) * grope
				local here = gap * ANG(math.rad(5 + 11 * math.sin(t0 * 5.1)) * grope, yaw + math.rad(7 * math.sin(t0 * 7.3)) * grope, 0) * CF(0, 0, 2.7 + z) * ANG(0, 0, math.rad(-20 + 30 * math.sin(t0 * 4)) * grope)
				for n = 1, 5 do -- each finger has a mind of its own, and they all close when the door bites
					local w = 0.5 + 0.5 * math.sin(t0 * 11 + n * 1.3)
					local curl = math.rad(-14 + 48 * w + 40 * hit)
					local spread = math.rad(({ -15, -5, 5, 14, 38 })[n]) * (1 - 0.5 * hit)
					g.pose["F" .. n] = ANG(curl, spread, 0)
					g.pose["G" .. n] = ANG(curl * 1.3 + math.rad(8), 0, 0)
				end
				g:apply(here)
				if go >= 1 then
					stop()
					g:destroy()
				end
			end)
			C:after(OFF - 0.02, function() C:sound("wood_crack", door.hinge.Position, { vol = 1, pitch = 1.3 }) end)
			C:after(OFF + 0.06, function() doorTo(0, 0.14, "slam") end)
			C:after(OFF + 0.2, function() -- and it leaves you something to remember it by
				C:shake(0.9, 0.45)
				C:rumble(1, 0.6, 0.25)
				C:sound("door_close", nil, { vol = 1, pitch = 0.8 })
				C:fx("woodchips", door.hinge * CF(4.8, 4, 0.4), { size = 2 })
				local twig = Rig.new("night_twig", { scale = 1.15 }, C.folder, meshes)
				if twig then
					C:keep(function() twig:destroy() end)
					local at, u, fall = door.hinge * CF(4.3, 3.9, 0.5), 0, nil
					fall = C:frame(function(dt)
						u = math.min(1, u + dt / 0.55)
						local y = if u < 0.8 then 3.75 * (1 - (u / 0.8) ^ 2) else 0.22 * math.sin((u - 0.8) / 0.2 * math.pi)
						twig:apply(CF(at.Position) * CF(0, -3.75 + y, 0.9 * u) * door.hinge.Rotation * ANG(0, 2.2 * u, 5 * (1 - u)))
						if u >= 1 then fall() end
					end)
				end
			end)
		else C:after(OFF, function() doorTo(0, 0.14, "slam") end) end
		C:after(0.3, function() if door and Camera and Camera.lookAt then Camera.lookAt(door.hinge.Position + V3(0, 3, 0) + door.hinge.RightVector * 2.5, 0.5) end end)
		for i, at in { 0.7, 0.95, 1.3 } do -- they all lean on it
			C:after(at, function()
				C:sound("slam", door and door.hinge.Position, { vol = 0.7 - i * 0.08, pitch = 0.8 })
				C:shake(0.45, 0.3)
				doorTo(37 - i * 3, 0.07)
				C:after(0.09, function() doorTo(25, 0.12) end)
			end)
		end
		-- and then, quite politely
		for i, at in { 2.7, 3.0, 3.3 } do C:after(at, function() C:sound("knock_wood", door and door.hinge.Position, { vol = 0.7, pitch = 1.5 }) end) end
	end)
	C:on("wd_small", function()
		doorTo(38, 1.3)
		C:sound("door_open", door and door.hinge.Position, { pitch = 1.2, vol = 0.6 })
		local g = Rig.new("night_tree", { scale = 0.075 }, C.folder, meshes)
		if not g or not door then return end
		C:keep(function() g:destroy() end)
		local ok, anim = pcall(function() return require("../Anim/walking_tree") end)
		local a, b = door.hinge * CF(3.4, 0, -1.6), door.hinge * CF(3.2, 0, 4.6)
		local t0, hop = 0, 0
		C:frame(function(dt, now)
			t0 += dt
			local q = math.clamp((t0 - 1.1) / 2.6, 0, 1)
			if C.outT then q = 1 - math.clamp((now - C.outT - 0.7) / 2.2, 0, 1) end -- back the way it came
			local n = q * 6
			local y = if q > 0 and q < 1 then math.abs(math.sin(n * math.pi)) * 0.5 else 0
			if math.floor(n) ~= hop and q < 1 then
				hop = math.floor(n)
				C:sound("step_wood", a.Position, { pitch = 1.9, vol = 0.5 })
			end
			local at = a.Position:Lerp(b.Position, q) + V3(0, y + 0.02, 0)
			local eye = C:eye()
			local cf = CFrame.lookAt(at, V3(eye.X, at.Y, eye.Z))
			if q >= 1 and not C.sat then
				C.sat = true
				C:sound("wight_purr", at, { pitch = 1.8, vol = 0.8 })
				C:fx("sparkle", CF(at + V3(0, 1.5, 0)), { small = true, color = "#ffd9a0" })
				doorTo(0, 0.8, "door_close")
			end
			if ok and type(anim) == "function" then pcall(anim, g, { anim = if q > 0 and q < 1 then "creep" else "idle", animT = t0, speed = if q > 0 and q < 1 then 2 else 0, seed = 7, tells = {}, lookAt = eye, root = cf, attr = function() return nil end }, now, dt) end
			if C.outT and q <= 0 then cf = CF(0, -500, 0) end
			g:apply(cf)
		end)
	end)
	C:on("wd_choice", function(d)
		if d.how ~= "cruel" then
			C:sound("wight_purr", nil, { pitch = 2, vol = 0.7 })
			return
		end
		C.outT = C:now()
		doorTo(38, 0.6)
		C:sound("door_open", door and door.hinge.Position, { pitch = 1.1, vol = 0.7 })
		C:after(3, function()
			doorTo(0, 0.35, "slam")
			C:shake(0.25, 0.3)
			C:rumble(0.5, 0.2, 0.2)
			-- and once more, quite politely
			for i, at in { 1.1, 1.4 } do C:after(at, function() C:sound("knock_wood", door and door.hinge.Position, { vol = 0.35, pitch = 1.6 }) end) end
		end)
	end)

	-- ── carrying it makes you slow, and they know ──
	C:frame(function()
		if taken and not C.slowed and phase ~= "run" then
			C.slowed = true
			if (((((ClientState.data.flags or {}).missions or {}).wood or {}).n) or 0) == 0 then C:hint("Look", "They only walk when you look away") C:after(4.6, function() if not C.toldTurn then C:hint(nil) end end) end
			if Controls and Controls.speed then
				Controls.speed("wood", 0.84)
				C:keep(function() Controls.speed("wood", nil) end)
			end
			C:after(5, function() if turned == 0 and not C.toldTurn then C.toldTurn = true C:hint("Jump", "Look behind you") C:after(4, function() C:hint(nil) end) end end)
			C:after(16, function() if readyAt == 0 then C:hint("Cast", "Flash") C:after(3.5, function() C:hint(nil) end) end end)
		end
	end)
end
