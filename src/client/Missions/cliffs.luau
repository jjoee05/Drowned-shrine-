--!nonstrict
-- The Last Ember, the part you see and feel. Owner: night. Rules and truth: server/Missions/cliffs. Aiming, pressing and carrying: Missions/_point.
--   a flame that is as big as what is left of it, and lights your way · beacons that catch with a whump, one above the other, till there is a line of them down the cliff · wind you can see coming, and where from
local Point = require("./_point")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local WIND, FIRE, GOLD = Color3.fromHex("#c9d6e2"), Color3.fromHex("#ff8a3c"), Color3.fromHex("#ffd27a")
return function(C)
	local Draw = C.Draw
	local rng = Random.new()
	local ember, fires, spark = nil, {}, nil
	local gust, broken = nil, 0
	local seq = 5e5
	local P
	P = Point(C, { reach = 30, wide = 6, hang = 4.2, low = -0.9, pick = function(t)
		if t.kind == "fire" or t.kind == "nest" then
			if #P.held == 0 then return false end
			return if t.kind == "nest" then 3 elseif t.mem.lit and not spark then false else 2.5
		end
		return 2.2
	end, nothing = function(eye, look)
		seq += 1
		local tip = P.tip()
		local p = P.wand()
		C:gesture("cast", 1.3)
		C:sound("cast", nil, { pitch = 1.05, vol = 0.6 })
		C:fx("cast", CFrame.lookAt(tip, tip + look), { color = p.color, power = 0.15 })
		C:send("pt", { seq = seq })
		if gust and not gust.hit and Vector3.new(look.X, 0, look.Z).Unit:Dot(-gust.dir) > 0.5 then -- it breaks, there, on the same frame
			broken = 1
			C:shake(0.14, 0.25)
			C:rumble(0.5, 0.5, 0.12)
			C:sound("ward_hit", eye - gust.dir * 6, { pitch = 0.9 })
			C:fx("castHit", CFrame.lookAt(eye - gust.dir * 6, eye), { color = p.color, power = 0.5 })
		end
	end, feel = function(t, own, color, at)
		if t and (t.kind == "fire" or t.kind == "nest") then
			C:fx("castHit", CF(at), { color = "#ff8a3c", power = 0.6 })
			if own then C:rumble(0.5, 0.3, 0.15) end
		end
	end })
	P.lifted = function(id, own)
		if id == "ember" and own then
			C:hint(nil)
			C:sound("ember_loop", nil, { vol = 0.4 })
		end
	end
	-- ── the ember ──
	local lamp = C:part({ Name = "EmberLight", Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = CF(0, -500, 0) })
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows = FIRE, 22, 0, not C.small
	glow.Parent = lamp
	C:on("cl_ember", function(d)
		ember = d.actor
		if not C.late then C:after(1.5, function() if #P.held == 0 then C:hint("Cast", "Point at the ember. Pick it up") C.taught = false end end) end
	end)
	local heat, emberT, beat = 0.6, 0, 0
	C:frame(function(dt, t)
		if not ember or not ember.Parent then
			glow.Brightness = math.max(0, glow.Brightness - dt * 3)
			return
		end
		local a = P.things.ember
		local at = a and a.cf and a.cf.Position or ember.Position
		heat += ((ember:GetAttribute("Heat") or 0) - heat) * math.min(1, dt * 4)
		local fl = 0.88 + 0.12 * math.sin(t * 13) * math.sin(t * 7.3)
		local k = if spark then 0.12 + 0.1 * math.max(0, math.sin(t * 9)) else heat
		lamp.CFrame = CF(at + V3(0, 0.9, 0))
		glow.Brightness, glow.Range = (0.35 + 2.7 * k) * fl, 8 + 22 * k
		if t > emberT then
			emberT = t + 0.5 - 0.3 * k
			C:fx("embers", CF(at + V3(0, 0.6, 0)), { small = true, size = 0.3 + 0.5 * k, time = 0.3 })
		end
		if spark and t > beat then
			beat = t + 0.5
			C:sound("bench_thump", nil, { vol = 0.6, pitch = 0.6 })
			C:rumble(0.35, 0, 0.09)
		end
	end)
	C:on("cl_spark", function(d)
		spark = if d.on then true else nil
		if d.on then
			C:hint("Cast", "Back to a fire. Quick!")
			C:shake(0.15, 0.3)
		else C:hint(nil) end
	end)
	-- ── beacons ──
	local function fire(i, at)
		local f = fires[i]
		if f and f.lit then return end
		f = f or {}
		f.at, f.lit, f.seed, f.k = at, true, i * 1.9, 0
		f.lp = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = CF(at + V3(0, 2.4, 0)) })
		f.l = Instance.new("PointLight")
		f.l.Color, f.l.Range, f.l.Brightness, f.l.Shadows = FIRE, 34, 0, false
		f.l.Parent = f.lp
		fires[i] = f
	end
	C:on("cl_beacons", function(d)
		for i, f in d.list do
			for _, q in P.targets do if q.kind == "fire" and q.at == f.at then q.mem.lit = f.lit end end
			if f.lit then fire(i, f.at) end
		end
	end)
	P.listed = function() for _, q in P.targets do if q.kind == "fire" then for _, f in fires do if f.lit and f.at == q.at then q.mem.lit = true end end end end end
	C:on("cl_lit", function(d)
		fire(d.i, d.at)
		P.bolt("#ff8a3c", d.from, d.at + V3(0, 1, 0), function()
			fires[d.i].flare = 1
			C:fx("fire", CF(d.at + V3(0, 0.6, 0)), { size = 2.6, time = 1.4 })
			C:fx("embers", CF(d.at + V3(0, 2, 0)), { size = 2 })
			C:sound("forge_bloom", d.at, { vol = 0.9 })
			C:shake(0.2, 0.4)
			C:rumble(0.6, 0.4, 0.25)
		end)
	end)
	C:frame(function(dt, t)
		local eye = C:eye()
		for _, f in fires do
			if f.l then
				f.k = math.min(1, f.k + dt * 1.6)
				f.flare = math.max(0, (f.flare or 0) - dt * 0.8)
				f.l.Brightness = (2.4 + 4 * f.flare) * f.k * (0.85 + 0.15 * math.sin(t * 11 + f.seed) * math.sin(t * 6.1 + f.seed))
				if t > (f.puff or 0) then
					local far = (eye - f.at).Magnitude
					f.puff = t + (if far > 90 then 1.6 else 0.7)
					C:fx("fire", CF(f.at + V3(0, 0.7, 0)), { size = if far > 90 then 2.6 else 1.6, time = if far > 90 then 1.7 else 0.8 })
				end
			end
		end
	end)
	-- ── wind you can see ──
	local streaks = {}
	for i = 1, if C.small then 12 else 22 do streaks[i] = { p = Draw.stroke(V3(0, -500, 0), V3(1, -500, 0), 0.05, WIND, { trans = 1 }), k = i / 22, o = V3(rng:NextNumber(-13, 13), rng:NextNumber(-4, 6), rng:NextNumber(-13, 13)) } end
	C:keep(function() for _, s in streaks do Draw.free(s.p) end end)
	C:on("cl_gust", function(d)
		gust = { t = d.t, time = d.time, dir = d.dir, k = d.k }
		broken = 0
		local left = math.max(0.1, d.t - C:now())
		C:rumble(0.08, 0.22, left)
		if (C.gusts or 0) < 3 then
			C.gusts = (C.gusts or 0) + 1
			C:hint("Cast", "Turn into the wind. Press")
			C:after(left, function() if not spark then C:hint(nil) end end)
		end
	end)
	C:on("cl_broke", function(d) if d.left <= 0 then broken = 1 end end)
	C:on("cl_hit", function(d)
		if gust then gust.hit = true end
		C:shake(0.45 * math.min(1, d.k), 0.8)
		C:rumble(0.8, 0.5, 0.4)
		C:sound("wind_gust", nil, { vol = 1, pitch = 0.85 })
		if ember then C:fx("smoke", CF(ember.Position + V3(0, 1, 0)), { small = true }) end
	end)
	C:frame(function(dt, t)
		local eye = C:eye()
		if gust and t > gust.t + gust.time then gust = nil end
		local on = gust ~= nil and t >= gust.t
		broken = math.max(0, broken - dt * 0.35)
		for i, s in streaks do
			if gust then
				local v = if on then 1 else 0.45
				s.k += dt * (if on then 2.4 else 1.1)
				if s.k > 1 then
					s.k -= 1
					s.o = V3(rng:NextNumber(-11, 11), rng:NextNumber(-4, 6), rng:NextNumber(-11, 11))
				end
				-- it comes from there: before it hits, the streaks gather where it will come from
				local a = eye + s.o * (if on then 1 else 0.55) + gust.dir * (if on then s.k * 36 - 18 else s.k * 14 - 24)
				local bend = Vector3.zero
				if broken > 0 then -- round you, like water round a post
					local side = gust.dir:Cross(Vector3.yAxis) * (if i % 2 == 0 then 1 else -1)
					bend = side * 9 * broken * s.k
				end
				Draw.setStroke(s.p, a + bend * 0.6, a + gust.dir * (2.5 + 6 * v) + bend + V3(0, math.sin(s.k * 9) * 0.3, 0), 0.05 + 0.03 * v)
				s.p.Transparency = 1 - 0.6 * v * math.sin(s.k * math.pi) * (1 - 0.6 * broken)
			else s.p.Transparency = 1 end
		end
	end)
	-- ── the nest ──
	C:on("cl_reborn", function(d)
		C:after(math.max(0, d.t - C:now()), function() -- the silence before it belongs to the bird
			C:shake(0.8, 1.6)
			C:rumble(1, 0.8, 0.9)
			C:fx("fire", CF(d.at + V3(0, 1, 0)), { size = 3, time = 1.6 })
			C:fx("embers", CF(d.at + V3(0, 3, 0)), { size = 3 })
			C:fx("feathers", CF(d.at + V3(0, 5, 0)), { size = 2, color = "#ff8a3c" })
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
	C:on("cl_all", function() -- and all the way down the cliff they answer
		for i = #fires, 1, -1 do
			C:after((#fires - i) * 0.28, function()
				local f = fires[i]
				if not f or not f.at then return end
				f.flare = 1.5
				C:fx("fire", CF(f.at + V3(0, 1, 0)), { size = 4, time = 1.6 })
				C:sound("forge_bloom", f.at, { pitch = 0.8 + i * 0.06 })
			end)
		end
	end)
end
