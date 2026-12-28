--!nonstrict
-- The Dragon Hunt, the part you see and feel: prints in the snow, the huddled sheep, the sleeper's ear, stones, lanes of fire, storms, the ballista in your hands, the ride, the quiet. Owner: dragon.
local Players = game:GetService("Players")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local LAMP, IRON = Color3.fromHex("#ffc48a"), Color3.fromHex("#b8b2a4")
return function(C)
	local Draw = C.Draw
	local kind, tint, color = "cinder", Color3.fromHex("#ff7a2a"), "#ff7a2a"
	C:on("dr_type", function(d)
		kind, color, tint = d.type, d.color, Color3.fromHex(d.color)
	end)
	local function me() return Players.LocalPlayer.UserId end
	local function glow(at, range, bright, col)
		local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(at) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = col or tint, range, bright
		l.Parent = p
		return p, l
	end
	-- where a bone of an actor is now; `rest` (seen from its feet) when it is not drawn
	local function bone(actor, name, rest)
		local rig = actor and C:rig(actor)
		local cf = rig and rig:boneCF(name)
		return cf or (actor and actor.Parent and actor.CFrame * CF(rest or V3(0, 12, 0))) or CF(0, -500, 0)
	end

	-- ───────── night 1: sheep ─────────
	C:on("dr_flock", function(d)
		for i, a in d.list do
			if typeof(a) ~= "Instance" then continue end
			local cf, last, hop = a.CFrame, C:now(), 0
			C:drive(a, function(t)
				if not a.Parent then return nil end
				local dt = math.clamp(t - last, 0, 0.1)
				last = t
				local before = cf.Position
				cf = cf:Lerp(a.CFrame, 1 - math.exp(-dt * 11))
				local v = if dt > 0 then ((cf.Position - before) * FLAT).Magnitude / dt else 0
				hop += dt * math.clamp(v, 0, 12) * 0.95
				if v > 0.8 then
					local s = math.abs(math.sin(hop))
					return cf * CF(0, s * 0.16 * math.min(v, 10), 0) * CFrame.Angles(math.cos(hop * 2) * 0.02 * v, 0, math.sin(hop) * 0.05)
				end
				local fear = 0.5 + 0.5 * math.sin(t * 0.9 + i * 2) -- a shiver goes round the flock
				return cf * CF(math.sin(t * 34 + i) * 0.018 * fear, math.sin(t * 1.7 + i) * 0.02, 0) * CFrame.Angles(0, math.sin(t * 0.7 + i * 1.3) * 0.1, 0)
			end)
		end
	end)

	-- ───────── the prints ─────────
	-- a print is five pressed strokes that hug the ground; the right foot is the light one. In the seams lies a little of what it is made of.
	local prints, nextAt = {}, nil
	local function printAt(at, dir, side, big)
		local r = V3(-dir.Z, 0, dir.X) * side
		local base = at + r * 4.4
		local out = {}
		local dark = Color3.fromHex(if kind == "cinder" then "#17110e" elseif kind == "tempest" then "#2b3242" else "#59606b")
		local faint = if side > 0 then 0.55 else 0.25
		local function press(a, b, w)
			local g1, g2 = Draw.ground(a, 5, 14), Draw.ground(b, 5, 14)
			local p = Draw.stroke(g1 + V3(0, 0.03, 0), g2 + V3(0, 0.03, 0), w, dark, { mat = "Slate", trans = faint })
			p.Size = V3(p.Size.X, 0.09, p.Size.Z)
			table.insert(out, p)
			C:keep(function() Draw.free(p) end)
			return g2
		end
		local s = if big then 1.15 else 1
		press(base - dir * 1.5 * s, base + dir * 0.9 * s, 2.7 * s)
		for i = -1, 1 do
			local d = (dir + r * i * 0.52).Unit
			local tip = press(base + d * 1 * s, base + d * 3.4 * s, 1.05 * s)
			press(tip + d * 0.3, tip + d * 1.2 * s, 0.4)
		end
		press(base - dir * 1.6 * s, base - dir * 2.9 * s, 0.7)
		local seam = Draw.stroke(Draw.ground(base - dir * 1.4) + V3(0, 0.1, 0), Draw.ground(base + dir * 3) + V3(0, 0.1, 0), 0.12, tint, { trans = 1 })
		C:keep(function() Draw.free(seam) end)
		table.insert(prints, { at = base, seam = seam, off = math.random() * 6, big = big })
	end
	C:on("dr_prints", function(d)
		local side = 1
		for i, cf in d.list do
			local to = d.list[i + 1] and d.list[i + 1].Position or cf.Position + cf.LookVector * 40
			local v = (to - cf.Position) * FLAT
			printAt(cf.Position, v.Unit, side, true)
			local n = math.floor(v.Magnitude / 13)
			for k = 1, n - 1 do
				side = -side
				printAt(cf.Position:Lerp(to, k / n), v.Unit, side, false)
			end
			side = -side
		end
	end)
	local beaconPart, beacon = glow(V3(0, -400, 0), 16, 0, LAMP)
	C:on("dr_next", function(d)
		nextAt = d.at
		beaconPart.CFrame = CF(d.at + V3(0, 2.6, 0))
		C:fx("embers", CF(d.at + V3(0, 0.6, 0)), { color = color, time = 90, size = 0.8 })
	end)
	C:frame(function(_, t)
		if #prints == 0 then return end
		local eye = C:eye()
		for _, p in prints do
			local near = math.clamp(1.3 - (p.at - eye).Magnitude / 22, 0, 1)
			p.seam.Transparency = 1 - near * (0.35 + 0.3 * math.sin(t * 2.1 + p.off))
		end
		if nextAt then beacon.Brightness = 0.7 + 0.35 * math.sin(t * 2.4) end
	end)
	C:on("dr_sign", function(d)
		C:fx("glowrune", CF(d.at), { color = "#ffc48a" })
		if d.by == me() then
			C:gesture("reach", 1.2)
			C:rumble(0.15, 0.3, 0.12)
		end
	end)
	C:on("dr_over", function(d) -- it goes over: the air comes down on you, wing-beat by wing-beat
		local n = 0
		C:every(0.62, function()
			n += 1
			local k = math.sin(math.min(1, n * 0.62 / d.time) * math.pi)
			C:shake(0.05 + 0.2 * k, 0.5)
			C:rumble(0.1 + 0.6 * k, 0, 0.18)
			local r = C:me()
			if r and k > 0.5 then C:fx("snow", CF(r.Position + V3(math.random(-9, 9), 5, math.random(-9, 9))), {}) end
			return n * 0.62 < d.time
		end)
	end)

	-- ───────── stones ─────────
	local stones, stoneHint = 0, false
	local okC, Controls = pcall(require, "../Controls")
	local function hintStones()
		if stones > 0 and not C._prop then
			C:hint("Next", if stones == 1 then "Throw your last stone" else `Throw a stone ({stones})`)
			stoneHint = true
		elseif stoneHint then
			C:hint(nil)
			stoneHint = false
		end
	end
	C:on("dr_stones", function(d)
		stones = d.n
		hintStones()
	end)
	if okC and Controls.pressed then
		C:keep(Controls.pressed:Connect(function(action)
			if action ~= "Next" or stones <= 0 or Controls.context ~= "play" then return end
			local _, d = C:eye()
			C:gesture("reach", 2)
			C:send("stone", { d = d })
		end))
	end
	C:on("dr_stone", function(d)
		local p = C:part({ Size = V3(0.7, 0.55, 0.6), Color = Color3.fromHex("#6d6a68"), Material = Enum.Material.Slate, CFrame = CF(d.from) })
		local stop
		stop = C:frame(function(_, t)
			local k = math.clamp(t - d.t0, 0, d.time)
			p.CFrame = CF(d.from + d.v * k - V3(0, d.g * k * k / 2, 0)) * CFrame.Angles(k * 9, k * 5, 0)
			if t - d.t0 > d.time + 6 then
				stop()
				p:Destroy()
			end
		end)
	end)
	C:on("dr_ear", function(d) -- sound you can see: this is what she goes by
		C:fx("ringPulse", CF(d.at + V3(0, 0.3, 0)), { color = color, size = 0.6 + d.k })
	end)

	-- ───────── night 2: it sleeps ─────────
	local ear, frozen, sleeper = nil, nil, nil
	C:on("dr_lair", function(d)
		sleeper = d.actor
		local gold = d.type ~= "pale"
		for i, l in d.loose do -- loose coins, or loose bones: anything that rings
			for k = 1, 16 do
				local a = k * 2.4 + i
				local r = l.r * math.sqrt(k / 16)
				local at = Draw.ground(l.at + V3(math.cos(a) * r, 2, math.sin(a) * r), 4, 12)
				C:part({ Size = if gold then V3(0.09, 0.8, 0.8) else V3(0.3, 0.26, 1.7), Shape = if gold then Enum.PartType.Cylinder else Enum.PartType.Block, Material = if gold then Enum.Material.Metal else Enum.Material.Sandstone, Color = Color3.fromHex(if gold then "#d6a23e" else "#d8ccb0"), Reflectance = if gold then 0.15 else 0, CastShadow = true,
					CFrame = CF(at + V3(0, 0.08, 0)) * CFrame.Angles(0, a * 3, 0) * CFrame.Angles(math.sin(k) * 0.3, 0, if gold then math.pi / 2 + math.cos(k * 3) * 0.35 else math.sin(k * 5) * 0.2) })
			end
			C:every(3 + i * 0.7, function() C:fx("sparkle", CF(l.at + V3(0, 0.5, 0)), { small = true }) end)
		end
		local _, belly = glow(d.actor.Position + V3(0, 9, 0), 34, 0.8)
		C:frame(function(_, t) belly.Brightness = 0.55 + 0.5 * math.sin(t * 1.05) end)
		C:every(6, function() C:sound("dragon_growl", d.actor.Position, { pitch = 0.55, vol = 0.35 }) end)
	end)
	C:on("dr_points", function(d)
		for i, s in d.list do
			local at = Draw.ground((d.cf * CF(s.off)).Position + V3(0, 3, 0), 4, 16) + V3(0, 2.4, 0)
			C:every(4 + i * 0.6, function() C:fx("sparkle", CF(at), { small = true, color = "#ffc48a" }) end)
		end
	end)
	C:on("dr_stir", function(d)
		if d.off then
			if ear then ear.destroy() end
			ear = nil
			return
		end
		ear = ear or C:ui("hush", { label = "How much of you it can hear" })
		if not ear then return end
		ear.set(math.clamp(d.n, 0, 1), if d.frozen then 0.14 else 0.45, math.sin(C:now() * 1.05))
		if d.k > 0.6 and not frozen then C:rumble(0.2 * d.k, 0, 0.08) end
	end)
	C:on("dr_freeze", function(d)
		if C:now() > d.t + d.time then return end
		frozen = d.t + d.time
		if ear then ear.label("Not a finger. Not an eyelash") ear.jolt() end
		C:shake(0.12, 0.6)
		C:every(0.55, function() -- your own heart
			if C:now() > frozen then
				frozen = nil
				if ear then ear.label("How much of you it can hear") end
				return false
			end
			C:rumble(0.5, 0, 0.07)
			return
		end)
	end)

	-- ───────── breath: a carrier at its teeth pulls the jet along ─────────
	C:on("dr_breath", function(d)
		if typeof(d.actor) ~= "Instance" then return end
		local nozzle = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = bone(d.actor, "Mouth", V3(0, 24, -36)) })
		local lit, dead = false, false
		C:fx("embers", nozzle, { color = d.type ~= "cinder" and color or nil, time = math.max(0.2, d.t - C:now()), size = 2 }) -- breathing in
		local stop
		stop = C:frame(function(_, t)
			local m = bone(d.actor, "Mouth", V3(0, 24, -36))
			local down = if d.air then V3(0, -0.85, 0) elseif d.small then V3(0, -0.05, 0) else V3(0, -0.3, 0)
			nozzle.CFrame = CFrame.lookAt(m.Position, m.Position + d.dir * FLAT + down)
			if t >= d.t and not lit then
				lit = true
				C:fx(if d.type == "cinder" then "breathFire" else "breathStorm", nozzle, { time = d.time, size = if d.small then 1.6 else 3.4, color = if d.type == "pale" then color else nil })
				local r = C:me()
				local k = r and math.clamp(1 - (r.Position - m.Position).Magnitude / 90, 0, 1) or 0
				C:shake(0.1 + 0.35 * k, d.time)
				C:rumble(0.2 + 0.6 * k, 0.4 * k, math.min(1, d.time))
			end
			if t > d.t + d.time + 0.6 and not dead then
				dead = true
				stop()
				nozzle:Destroy()
			end
		end)
	end)

	-- ───────── lanes ─────────
	local lanes = {}
	local function dropLane(id)
		local l = lanes[id]
		if not l then return end
		lanes[id] = nil
		for _, h in l.fires do h() end
		for _, p in l.edge do Draw.fade(p, 0.6) end
	end
	C:keep(function() for id in lanes do dropLane(id) end end)
	C:on("dr_lane", function(d)
		local l = { fires = {}, edge = {}, till = C:now() + d.time }
		lanes[d.id] = l
		local side = V3(-d.dir.Z, 0, d.dir.X)
		local fire = d.type == "cinder"
		local n = math.max(2, math.floor(d.len / 7))
		for i = 0, n - 1 do
			local at = Draw.ground(d.from + d.dir * (i + 0.5) * d.len / n + side * (if i % 2 == 0 then 1.6 else -1.6) + V3(0, 3, 0), 6, 22)
			C:after(i * 0.03, function()
				if lanes[d.id] ~= l then return end
				local FX = require("../FX")
				local h = FX.play(if fire then "fire" else "sparkle", CF(at), { time = d.time, size = if fire then 2.6 else 1.6, color = if fire then nil else color })
				if h then table.insert(l.fires, function() h.stop() end) end
			end)
		end
		for _, s in { 1, -1 } do -- where it is safe to stand must be plain on a small screen
			local a = d.from + side * s * d.width / 2
			for i = 0, 5 do
				local g1, g2 = Draw.ground(a + d.dir * d.len * i / 6, 6, 22), Draw.ground(a + d.dir * d.len * (i + 1) / 6, 6, 22)
				table.insert(l.edge, Draw.stroke(g1 + V3(0, 0.1, 0), g2 + V3(0, 0.1, 0), 0.24, tint, { trans = 0.25 }))
			end
		end
		C:after(d.time, function() if lanes[d.id] == l then dropLane(d.id) end end)
	end)
	C:on("dr_lanes_out", function(d)
		if d.all then for id in table.clone(lanes) do dropLane(id) end return end
		for _, id in d.ids do dropLane(id) end
		C:fx("mist", CF(d.at + V3(0, 2, 0)), { size = 2 })
	end)

	-- ───────── butts and rods ─────────
	local things = {}
	for i = 1, 4 do
		C:on("dr_thing" .. i, function(d)
			local s = things[i]
			if not s then
				s = { k = if d.on then 1 else 0 }
				things[i] = s
				local yaw = d.actor and d.actor.CFrame.Rotation or CFrame.identity
				local last = C:now()
				if typeof(d.actor) == "Instance" then
					C:drive(d.actor, function(t)
						local dt = math.clamp(t - last, 0, 0.1)
						last = t
						if kind == "cinder" then -- over it goes, and somebody stands it up again
							s.k += ((if s.on then 1 else 0) - s.k) * math.min(1, dt * (if s.on then 2 else 7))
							local axis = Vector3.yAxis:Cross(s.dir or Vector3.xAxis)
							return CF(s.at) * CFrame.fromAxisAngle(axis, (1 - s.k) * 1.5) * yaw
						end
						s.k += ((if s.on then 1 else 0) - s.k) * math.min(1, dt * 5) -- lies in its socket until it is raised
						return CF(s.at) * yaw * CFrame.Angles(math.rad(82) * (1 - s.k), 0, 0)
					end)
				end
			end
			s.on, s.at, s.dir = d.on, d.at, d.dir and (d.dir * FLAT).Unit or s.dir
			if d.on and kind == "tempest" then
				C:every(0.5, function() -- it hums, and spits a little
					if not s.on then return false end
					C:fx("sparkle", CF(d.at + V3(0, 14, 0)), { color = color, small = true })
					return
				end)
			end
		end)
	end
	local function arc(a, b, col, n)
		local pts, l = { a }, {}
		for i = 1, n do
			local k = i / n
			pts[i + 1] = a:Lerp(b, k) + (if i < n then V3(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * (b - a).Magnitude * 0.13 else Vector3.zero)
			l[i] = Draw.stroke(pts[i], pts[i + 1], 0.34, col, {})
		end
		C:after(0.09, function() for _, p in l do Draw.fade(p, 0.16) end end)
	end
	C:on("dr_arc", function(d)
		for i = 0, 7 do
			C:after(i * 0.11, function()
				arc(d.from, bone(d.actor, if i % 2 == 0 then "Back" else "Head", V3(0, 17, 0)).Position, tint, 8)
				C:fx("sparkle", bone(d.actor, "Back", V3(0, 17, 0)), { color = color })
			end)
		end
	end)
	C:on("dr_strike", function(d)
		local wait = math.max(0, d.t - C:now())
		for i = 0, 3 do -- the hair on the ground stands up first
			C:after(wait * i / 4, function() C:fx("sparkle", CF(d.at + V3(0, 0.6, 0)), { color = color, small = true, size = 1 + i * 0.4 }) end)
		end
		C:after(wait, function()
			C:fx("lightning", CF(d.at + V3(0, if d.rod then 15 else 0, 0)), { color = color, size = if d.small then 0.6 else 1.4 })
			C:sound("thunder", d.at, { vol = if d.small then 0.4 else 1, pitch = 1.1 })
			local r = C:me()
			local k = r and math.clamp(1 - (r.Position - d.at).Magnitude / 70, 0, 1) or 0
			C:shake(0.08 + 0.45 * k, 0.5)
			C:rumble(0.7 * k, 0.5 * k, 0.2)
		end)
	end)
	C:on("dr_gust", function(d) -- first the air shows which way, then it comes
		local l = {}
		for i = 1, 26 do l[i] = { p = Draw.stroke(Vector3.zero, V3(0, 0, 1), 0.09, Color3.fromHex("#dfe8f4"), { trans = 0.5, mat = "SmoothPlastic" }), a = math.random() * 6.28, r = 6 + math.random() * 34, h = 0.6 + math.random() * 9, s = math.random() } end
		local stop, dead
		local function clear()
			if dead then return end
			dead = true
			for _, x in l do Draw.free(x.p) end
		end
		C:keep(clear)
		stop = C:frame(function(_, t)
			local r = C:me()
			if not r or t > d.t + d.time then
				stop()
				clear()
				return
			end
			local hard = t > d.t
			for _, x in l do
				local run = ((t * (if hard then 2.2 else 0.7) + x.s) % 1 - 0.5) * 60
				local at = V3(r.Position.X, r.Position.Y - 3, r.Position.Z) + V3(math.cos(x.a) * x.r, x.h, math.sin(x.a) * x.r) + d.dir * run
				Draw.setStroke(x.p, at, at + d.dir * (if hard then 9 else 2.5), if hard then 0.14 else 0.08)
				x.p.Transparency = (if hard then 0.35 else 0.62) + math.abs(run) / 60 * 0.6
			end
		end)
		C:after(math.max(0, d.t - C:now()), function()
			C:shake(0.25, d.time)
			C:rumble(0.6, 0.2, 0.6)
		end)
	end)

	-- ───────── the ballistas ─────────
	local bals, mine, release, meter = {}, nil, nil, nil
	C:on("dr_bals", function(d)
		for i, cf in d.list do
			if bals[i] then continue end
			local pivot = cf * CF(0, 4.4, -4)
			bals[i] = { cf = cf, pivot = pivot, dir = cf.LookVector, want = cf.LookVector, k = 0, kick = 0, top = C:turnGroup("BallistaTop" .. i) }
		end
	end)
	C:on("dr_bal_aim", function(d)
		local b = bals[d.i]
		if b and d.who ~= me() and typeof(d.d) == "Vector3" then b.want = d.d end
	end)
	C:on("dr_bal", function(d)
		local b = bals[d.i]
		if b and not d.who then b.want, b.k = b.cf.LookVector, 0 end
	end)
	C:on("dr_bal_k", function(d)
		local b = bals[d.i]
		if not b then return end
		if d.k == 0 and b.k > 0 then b.kick = 1 end
		b.k = d.k
	end)
	local beads = {}
	local function dropBeads()
		for _, p in beads do Draw.free(p) end
		table.clear(beads)
	end
	C:keep(dropBeads)
	local cranking, crankT = false, 0
	local function leave()
		mine, cranking = nil, false
		if release then release() release = nil end
		if meter then meter.destroy() meter = nil end
		dropBeads()
		C:hint(nil)
		C:hold(nil)
		hintStones()
	end
	local function crank()
		if not mine or C:now() - crankT < 0.18 then return end
		crankT = C:now()
		C:send("crank")
		C:shake(0.04, 0.1)
		C:rumble(0.15 + 0.35 * mine.k, 0.2, 0.06)
	end
	C:on("dr_bal_me", function(d)
		if not d.on then
			leave()
			return
		end
		if release then leave() end
		mine = bals[d.i]
		if not mine then return end
		C:hold("rope_coil")
		meter = C:ui("pull", { label = "The string" })
		C:hint("Ward", "Crank it. Then loose")
		C:after(6, function() if mine then C:hint("Dodge", "Jump clear") end end)
		release = C:grab({ "Cast", "Ward", "Dodge" }, function(action, down)
			if action == "Ward" then
				cranking = down
				if down then crank() end
			elseif down and action == "Dodge" then C:send("letgo")
			elseif down and action == "Cast" and mine then
				local _, look = C:eye()
				if mine.k < 0.35 then
					C:rumble(0.2, 0, 0.08)
					return
				end
				C:send("loose", { d = look })
				C:shake(0.4, 0.35)
				C:rumble(1, 0.6, 0.18)
				C:gesture("reach", 2)
			end
		end)
	end)
	C:frame(function(dt)
		if cranking and C:now() - crankT > 0.24 then crank() end -- holding works as well as hammering, a little slower
		for _, b in bals do
			if b == mine then
				local _, look = C:eye()
				b.want = look
			end
			b.dir = b.dir:Lerp(b.want, math.min(1, dt * (if b == mine then 16 else 6)))
			b.kick = math.max(0, b.kick - dt * 5)
			if b.top and b.dir.Magnitude > 0.05 then
				local turn = CFrame.lookAt(b.pivot.Position, b.pivot.Position + b.dir) * CF(0, 0, b.kick * 0.9 + b.k * 0.35)
				b.top.set(turn * b.pivot:Inverse())
			end
		end
		if not mine then return end
		if meter then meter.set(mine.k, 0.62, 1, mine.k > 0.9) end
		-- the path of the bolt, as beads: the same sum the server does
		local eye, look = mine.cf.Position + V3(0, 5, 0), nil
		_, look = C:eye()
		local from = (mine.cf * CF(0, 5, -7)).Position
		local vel = (eye + look * 80 - from).Unit * (110 + 130 * mine.k)
		for i = 1, 9 do
			local t = i * 0.055
			local at = from + vel * t - V3(0, 8 * t * t, 0)
			if not beads[i] then beads[i] = Draw.stroke(at, at + V3(0, 0, 0.3), 0.3, LAMP, {}) end
			Draw.setStroke(beads[i], at, at + vel.Unit * 1.1, 0.16 + i * 0.03)
			beads[i].Transparency = if mine.k < 0.35 then 0.9 else 0.25 + i * 0.06
		end
	end)
	local flying = {}
	C:on("dr_bolt", function(d)
		local shaft = Draw.stroke(d.from, d.from + V3(0, 0, 8), 0.42, Color3.fromHex("#6b5138"), { mat = "Wood" })
		local head = Draw.stroke(d.from, d.from + V3(0, 0, 1), 0.8, IRON, { mat = "Metal", light = 10 })
		local f = { d = d }
		flying[d.i] = f
		C:fx("dust", CF(d.from), {})
		local over = false
		function f.stop()
			if over then return end
			over = true
			f.off()
			Draw.fade(shaft, 0.4)
			Draw.fade(head, 0.4)
		end
		C:keep(f.stop)
		f.off = C:frame(function(_, t)
			local k = math.max(0, t - d.t0)
			local at = d.from + d.v * k - V3(0, d.g * k * k / 2, 0)
			local dir = (d.v - V3(0, d.g * k, 0)).Unit
			Draw.setStroke(shaft, at - dir * 6, at, 0.42)
			Draw.setStroke(head, at, at + dir * 1.5, 0.8)
			if k > 2.6 then f.stop() end
		end)
	end)
	C:on("dr_bolt_end", function(d)
		local f = flying[d.i]
		if f then f.stop() end
		C:fx(if d.hit then "leafburst" else "dust", CF(d.at), { size = if d.hit then 2 else 1.6, color = if d.hit then color else nil })
		if d.hit then
			C:shake(0.3, 0.4)
			C:rumble(0.5, 0.7, 0.2)
			C:fx("ringPulse", CF(d.at), { color = color, size = 2.4 })
		else C:sound("hit_stone", d.at) end
	end)

	-- ───────── the plate over the wound ─────────
	local WOUND = V3(3.66, 12.9, -9.55)
	local open = nil
	local wp, wl = glow(V3(0, -400, 0), 20, 0)
	C:on("dr_plate", function(d)
		if d.gone then
			open = { actor = d.actor, till = math.huge, soft = true }
			local cf = bone(d.actor, "Wound", WOUND)
			C:sound("hit_stone", cf.Position, { pitch = 0.5 })
			C:fx("dust", CF(cf.Position), { size = 2 })
			for i = 1, 6 do -- it comes off in pieces, and they are heavy
				local p = C:part({ Size = V3(1.5 + i % 3 * 0.5, 0.35, 1.2 + i % 2 * 0.7), Color = Color3.fromHex("#4a453f"), Material = Enum.Material.Slate, CastShadow = true })
				local v, w, t0 = cf.RightVector * (5 + i) + V3(math.sin(i * 2) * 4, 5 + i % 3 * 3, math.cos(i * 2) * 4), V3(i, i * 0.7, 3), C:now()
				local floor = Draw.ground(cf.Position + V3(0, 1, 0), 0, 30).Y + 0.2
				local stop
				stop = C:frame(function(_, t)
					local k = t - t0
					local at = cf.Position + v * k - V3(0, 30 * k * k, 0)
					local down = at.Y <= floor
					p.CFrame = CF(at.X, math.max(at.Y, floor), at.Z) * (if down then CFrame.Angles(0, i, 0) else CFrame.Angles(w.X * k, w.Y * k, w.Z * k))
					if down then
						stop()
						C:fx("dust", p.CFrame, {})
						C:sound("hit_stone", at, { vol = 0.5, pitch = 0.8 + i * 0.06 })
					end
				end)
			end
			return
		end
		open = { actor = d.actor, till = C:now() + d.time }
	end)
	C:frame(function(_, t)
		if not open then return end
		if t > open.till or typeof(open.actor) ~= "Instance" or not open.actor.Parent then
			open = nil
			wl.Brightness = 0
			return
		end
		wp.CFrame = bone(open.actor, "Wound", WOUND) * CF(1.6, 0, 0)
		wl.Brightness = if open.soft then 0.9 + 0.5 * math.sin(t * 2) else 2.2 + 1.4 * math.sin(t * 9)
		if not open.soft and t - (open.s or 0) > 0.5 then
			open.s = t
			C:fx("sparkle", wp.CFrame, { color = "#ffe2a8", size = 1.4 })
		end
	end)

	-- ───────── on its back ─────────
	-- the handholds follow the real bones, so your hands are where the wing is
	local BONES = { { "WristL", V3(-2, 1.2, 0) }, { "ForeL", V3(-2, 1.4, 0) }, { "ArmL", V3(-1.5, 1.8, 1) }, { "Back", V3(-1, 0.3, 1.6) }, { "Back", V3(1.6, 0.2, -3) }, { "Wound", V3(0.6, 2.4, 1) } }
	local ride, buck, grabbed, gripUi, marks = nil, nil, nil, nil, {}
	local function holdCF(actor, i, rest) -- where hold i is; upright, looking along the neck
		local b = BONES[i]
		local base = actor.CFrame
		local at = if C:rig(actor) then (CF(bone(actor, b[1]).Position) * base.Rotation * CF(b[2])).Position else (base * CF(rest or V3(0, 17, 0))).Position
		return CF(at) * base.Rotation
	end
	C:on("dr_holds", function(d)
		for i = 1, #d.list do
			local p = Draw.stroke(Vector3.zero, V3(0, 0, 1), 0.22, LAMP, { trans = 0.3 })
			marks[i] = p
			C:keep(function() Draw.free(p) end)
		end
		local stop
		stop = C:frame(function(_, t)
			if not d.actor.Parent or not marks[1] then
				stop()
				return
			end
			for i, p in marks do
				local cf = holdCF(d.actor, i, d.list[i])
				local here = ride and ride.i or 0
				Draw.setStroke(p, (cf * CF(-0.8, 0, -0.6)).Position, (cf * CF(0.8, 0, -0.6)).Position, 0.2)
				p.Transparency = if i == here + 1 then 0.1 + 0.25 * math.sin(t * 6) elseif i <= here then 1 else 0.6
			end
		end)
	end)
	local function letgo()
		ride = nil
		if grabbed then grabbed() grabbed = nil end
		if gripUi then gripUi.destroy() gripUi = nil end
		C:hint(nil)
		C:hold(nil)
	end
	C:on("dr_ride_me", function(d)
		if not d.on then
			letgo()
			return
		end
		local new = not ride
		ride = { i = d.i, n = d.n, grip = d.grip, actor = d.actor, off = d.off, cf = ride and ride.cf, held = ride and ride.held }
		if not new then
			C:shake(0.12, 0.2)
			C:rumble(0.3, 0.3, 0.08)
			return
		end
		C:hold("rope_coil")
		gripUi = C:ui("pull", { label = "Your grip" })
		C:hint("Cast", "Next handhold")
		grabbed = C:grab({ "Cast", "Ward", "Dodge" }, function(action, down)
			if not ride then return end
			if action == "Ward" then
				ride.held = down
				C:send("grip", { on = down })
				if down then C:gesture("reach", 2) end
			elseif down and action == "Cast" then
				C:gesture("reach", 1.8)
				C:send("climb")
			elseif down and action == "Dodge" then C:send("letgo") end
		end)
	end)
	C:on("dr_ride", function(d) for _, r in d.list do if ride and r.who == me() then ride.grip = r.grip end end end)
	C:on("dr_buck", function(d)
		buck = d
		if not ride then return end
		C:hint("Ward", if d.last then "HOLD ON. It means this one" else "HOLD ON!")
		C:shake(0.1, d.t - C:now())
		C:rumble(0.25, 0.5, math.max(0.1, d.t - C:now()))
		C:after(math.max(0, d.t - C:now()), function()
			C:shake(0.7, d.len)
			C:rumble(1, 0.6, d.len * 0.8)
		end)
		C:after(math.max(0, d.t - C:now()) + d.len, function() if ride then C:hint("Cast", if ride.i >= ride.n then "Now! Strike!" else "Next handhold") end end)
	end)
	C:frame(function(dt, t)
		if not ride then return end
		local r = C:me()
		if gripUi then gripUi.set(ride.grip, 0, 0.3, buck ~= nil and t > buck.t - 1 and t < buck.t + buck.len) end
		if not r or typeof(ride.actor) ~= "Instance" or not ride.actor.Parent then return end
		local want = holdCF(ride.actor, ride.i, ride.off) * CF(0, 2.6, 0.8)
		if buck and t > buck.t and t < buck.t + buck.len then
			local k = math.sin((t - buck.t) / buck.len * math.pi)
			want *= CF(math.sin(t * 13) * 0.9 * k, math.abs(math.sin(t * 9)) * 1.6 * k, 0) * CFrame.Angles(math.sin(t * 9) * 0.16 * k, 0, math.sin(t * 11) * 0.2 * k)
		end
		ride.cf = if ride.cf then ride.cf:Lerp(want, 1 - math.exp(-dt * 9)) else r.CFrame:Lerp(want, 0.3)
		r.CFrame = ride.cf
	end)
	C:on("dr_strike_hit", function(d)
		local cf = bone(d.actor, "Wound", WOUND)
		C:fx("castHit", cf, { color = color, size = 2 + d.n })
		C:fx("ringPulse", cf, { color = color, size = d.n })
		C:shake(0.25 + 0.2 * d.n, 0.5)
		C:rumble(0.8, 0.8, 0.2)
	end)

	-- ───────── the camp, the quiet ─────────
	C:on("dr_remedy", function(d)
		C:fx(if d.id == "water" then "splash" elseif d.id == "root" then "leafburst" else "feathers", CF(d.at + V3(0, 2, 0)), {})
		if d.right then C:after(0.8, function() C:fx("levelup", CF(d.at + V3(0, 1, 0)), { color = color }) end) end
	end)
	C:on("dr_still", function(d) wl.Range, wl.Brightness = 20 + 22 * d.k, 1 + 2.5 * d.k end)
	C:on("dr_end", function(d)
		if d.step == "quiet" then
			for i, p in marks do
				Draw.fade(p, 1)
				marks[i] = nil
			end
			open = { actor = d.actor, till = math.huge, soft = true }
		elseif d.step == "taken" then
			local cf = bone(d.actor, "Wound", WOUND)
			C:fx("embers", CF(cf.Position), { color = color, time = 6, size = 3 })
			C:shake(0.3, 3)
			C:after(2.6, function() open = nil wl.Brightness = 0 end)
			C:after(3, function() C:shake(0.6, 0.8) C:rumble(0.9, 0, 0.5) end)
		else -- one strand, drawn out of it like thread, down to an open hand
			local parts = {}
			for i = 1, 18 do
				parts[i] = Draw.stroke(Vector3.zero, V3(0, 0, 1), 0.1, tint, { trans = 1 })
				C:keep(function() Draw.free(parts[i]) end)
			end
			local t0 = C:now()
			C:frame(function(_, t)
				local k = math.clamp((t - t0 - 1) / 4, 0, 1)
				local a = bone(d.actor, "Wound", WOUND).Position
				local r = C:me()
				local b = if r then (r.CFrame * CF(0.6, 0.2, -2.2)).Position else a - V3(0, 8, 0)
				local function at(x) return a:Lerp(b, x) + V3(math.sin(x * 9 + t * 1.3) * 0.7, -math.sin(x * math.pi) * 1.2 + math.sin(x * 7 - t) * 0.3, math.cos(x * 8 + t) * 0.6) * math.sin(x * math.pi) end
				for i, p in parts do
					local x0, x1 = (i - 1) / 18, i / 18
					if x0 < k then
						Draw.setStroke(p, at(x0), at(math.min(k, x1)), 0.12 + 0.05 * math.sin(t * 4 - i * 0.6))
						p.Transparency = 0.05
					end
				end
				wl.Brightness = 2 * (1 - k) + 0.8
			end)
			C:after(5, function() C:rumble(0, 0.3, 0.4) end)
		end
	end)
end
