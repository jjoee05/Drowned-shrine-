--!nonstrict
-- The Unicorn, the part you see and feel. Owner: night. Rules and truth: server/Missions/glade. Aiming and pressing: Missions/_point.
--   a light that drops from your wand and settles in the grass, and the grass lit round it · wire that only shows when light is on it · its own light, brighter the more it trusts you · your breath, held
local Point = require("./_point")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local MOON, WIRE = Color3.fromHex("#dfe8ff"), Color3.fromHex("#c9d2d8")
return function(C)
	local Draw = C.Draw
	local uni, pool, water = nil, nil, 0
	local lights, wires = {}, {}
	local phase = "lead"
	local P
	P = Point(C, { reach = 60, wide = 3, pick = function(t)
		if t.kind == "hair" then return 3 end
		return true
	end, ground = function(eye, look)
		if phase ~= "lead" or look.Y > 0.15 then return nil end
		local hit = Draw.ray(eye, look * 66)
		if hit and (hit.Position - eye).Magnitude > 2 then return hit.Position end -- a twig or a trunk right before the eyes does not swallow the light: it lands beyond
		for i = 2, 32 do -- nothing straight ahead: feel for the ground along the way
			local at = eye + look * i * 2
			local g = Draw.ground(at, 6, 12)
			if g.Y > at.Y then return g end
		end
		return nil
	end, feel = function(t, own, color, at)
		if t and t.kind == "wire" then
			C:fx("castHit", CF(at), { color = color, power = 0.2 })
			C:sound("rope", at, { pitch = 1.5 })
			local w = wires[t.id]
			if w then w.ring = 1 end
			if own then C:rumble(0.4, 0.5, 0.09) end
		elseif not t then
			C:fx("sparkle", CF(at + V3(0, 0.4, 0)), { small = true, color = color })
			C:sound("wisp", at, { pitch = 1.3, vol = 0.6 })
			if own then C:rumble(0.12, 0.3, 0.06) end
		end
	end })
	C:on("un_begin", function(d)
		uni, pool = d.actor, d.pool
		if not C.beam then -- the one place where the moon gets through
			C.beam = true
			local high = d.moon + V3(12, 58, 10)
			local p = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.lookAt(high, d.moon) })
			local s = Instance.new("SpotLight")
			s.Face, s.Angle, s.Range, s.Color, s.Brightness, s.Shadows = Enum.NormalId.Front, 34, 60, Color3.fromHex("#bccdff"), 5, not C.small
			s.Parent = p
			local clear = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.94), NumberSequenceKeypoint.new(0.75, 0.93), NumberSequenceKeypoint.new(1, 1) })
			for i = 1, if C.small then 2 else 4 do
				local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
				a0.Parent, a1.Parent = p, p
				local off = V3(math.cos(i * 1.9) * 2.6, 0, math.sin(i * 1.9) * 2.6)
				a0.WorldPosition, a1.WorldPosition = high + off * 0.4, d.moon + off
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1, b.Width0, b.Width1, b.Segments, b.FaceCamera = a0, a1, 4, 10, 1, true
				b.LightEmission, b.LightInfluence, b.Color, b.Transparency = 0.6, 0, ColorSequence.new(Color3.fromHex("#b9caff")), clear
				b.Parent = p
			end
		end
		if not C.late then C:after(1.2, function() C:hint("Cast", "Put a light on the grass near it") end) end
	end)
	-- ── lights on the ground ──
	local function put(id, d)
		local core = C:part({ Size = V3(0.34, 0.34, 0.34), Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = Draw.color(d.color):Lerp(MOON, 0.55) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = Draw.color(d.color):Lerp(MOON, 0.3), 17, 0, false
		l.Parent = core
		lights[id] = { core = core, l = l, from = d.at, t0 = d.t0, till = d.till, dir = d.dir, float = d.float, k = 0, seed = math.random() * 6 }
	end
	C:on("un_light", function(d) put(d.id, d) end)
	C:on("un_off", function(d)
		local q = lights[d.id]
		if not q then return end
		q.off = true
		if d.eaten and uni then -- it goes into the unicorn, a mote at a time
			q.eaten = true
			C:fx("magicTrail", CF(q.core.Position), { color = "#dfe8ff", to = uni.Position + V3(0, 6, 0), time = 0.5 })
			C:fx("sparkle", CF(uni.Position + V3(0, 7, 0)), { size = 1.2, color = "#dfe8ff" })
		end
	end)
	C:frame(function(dt, t)
		for id, q in lights do
			q.k += ((if q.off then 0 else 1) - q.k) * math.min(1, dt * (if q.off then 5 else 7))
			if q.off and q.k < 0.03 then
				q.core:Destroy()
				lights[id] = nil
				continue
			end
			local at = q.from
			if q.float > 0 then at = Draw.ground(q.from + q.dir * q.float * math.clamp((t - q.t0) / 5, 0, 1) + V3(0, 3, 0), 4, 20) end
			if q.eaten and uni then at = at:Lerp(uni.Position + V3(0, 6, 0), 1 - q.k) end
			q.core.CFrame = CF(at + V3(0, 0.55 + 0.16 * math.sin(t * 2.4 + q.seed), 0))
			local left = q.till - t
			local dim = if left < 3 then 0.45 + 0.55 * math.abs(math.sin(t * 7)) else 1 -- about to go out
			q.l.Brightness = 1.5 * q.k * dim
			q.core.Size = V3(0.34, 0.34, 0.34) * math.max(0.05, q.k)
		end
	end)
	-- ── wire: a peg, a loop, a glint. Only seen where there is light on it ──
	local function drawWire(w)
		if w.s then return end
		w.s = {}
		local n, r = 10, 0.62
		for i = 1, n do
			local a, b = (i - 1) / n * 2 * math.pi, i / n * 2 * math.pi
			local c = w.at + V3(0, 0.85, 0)
			local x = V3(math.cos(w.turn), 0, math.sin(w.turn))
			table.insert(w.s, Draw.stroke(c + x * math.cos(a) * r + V3(0, math.sin(a) * r, 0), c + x * math.cos(b) * r + V3(0, math.sin(b) * r, 0), 0.035, WIRE, { mat = "Metal", trans = 1 }))
		end
		table.insert(w.s, Draw.stroke(w.at + V3(0, 0.25, 0), w.at + V3(math.cos(w.turn) * 1.7, 0.02, math.sin(w.turn) * 1.7), 0.035, WIRE, { mat = "Metal", trans = 1 }))
		w.peg = Draw.stroke(w.at + V3(math.cos(w.turn) * 1.7, -0.2, math.sin(w.turn) * 1.7), w.at + V3(math.cos(w.turn) * 1.85, 0.7, math.sin(w.turn) * 1.85), 0.16, Color3.fromHex("#5b4633"), { mat = "Wood" })
	end
	local function dropWire(w)
		for _, s in w.s or {} do Draw.free(s) end
		if w.peg then Draw.free(w.peg) end
		w.s, w.peg = nil, nil
	end
	C:keep(function() for _, w in wires do dropWire(w) end end)
	C:on("un_wire", function(d)
		local w = wires[d.id]
		if d.how == "snapped" then
			if w then
				C:sound("rope_snap", w.at, { pitch = 1.3 })
				C:fx("sparkle", CF(w.at + V3(0, 0.8, 0)), { small = true })
				dropWire(w)
				wires[d.id] = nil
			end
			return
		end
		if not w then
			w = { at = d.at, turn = #d.id * 1.7 + d.at.X, ring = 0, show = 0 }
			wires[d.id] = w
			drawWire(w)
		end
		if d.how == "shown" then w.known = true end
		if d.how == "caught" then
			w.known, w.caught = true, true
			C:shake(0.2, 0.3)
			C:rumble(0.8, 0.4, 0.25)
			C:hint("Cast", "Snap the wire at its leg")
			C:sound("chain", w.at, { pitch = 1.2 })
		end
	end)
	C:frame(function(dt, t)
		local eye = C:eye()
		for _, w in wires do
			w.ring = math.max(0, w.ring - dt * 3)
			local lit = if w.known then 1 else 0
			for _, q in lights do lit = math.max(lit, q.k * math.clamp(1.7 - (q.core.Position - w.at).Magnitude / 9, 0, 1)) end
			lit = math.max(lit, math.clamp(1.4 - (eye - w.at).Magnitude / 16, 0, 0.75))
			w.show += (lit - w.show) * math.min(1, dt * 5)
			local glint = 0.12 * math.max(0, math.sin(t * 1.9 + w.turn)) ^ 8 -- now and then the moon finds it
			local tr = 1 - math.clamp(w.show * (0.8 + 0.2 * math.sin(t * 6)) + glint + w.ring, 0, 1)
			for _, s in w.s or {} do s.Transparency = tr end
			if w.caught and t > (w.jerk or 0) then
				w.jerk = t + 0.8
				C:sound("chain", w.at, { pitch = 1.4, vol = 0.5 })
			end
		end
	end)
	-- ── how it feels about you ──
	local wary = 0
	C:on("un_wary", function(d)
		wary = C:now() + d.time
		C:sound("sting_name", nil, { vol = 0.25, pitch = 1.3 })
		C:rumble(0.5, 0, 0.12)
		C:hint("Move", "Stand still")
	end)
	local function calm()
		wary = 0
		C:hint(nil)
	end
	C:on("un_calm", calm)
	C:on("un_bolt", function(d)
		calm()
		C:shake(0.15, 0.3)
		C:fx("leafburst", CF(uni and uni.Position or d.from), { size = 1.2 })
	end)
	local lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = MOON, 16, 0, false
	glow.Parent = lamp
	local beat = 0
	C:frame(function(_, t)
		if not uni or not uni.Parent then
			glow.Brightness = 0
			return
		end
		local tr = uni:GetAttribute("Trust") or 0
		lamp.CFrame = CF(uni.Position + V3(0, 6.5, 0))
		glow.Range = 13 + 9 * tr + 8 * water
		glow.Brightness = (if t < wary then 0.5 else 0.8 + 1.4 * tr) * (0.9 + 0.1 * math.sin(t * 1.6)) + water
		if (t < wary or phase == "still") and t > beat then -- your own heart, while you hold your breath
			local d = (uni.Position - C:eye()).Magnitude
			if d < 30 then
				beat = t + (if phase == "still" then 0.75 + d / 40 else 0.5)
				C:sound("bench_thump", nil, { vol = 0.4, pitch = 0.6 })
				C:rumble(0.16, 0, 0.07)
			end
		end
	end)
	-- ── the pool wakes up ──
	C:on("un_water", function(d)
		phase = "still"
		C:hint("Move", "Stand still")
		C:after(5, function() C:hint(nil) end)
		local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(d.pool + V3(0, 3, 0)) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = MOON, 46, 0, false
		l.Parent = p
		C:frame(function(dt, t)
			water = math.min(1, water + dt / 2.5)
			l.Brightness = 2.2 * water * (0.88 + 0.12 * math.sin(t * 0.9))
		end)
		local a = 0
		C:every(0.7, function() -- rings run out over the water, and light with them
			a += 2.4
			C:fx("ringPulse", CF(V3(d.at.X, d.pool.Y + 0.15, d.at.Z) + V3(math.cos(a) * 2, 0, math.sin(a) * 2)), { color = "#dfe8ff", size = 2 })
			C:fx("mist", CF(d.pool + V3(math.cos(a) * 11, 0.4, math.sin(a) * 9)), { size = 1.4 })
		end)
	end)
	C:on("un_gift", function(d)
		phase = "gift"
		C:hint(nil)
		C:rumble(0.3, 0.2, 0.5)
		C:fx("heal", CF(d.at), { color = "#dfe8ff" })
		C:sound("unicorn_chime", d.at, { pitch = 0.8 })
		C:after(1, function() if #P.held == 0 then C:hint("Cast", "Take it") end end)
	end)
	P.lifted = function(_, own) if own then C:hint(nil) end end
end
