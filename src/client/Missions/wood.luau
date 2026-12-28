--!nonstrict
-- The Walking Wood, the part you see and feel: trees that are never caught moving, only caught having moved; seams that breathe and one that does not; frost, chalk, elbow room, the breathing at the heart. Owner: missions.
local Still = require("./_wood_still")
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local WARM, PALE = Color3.fromHex("#ffb45e"), Color3.fromHex("#cfe6e4")
local CHALK, FROST = Color3.fromHex("#f3e9d2"), Color3.fromHex("#d9ecf2")
-- a point on the bark of walking_tree at scale 1 (measured on the model: about 1.85 round a slightly crooked middle between 4 and 9 studs up); a = 0 is its front
local function bark(y, a, out)
	local r = 1.8 + (out or 0)
	return V3(0.4 + math.sin(a) * r, y, 0.12 - math.cos(a) * r)
end
return function(C)
	local Draw = C.Draw
	local trees, byActor = {}, {}
	local dark = Still.gutter(C)
	local breath, breathed = nil, 0

	-- ── the seams: the model has the crack of light down its front, this makes it live ──
	local function drawSeam(t, dt, now)
		local kind = t.a:GetAttribute("Seam")
		if not kind and not t.lamp then return end
		if not t.lamp then
			t.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Shadows = 24, 0, false
			l.Parent = t.lamp
			t.light = l
		end
		t.glow = (t.glow or 0) + ((if kind then 1 else 0) - (t.glow or 0)) * math.min(1, dt * (if kind then 1.2 else 5))
		if kind then t.seamKind = kind end
		-- the honest light breathes: slow, in and out, never quite the same twice, and it lights the ground. The other one is as steady as paint, and does not
		local b = 0.6
		if t.seamKind == "warm" then
			if breath and breath.actor == t.a then b = 0.5 - 0.5 * math.cos((now - breath.t0) / breath.period * 2 * math.pi) else b = 0.5 + 0.5 * math.sin(now * 1.35 + 0.35 * math.sin(now * 0.47)) end
		end
		local g = math.floor(t.glow * (if t.seamKind == "warm" then 0.18 + 1.05 * b + 0.3 * (t.open or 0) else 0.8) * 40) / 40
		if g ~= t.lastGlow then
			t.lastGlow = g
			t.a:SetAttribute("Glow", g) -- on this screen only
		end
		t.lamp.CFrame = t.cf * CFrame.new(0.4 * t.scale, 6 * t.scale, -3.4 * t.scale)
		t.light.Color = if t.seamKind == "warm" then WARM else WARM:Lerp(PALE, 0.42)
		t.light.Brightness = t.glow * (if t.seamKind == "warm" then 0.4 + 2.1 * b else 0.3)
		t.light.Range = if t.seamKind == "warm" then 16 + 10 * b else 7
	end
	-- ── the tells ──
	local function frost(t) -- fern-frost over the roots: short pale strokes that fork
		t.frost = {}
		for i = 1, 11 do
			local a = i / 11 * 2 * math.pi + math.sin(i * 7) * 0.2
			local d, e = V3(math.sin(a), 0, math.cos(a)), V3(math.sin(a + 0.5), 0, math.cos(a + 0.5))
			local r1, r2 = 2.6 + 0.4 * math.sin(i * 3), 4.8 + 1.1 * math.sin(i * 5)
			table.insert(t.frost, { d * r1 + V3(0, 0.5, 0), d * r2 + V3(0, 0.12, 0), 0.16 })
			table.insert(t.frost, { d * (r1 + 0.6) + V3(0, 0.3, 0), d * (r1 + 0.7) + e * 0.8 + V3(0, 0.1, 0), 0.1 })
		end
		for _, f in t.frost do
			f[4] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.1, FROST, { mat = "Glacier", trans = 0.25 })
			C:keep(function() Draw.free(f[4]) end)
		end
	end
	local function setUp(a, i)
		local t = { a = a, i = i, scale = a:GetAttribute("Scale") or 0.75, small = a:GetAttribute("Small") == true, tells = {}, lean = 0, wob = 0, caught = a:GetAttribute("Caught") or 0, cf = a.CFrame, seed = i * 1.7 }
		for w in string.gmatch(a:GetAttribute("Tells") or "", "[^,]+") do t.tells[w] = true end
		t.h = Still.hold(C, a, { r = if t.small then 1 else 2.4, h = 33 * t.scale, pose = function(cf, seen, now)
			-- frozen in the middle of a step: the trunk leans the way it was going, one side of the roots off the ground
			local up = if t.tells.float then 0.4 else 0
			local side = if t.foot then 1 else -1
			local tilt = t.lean * (if t.small then 0.26 else 0.03)
			local w = if t.small and t.wob > 0.01 then math.sin(now * 17) * 0.1 * t.wob else 0
			t.cf = cf * CFrame.new(0, up + tilt * (if t.small then 1.2 else 2), 0) * CFrame.Angles(-tilt * 0.7, 0, side * tilt + w)
			return t.cf
		end })
		if t.tells.frost then frost(t) end
		-- you can not walk through them (only on your own screen, and never while you stand inside one)
		t.block = C:part({ Size = V3(3.6 * t.scale + 0.3, 14, 3.6 * t.scale + 0.3), Transparency = 1 })
		trees[i], byActor[a] = t, t
	end
	C:on("wood_begin", function(d)
		for i, a in d.trees do if a and not byActor[a] then setUp(a, i) end end
		if C.sign then return end
		C.sign = C:part({ Size = V3(5.4, 2.5, 0.3), Material = Enum.Material.WoodPlanks, Color = Color3.fromHex("#6b4f33"), CFrame = CFrame.lookAt(d.sign + V3(0, 5.4, 0), d.sign + V3(0, 5.4, 0) + d.face) * CFrame.Angles(0, 0, 0.05), CastShadow = true })
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 60
		g.Parent = C.sign
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundTransparency = UDim2.fromScale(1, 1), 1
		l.Text, l.TextScaled, l.TextColor3 = d.text, true, Color3.fromHex("#efe0bd")
		l.Font = Enum.Font.Antique
		l.Parent = g
		for k = 0, 1 do -- underlined, twice, by somebody who minded
			local u = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.07, CHALK, { mat = "SmoothPlastic" })
			local s = C.sign.CFrame
			Draw.setStroke(u, s:PointToWorldSpace(V3(-1.9, -1.0 - k * 0.12, -0.17)), s:PointToWorldSpace(V3(1.8, -1.03 - k * 0.1, -0.17)), 0.06)
			C:keep(function() Draw.free(u) end)
		end
	end)
	C:frame(function(dt, now)
		local me = C:me()
		local mine = me and me.Position or V3(0, 1e4, 0)
		for _, t in trees do
			if not t.a.Parent then
				if not t.gone then
					t.gone = true
					t.block.CanCollide = false
					for _, p in t.chalk or {} do Draw.free(p) end
					for _, f in t.frost or {} do Draw.free(f[4]) end
					if t.light then t.light.Brightness = 0 end
				end
				continue
			end
			local h = t.h
			if not h.seen then
				t.lean += ((if h.step then 1 else 0) - t.lean) * math.min(1, dt * 6)
				if h.moved > 2.4 then h.moved, t.foot = 0, not t.foot end
			end
			local c = t.a:GetAttribute("Caught") or 0
			if c ~= t.caught then
				t.caught = c
				t.wob = 1
				if c >= 3 then t.shyT = now + 5 end
			end
			t.wob = math.max(0, t.wob - dt * 0.22)
			drawSeam(t, dt, now)
			if h.dist < 34 and now > (t.eyeT or 0) then -- they watch you back
				t.eyeT = now + 0.2 + t.seed % 0.2
				t.a:SetAttribute("LookAt", (C:eye()))
			end
			for _, f in t.frost or {} do Draw.setStroke(f[4], t.cf:PointToWorldSpace(f[1] * t.scale), t.cf:PointToWorldSpace(f[2] * t.scale), f[3]) end
			-- honest trees drop a leaf now and then
			if h.dist < 45 and not t.tells.bare and not t.small and now > (t.leafT or now + t.seed % 5) then
				t.leafT = now + 5 + (t.seed * 3.1) % 6
				C:fx("leafburst", t.cf * CFrame.new(0, 20 * t.scale, 0), { n = 3, size = 0.6, color = "#b9bab0" })
			elseif not t.leafT then t.leafT = now + t.seed % 6 end
			-- its shape is solid, unless you happen to be standing in it
			t.block.CFrame = CFrame.new(t.cf.Position + V3(0, 7, 0))
			t.block.CanCollide = not t.small and ((t.cf.Position - mine) * FLAT).Magnitude > 2.6 * t.scale + 1.4
			if t.a:GetAttribute("Chalk") and not t.chalk then
				t.chalk = {}
				for s = 1, 2 do
					for k = 1, 2 do
						local p = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.16, CHALK, { mat = "SmoothPlastic" })
						table.insert(t.chalk, p)
						C:keep(function() Draw.free(p) end)
					end
				end
			end
			if t.chalk then
				for s = 1, 2 do
					for k = 1, 2 do
						local e, a0 = if k == 1 then 1 else -1, (s - 1) * math.pi
						Draw.setStroke(t.chalk[(s - 1) * 2 + k], t.cf:PointToWorldSpace(bark(5.6, a0 - 0.42 * e, 0.2) * t.scale), t.cf:PointToWorldSpace(bark(7.4, a0 + 0.42 * e, 0.2) * t.scale), 0.17)
					end
				end
			end
			-- two leaves, held up in front of its eyes
			if t.small and (t.leaves or t.shyT) then
				if not t.leaves then
					t.leaves = {}
					for k = 1, 2 do t.leaves[k] = C:part({ Size = V3(0.75, 0.95, 0.08), Material = Enum.Material.LeafyGrass, Color = Color3.fromHex(if k == 1 then "#7d9a4a" else "#90a855"), Shape = Enum.PartType.Block, CastShadow = true }) end
				end
				local up = math.clamp((t.shyT or 0) - now, 0, 1)
				t.up = (t.up or 0) + (up - (t.up or 0)) * math.min(1, dt * 8)
				local peek = if math.sin(now * 0.9) > 0.86 then 0.28 else 0 -- it peeps
				local eye = C:eye()
				local face = CFrame.lookAt(t.cf.Position, V3(eye.X, t.cf.Position.Y, eye.Z))
				for k, p in t.leaves do
					local s = if k == 1 then 1 else -1
					p.CFrame = face * CFrame.new(s * (0.32 + peek * 0.6 + (1 - t.up) * 0.7), 1.1 + 1.0 * t.up, -0.75) * CFrame.Angles(0.1, 0, s * (0.25 + 0.05 * math.sin(now * 13)))
					p.Transparency = if t.up < 0.05 then 1 else 0
				end
			end
		end
	end)
	C:on("wood_seen", function() C:sound("step_grass", nil, { vol = 0.3, pitch = 1.8 }) end)
	-- the seam sings very quietly, so that it can be found by ear; the other one is as silent as it is still
	C:every(3.7, function()
		for _, t in trees do
			if t.a.Parent and t.a:GetAttribute("Seam") == "warm" and t.h.dist < 90 then C:sound("wisp", t.cf.Position + V3(0, 5, 0), { vol = 0.5, pitch = 0.8, rolloff = 90 }) end
		end
	end)

	-- ── elbow room ──
	local room, roomK, creakAt = nil, 0, 0
	C:on("wood_room", function(d)
		roomK = d.k
		if d.k > 0.12 and not room then room = C:ui("hush", { label = "Elbow room" }) end
		if room then room.set(d.k, 1, 0) end
		if d.k <= 0 and room then
			room.destroy()
			room = nil
		end
		if d.k > 0.35 and os.clock() - creakAt > 1.6 - d.k then
			creakAt = os.clock()
			local eye, look = C:eye()
			C:sound("creak", eye - look * 5, { vol = 0.3 + 0.6 * d.k, pitch = 0.7 })
			C:shake(0.04 + 0.12 * d.k, 0.3)
			C:rumble(0.1 + 0.35 * d.k, 0, 0.15)
		end
	end)
	C:on("wood_fold", function()
		dark.flash(0.7)
		C:shake(0.6, 0.6)
		C:rumble(0.8, 0.4, 0.4)
		if room then room.destroy() room = nil end
	end)
	-- the one that makes no noise: your own heart is the only warning
	C:on("wood_near", function(d)
		C:sound("bench_thump", nil, { vol = 0.35 + 0.5 * d.k, pitch = 0.55 })
		C:after(0.17, function() C:sound("bench_thump", nil, { vol = 0.25 + 0.3 * d.k, pitch = 0.48 }) end)
		C:rumble(0.25 + 0.4 * d.k, 0, 0.09)
	end)
	C:on("wood_touch", function()
		dark.flash(0.45)
		C:shake(0.5, 0.5)
		C:rumble(0.9, 0.6, 0.35)
	end)
	C:on("wood_chalk", function()
		C:shake(0.08, 0.2)
		C:rumble(0.2, 0.3, 0.1)
	end)
	C:on("wood_gone", function(d) -- the tree is gone; the chalk hangs there a moment longer
		local s = d.scale or 0.75
		local eye = C:eye()
		local face = CFrame.lookAt(d.at, V3(eye.X, d.at.Y, eye.Z)) * CFrame.new(0, 5.6 * s, -1.4 * s)
		for k = -1, 1, 2 do
			local p = Draw.stroke(face:PointToWorldSpace(V3(-0.7 * k, -0.9, 0)), face:PointToWorldSpace(V3(0.7 * k, 0.9, 0)), 0.17, CHALK, { mat = "SmoothPlastic" })
			C:after(2.2, function() Draw.fade(p, 1.4) end)
		end
		C:fx("ghost", CFrame.new(d.at + V3(0, 4, 0)), { size = 2 })
		C:fx("mist", CFrame.new(d.at), { size = 1.5 })
		C:shake(0.12, 0.8)
	end)

	-- ── breathing with it ──
	local grab, pull, down = nil, nil, false
	C:on("wood_breath", function(d) breath = d end)
	local function letgo()
		if grab then grab() grab = nil end
		if pull then pull.destroy() pull = nil end
		down = false
		C:hint(nil)
		C:hold(nil)
	end
	C:on("wood_me", function(d)
		letgo()
		if not d.on then return end
		C:hold("none")
		C:gesture("reach", 1)
		pull = C:ui("pull", { label = "Hold while the light swells, let go as it fades" })
		C:hint("Cast", "Breathe in with it")
		C:after(8, function() if grab then C:hint("Back", "Take your hands away") end end)
		grab = C:grab({ "Cast", "Dodge" }, function(action, on)
			if action == "Dodge" then
				if on then C:send("letgo") end
				return
			end
			down = on
			C:send("hands", { on = on })
		end)
	end)
	C:frame(function(dt, now)
		if not breath then return end
		local b = 0.5 - 0.5 * math.cos((now - breath.t0) / breath.period * 2 * math.pi)
		local rising = math.sin((now - breath.t0) / breath.period * 2 * math.pi) > 0
		if pull then pull.set(b, if rising then 0.0 else 0.92, if rising then 0.98 else 1, down and not rising) end
		if down and rising then
			breathed += dt
			if breathed > 0.3 then
				breathed = 0
				C:rumble(0.08 + 0.25 * b, 0, 0.3)
			end
		end
		local phase = math.floor((now - breath.t0) / breath.period * 2)
		if phase ~= breath.phase and now > breath.t0 then
			breath.phase = phase
			C:sound("wisp", breath.actor.Position + V3(0, 4, 0), { pitch = if phase % 2 == 0 then 0.75 else 0.6, vol = 0.8 })
		end
	end)
	C:on("wood_open", function(d)
		letgo()
		breath = nil
		local t = byActor[d.actor]
		if t then
			local k = 0
			local stop
			stop = C:frame(function(dt)
				k += dt
				t.open = math.sin(math.min(1, k / 1.4) * math.pi / 2) * (1 - math.clamp((k - 16) / 4, 0, 1))
				if k > 21 then stop() end
			end)
			C:fx("embers", CFrame.new(t.cf.Position + V3(0, 5, 0)), { size = 1.4 })
		end
		C:shake(0.1, 1)
	end)
end
