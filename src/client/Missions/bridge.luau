--!nonstrict
-- Grumbold's bridge, the part you see and feel: mist at the far end and somebody in it, the snore that covers your steps, the whisker, the ropes, the bridge coming down. Owner: missions.
local Still = require("./_wood_still")
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local ROPE, HAIR = Color3.fromHex("#a98556"), Color3.fromHex("#93ad62")
return function(C)
	local Draw = C.Draw
	local dark = Still.gutter(C)
	local B, polite, watch = nil, nil, nil
	local over, side = Vector3.zAxis, Vector3.xAxis
	-- ── ropes: drawn here unless the map has its own ──
	local rails = {}
	local function dropRail(k)
		for _, p in rails[k] and rails[k].parts or {} do Draw.free(p) end
		rails[k] = nil
	end
	C:keep(function() for k in rails do dropRail(k) end end)
	C:on("br_begin", function(d)
		if B then return end
		B = d
		over = ((d.b - d.a) * FLAT).Unit
		side = V3(-over.Z, 0, over.X)
		if d.polite then
			polite = Still.hold(C, d.polite, { r = 1.4, h = 5.5, range = 130 })
			polite.a = d.polite
		end
		local map = workspace:FindFirstChild(C.area or "")
		local span = map and map:FindFirstChild("BridgeSpan", true)
		if not C.late and (not span or #span:GetDescendants() < 40) then
			for k, s in { -1, 1 } do
				local r = { parts = {}, side = s, slack = 0, goal = 0 }
				for i = 1, 14 do r.parts[i] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.3, ROPE, { mat = "Fabric" }) end
				rails[k] = r
			end
		end
	end)
	local swayT = 0
	C:frame(function(dt, t)
		if not B then return end
		for _, r in rails do
			r.slack += (r.goal - r.slack) * math.min(1, dt * 4)
			r.kick = math.max(0, (r.kick or 0) - dt * 1.4)
			local a, b = B.a + side * r.side * 4.6 + V3(0, 3.6, 0), B.b + side * r.side * 4.6 + V3(0, 3.6, 0)
			local function at(k)
				local wave = math.sin(t * 1.1 + k * 5 + r.side) * 0.12 + math.sin(k * 26 - t * 22) * r.kick * 0.9
				return a:Lerp(b, k) - V3(0, (14.4 + r.slack * 14) * k * (1 - k) + r.slack * 3.4 * (1 - k) ^ 6 - wave, 0)
			end
			for i, p in r.parts do Draw.setStroke(p, at((i - 1) / 14), at(i / 14), 0.3) end
		end
		-- far end: breath of the ravine. It thins when you look hard, like a word you nearly remember
		swayT += dt
		if swayT > 1.7 then
			swayT = 0
			local eye = C:eye()
			if (eye - B.b).Magnitude < 130 then
				C:fx("mist", CFrame.new(B.b + side * math.sin(t * 0.7) * 6 + V3(0, 1, 0)), { n = 2, size = 1.6 })
				C:fx("mist", CFrame.new((B.a + B.b) / 2 - V3(0, 16, 0)), { n = 2, size = 2.4 })
			end
		end
	end)
	C:on("br_cut", function(d)
		local s = (d.at - B.a):Dot(side)
		for k, r in rails do
			if r.side * s > 0 then r.goal, r.kick = 1, 1 end
		end
		C:fx("woodchips", CFrame.new(d.at + V3(0, 3.4, 0)), {})
		C:rumble(0.5, 0.3, 0.2)
	end)

	-- ── the polite one ──
	local thump = 0
	C:on("br_noticed", function() C:sound("amb_hush", nil, { vol = 0.35, fade = 0.4 }) end)
	C:on("br_watch", function(d)
		watch = C:now()
		C:after((d.time or 24) + 4, function() watch = nil end)
	end)
	C:frame(function(_, t)
		if not watch or not polite or not polite.a.Parent then return end
		local me = C:me()
		if not me then return end
		local near = math.clamp(1 - (polite.a.Position - me.Position).Magnitude / 70, 0, 1)
		if near > 0.05 and not polite.seen and t > thump then -- behind your back, and nearer: your heart says so
			thump = t + 1.05 - 0.6 * near
			C:sound("bench_thump", nil, { vol = 0.25 + 0.6 * near, pitch = 0.52 })
			C:rumble(0.15 + 0.4 * near, 0, 0.09)
		end
	end)
	C:on("br_passed", function()
		watch = nil
		C:hint(nil)
		dark.flash(0.8)
		C:shake(0.25, 0.9)
		C:rumble(0.5, 0.1, 0.6)
		local me = C:me()
		if me then C:fx("ghost", me.CFrame, { size = 1.5 }) end
	end)
	C:on("br_gone", function(d)
		watch = nil
		C:hint(nil)
		C:fx("mist", CFrame.new(d.at), { size = 1.4 })
		C:fx("ghost", CFrame.new(d.at + V3(0, 3, 0)), {})
	end)

	-- ── the nap ──
	local snore, ear, last = nil, nil, -1
	C:on("br_snore", function(d) snore = d last = -1 end)
	C:frame(function(_, t)
		if not snore then return end
		if not snore.actor or not snore.actor.Parent or snore.actor:GetAttribute("Anim") ~= "sleep" and snore.actor:GetAttribute("Anim") ~= "sniff" then return end
		local x = (t - snore.t0) / snore.period
		local n = math.floor(x * 2)
		if n ~= last and x > 0 then
			last = n
			local at = snore.actor.Position + V3(0, 9, 0)
			local eye = C:eye()
			local d = (eye - at).Magnitude
			if n % 2 == 0 then -- in: the whole bank leans towards him
				C:sound("troll_voice", at, { pitch = 0.45, vol = 0.9, rolloff = 90 })
				if d < 45 then C:shake(0.05, 1.6) C:rumble(0.18, 0, 1.4) end
			else -- out: moss and dust
				C:sound("forge_inhale", at, { pitch = 0.6, vol = 0.5, rolloff = 70 })
				C:fx("dust", CFrame.new(at), { size = 0.8 })
			end
		end
	end)
	C:on("br_ear", function(d)
		if d.off then
			if ear then ear.destroy() ear = nil end
			return
		end
		if not ear then ear = C:ui("hush", { label = "How loud we are, and how loud he is" }) end
		if snore then ear.set(d.noise, d.limit, math.sin((C:now() - snore.t0) / snore.period * 2 * math.pi)) end
		if d.noise > d.limit and os.clock() - (C.joltT or -9) > 0.6 then
			C.joltT = os.clock()
			ear.jolt()
			C:rumble(0.25, 0.1, 0.1)
		end
		local mood = if d.wake > 0.7 then 3 elseif d.wake > 0.35 then 2 else 1
		if mood ~= C.wakeMood then
			C.wakeMood = mood
			ear.label(({ "How loud we are, and how loud he is", "He's stirring. His nose has woken up first", "One eye is thinking about it. STOP" })[mood])
		end
	end)
	C:on("br_clink", function(d)
		C:fx("sparkle", CFrame.new(d.at + V3(0, 0.5, 0)), { n = 5 })
		C:shake(0.08, 0.2)
	end)
	-- the whisker: a line under strain. Let go inside the window
	local ui, grab, win, hair = nil, nil, { lo = 0.62, hi = 0.86 }, nil
	local pulling = 0
	local function letgo()
		if grab then grab() grab = nil end
		if ui then ui.destroy() ui = nil end
		if hair then Draw.free(hair) hair = nil end
		C:hint(nil)
		C:hold(nil)
	end
	C:keep(letgo)
	C:on("br_pull", function(d)
		if d.on == false then
			letgo()
			return
		elseif d.on then
			letgo()
			win.lo, win.hi, pulling = d.lo, d.hi, 0
			C:hold("none")
			C:gesture("reach", 1)
			ui = C:ui("pull", { label = "Lean on it. Let go inside the green, while he snores" })
			C:hint("Cast", "Hold to pull, let go to pluck")
			hair = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.12, HAIR, { mat = "Fabric" })
			grab = C:grab({ "Cast", "Dodge" }, function(action, down)
				if action == "Dodge" then
					if down then C:send("letgo") end
				else C:send("strain", { on = down }) end
			end)
		end
		if d.k then pulling = d.k end
	end)
	C:frame(function(dt, t)
		if not ui then return end
		ui.set(pulling, win.lo, win.hi, pulling > win.hi)
		if pulling > 0.1 then
			C:rumble(0.1 + 0.5 * pulling, 0.3 * pulling, 0.05)
			if pulling > win.hi then C:shake(0.1, 0.1) end
		end
		if hair and snore and snore.actor then -- from his cheek to your hand, taut as you lean
			local eye, look = C:eye()
			local rig = C:rig(snore.actor)
			local from = rig and (rig:boneCF("WhiskR") or rig:boneCF("Head"))
			local a = if from then from.Position else snore.actor.Position + V3(0, 9, 0)
			local b = eye + look * (2.2 - pulling * 0.7) - V3(0, 0.9, 0)
			local jit = V3(math.sin(t * 47), math.cos(t * 53), 0) * 0.04 * pulling
			Draw.setStroke(hair, a, b + jit, 0.13 - 0.05 * pulling)
		end
	end)
	C:on("br_plucked", function(d)
		C:shake(0.12, 0.25)
		C:rumble(0.7, 0.5, 0.12)
		local eye, look = C:eye()
		if d.by == game:GetService("Players").LocalPlayer.UserId then C:fx("sparkle", CFrame.new(eye + look * 2.5), { color = "#93ad62" }) end
	end)

	-- ── the bridge comes down ──
	C:on("br_drop", function(d)
		for _, r in rails do r.goal, r.kick = 1, 1 end
		local span = C:turnGroup("BridgeSpan")
		local h = CFrame.new(d.hinge)
		local th, om, hit = 0, 0.15, 0
		local stop
		stop = C:frame(function(dt, t)
			if t < d.t then return end
			for _ = 1, 4 do -- a gate falling from its hinge, then one slap against the far wall
				om += 1.7 * math.cos(th) * dt / 4
				th += om * dt / 4
				if th > d.angle then
					th = d.angle
					if om > 0.2 then
						hit += 1
						if hit == 1 then
							C:shake(0.7, 0.9)
							C:rumble(1, 0.6, 0.4)
							C:sound("tree_crash", d.hinge - V3(0, 40, 0), { vol = 1 })
							C:fx("dust", CFrame.new(d.hinge - V3(0, 40, 0)), { size = 4 })
						end
						om = -om * 0.12
					else om = 0 end
				end
			end
			if span then span.set(h * CFrame.fromAxisAngle(d.axis, th) * h:Inverse()) end
			if hit >= 1 and om == 0 then
				for k in rails do dropRail(k) end
				stop()
			end
		end)
	end)
	C:on("br_splash", function(d)
		for i = 1, 5 do C:after(i * 0.08, function() C:fx("splash", CFrame.new(d.at + V3(math.sin(i * 2) * 5, 0, math.cos(i * 2) * 5)), { size = 3 }) end) end
		C:fx("mist", CFrame.new(d.at + V3(0, 6, 0)), { size = 4 })
	end)
	C:on("br_line", function(d) -- the rope goes down to him, and it goes taut
		local parts, k = {}, 0
		for i = 1, 8 do parts[i] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.3, ROPE, { mat = "Fabric" }) end
		C:keep(function() for _, p in parts do Draw.free(p) end end)
		C:frame(function(dt)
			k = math.min(1, k + dt * 0.8)
			for i, p in parts do
				local a, b = d.a:Lerp(d.b, (i - 1) / 8 * k), d.a:Lerp(d.b, i / 8 * k)
				Draw.setStroke(p, a + side * math.sin(i) * 0.5 * (1 - k), b + side * math.sin(i + 1) * 0.5 * (1 - k), 0.3)
			end
		end)
	end)
end
