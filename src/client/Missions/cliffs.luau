--!nonstrict
-- The storm cliff as you see and feel it: the ember in your hands, the wind you can see coming, the lamps that go out below you, and the first morning there ever was. Owner: missions (cliffs).
local Still = require("./_wood_still")
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local WIND, FIRE, GOLD = Color3.fromHex("#c9d6e2"), Color3.fromHex("#ff8a3c"), Color3.fromHex("#ffd27a")
local Players = game:GetService("Players")
return function(C)
	local Draw = C.Draw
	local T = C.Ui and C.Ui.Theme
	local dark = Still.gutter(C)
	local meP = Players.LocalPlayer
	local rng = Random.new()
	-- ── the ember in somebody's hands ──
	local ember, by, cup, squeeze = nil, 0, false, 0
	local light = C:part({ Name = "EmberLight", Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = CFrame.new(0, -500, 0) })
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = FIRE, 22, 0, true
	glow.Parent = light
	local driven = {}
	local function place()
		if by == meP.UserId then
			local eye, look = C:eye()
			local side = look:Cross(Vector3.yAxis)
			local fwd = if side.Magnitude > 0.05 then Vector3.yAxis:Cross(side.Unit) else Vector3.zAxis
			-- low in the picture; closing your hands brings it to your chest
			local p = eye + look * (2.3 - 0.35 * squeeze) - V3(0, 1.45 + 0.1 * squeeze, 0) + V3(0, math.sin(C:now() * 1.7) * 0.02, 0)
			return CFrame.lookAt(p, p + fwd)
		elseif by ~= 0 then
			for _, p in Players:GetPlayers() do
				local r = p.UserId == by and p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r then return r.CFrame * CFrame.new(0, 0, -1.4) end
			end
		end
		return nil
	end
	C:on("cl_ember", function(d)
		ember, by = d.actor, d.by
		if ember and not driven[ember] then
			driven[ember] = true
			C:drive(ember, function() return place() end)
		end
	end)
	-- ── your hands: closed or open ──
	local grab, air, exposure, ring = nil, 1, 0, nil
	local function closeRing()
		if ring then ring.f:Destroy() ring = nil end
	end
	local function openRing()
		if ring or not T then return end
		local f = T.box(C.Ui.stage(), UDim.new(0.5, 0), UDim.new(1, -210), 420, 92, { anchor = { 0.5, 1 }, name = "Hands" })
		local wood = T.wood(f, 0, 0, 420, 92, { tone = "walnut", seed = 8, corner = 12 })
		local word = T.text(wood, "", 20, 4, 380, 36, { font = T.F.body, size = 28, color = T.C.paperLight, align = "c", v = "m", scaled = true, z = 6 })
		local set = T.meter(f, 30, 46, 360, 32, { color = T.C.lantern, z = 6 })
		ring = { f = f, word = word, set = set }
	end
	local function letgo()
		if grab then grab() grab = nil end
		cup = false
		closeRing()
		C:hint(nil)
		C:hold(nil)
	end
	C:keep(letgo)
	C:on("cl_carry", function(d)
		letgo()
		if not d.on then return end
		C:hold("none")
		C:gesture("reach", 0.8)
		C:rumble(0.3, 0.1, 0.3)
		openRing()
		C:hint("Cast", "Hold to close your hands")
		grab = C:grab({ "Cast", "Ward" }, function(action, down) -- either trigger: whichever hand you think with
			if action == "Cast" or action == "Ward" then
				cup = down
				C:send("cup", { on = down })
				C:rumble(if down then 0.18 else 0.05, 0.1, 0.06)
				if not down then C:hint(nil) end
			end
		end)
	end)
	C:on("cl_hands", function(d) air, exposure = d.air, d.e end)

	-- ── wind you can see ──
	local gust, streaks, claw, clawAt = nil, {}, nil, nil
	for i = 1, 16 do streaks[i] = { p = Draw.stroke(V3(0, -500, 0), V3(1, -500, 0), 0.05, WIND, { trans = 1 }), k = i / 16, o = V3(rng:NextNumber(-13, 13), rng:NextNumber(-4, 6), rng:NextNumber(-13, 13)) } end
	C:keep(function() for _, s in streaks do Draw.free(s.p) end end)
	local function dropClaw()
		if claw then claw:Destroy() end
		claw = nil
	end
	C:keep(dropClaw)
	C:on("cl_gust", function(d)
		gust = if d.t then d else nil
		if gust and C:now() < gust.t then
			C:rumble(0.06, 0.18, math.max(0.1, gust.t - C:now()))
			C:after(math.max(0, gust.t - C:now()), function()
				C:shake(0.22 * d.k, d.time)
				C:sound("wind_gust", nil, { vol = 0.8, pitch = 0.8 })
			end)
		end
	end)
	local function from(dir) -- where it comes from, seen from the middle of the picture: 0 ahead, + to the right
		local _, look = C:eye()
		local l, w = look * FLAT, -dir * FLAT
		if l.Magnitude < 0.05 then return 0 end
		return math.atan2(l.X * w.Z - l.Z * w.X, l:Dot(w))
	end
	local heat = 0
	C:frame(function(dt, t)
		squeeze += ((if cup then 1 else 0) - squeeze) * math.min(1, dt * 9)
		if ember and ember.Parent then
			local cf = place() or ember.CFrame
			heat += ((ember:GetAttribute("Heat") or 0) - heat) * math.min(1, dt * 5)
			light.CFrame = cf + V3(0, 0.9, 0)
			glow.Brightness = (0.4 + 2.2 * heat) * (1 - 0.6 * squeeze) * (0.9 + 0.1 * math.sin(t * 13) * math.sin(t * 7.3))
			glow.Range = 10 + 16 * heat
		else glow.Brightness = 0 end
		local eye = C:eye()
		local warn = gust and t < gust.t and gust.t - t < 2.4
		local on = gust and t >= gust.t and t < gust.t + gust.time
		for _, s in streaks do
			if (warn or on) and gust then
				local v = if on then 1 else 0.35
				s.k += dt * (if on then 2.4 else 0.9)
				if s.k > 1 then
					s.k -= 1
					s.o = V3(rng:NextNumber(-13, 13), rng:NextNumber(-4, 6), rng:NextNumber(-13, 13))
				end
				local a = eye + s.o + gust.dir * (s.k * 36 - 18)
				Draw.setStroke(s.p, a, a + gust.dir * (2.5 + 6 * v) + V3(0, math.sin(s.k * 9) * 0.3, 0), 0.05)
				s.p.Transparency = 1 - 0.5 * v * math.sin(s.k * math.pi)
			else s.p.Transparency = 1 end
		end
		-- the claw at the edge of the page: that's where it's coming from
		local want = if (warn or on) and grab and gust then math.floor(from(gust.dir) / 0.12 + 0.5) else nil
		if want ~= clawAt then
			clawAt = want
			dropClaw()
			if want and C.Ui then claw = C.Ui.claw(want * 0.12, if on then nil else WIND) end
		end
		if ring then
			ring.set(math.clamp(air, 0, 1), true, if air < 0.25 then T.C.bad else T.C.lantern)
			local word
			if on and exposure > 0.45 then word = "Turn your back to it!" elseif on then word = "That's it. Hold it there"
			elseif cup and air < 0.3 then word = "It can't breathe. Open your hands"
			elseif warn then word = "Wind coming. Back to it, hands closed"
			elseif cup then word = "Hands closed. It's using up its air"
			else word = "Hands open. It's breathing" end
			if ring.word.Text ~= word then ring.word.Text = word end
			if on and exposure > 0.3 then C:rumble(0.15 + 0.5 * exposure, 0.35 * exposure, 0.05) end
		end
	end)

	-- ── alcoves, lamps, footsteps ──
	C:on("cl_shelter", function(d)
		C:sound("ember_loop", d.at, { vol = 0.7 })
		C:fx("embers", CFrame.new(d.at + V3(0, 3, 0)), { small = true })
	end)
	C:on("cl_dark", function(d) -- a lamp goes out: the real one, on this screen, for the rest of the night
		local map = workspace:FindFirstChild(C.area or "")
		for _, l in map and map:GetDescendants() or {} do
			if l:IsA("Light") and l.Parent and l.Parent:IsA("BasePart") and (l.Parent.Position - d.at).Magnitude < 16 then l.Enabled = false end
		end
		C:sound("match_light", d.at, { pitch = 0.6 })
		C:fx("smoke", CFrame.new(d.at + V3(0, 8, 0)), { small = true })
		if d.me then
			dark.flash(1.3)
			C:shake(0.3, 0.7)
			C:rumble(0.7, 0.2, 0.6)
		end
	end)
	C:on("cl_steps", function(d)
		C:rumble(0.08 + 0.35 * d.k, 0, 0.08)
		C:shake(0.03 + 0.07 * d.k, 0.12)
	end)

	-- ── the nest ──
	C:on("cl_nest", function(d)
		C:every(1.4, function() C:fx("embers", CFrame.new(d.at + V3(0, 1.5, 0)), { small = true }) end)
	end)
	C:on("cl_broken", function(d)
		C:shake(0.5, 0.5)
		C:rumble(0.9, 0.7, 0.3)
		C:fx("soot", CFrame.new(d.at + V3(0, 1.5, 0)), { size = 1.6 })
		C:after(1, function() C:sound("thunder", nil, { vol = 0.9 }) end)
	end)
	C:on("cl_reborn", function(d)
		C:after(math.max(0, d.t - C:now()), function() -- the silence before it belongs to the bird
			C:shake(0.8, 1.6)
			C:rumble(1, 0.8, 0.9)
			C:fx("fire", CFrame.new(d.at + V3(0, 1, 0)), { size = 3, time = 1.6 })
			C:fx("embers", CFrame.new(d.at + V3(0, 3, 0)), { size = 3 })
			C:fx("feathers", CFrame.new(d.at + V3(0, 5, 0)), { size = 2, color = "#ff8a3c" })
			local sun = C:part({ Name = "Sun", Size = V3(0.2, 0.2, 0.2), Transparency = 1, Position = d.at + V3(0, 7, 0) })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = GOLD, 60, 9
			l.Parent = sun
			local t = 0
			C:frame(function(dt)
				t += dt
				l.Brightness = 1.2 + 8 * math.exp(-t * 0.8)
			end)
		end)
	end)
end
