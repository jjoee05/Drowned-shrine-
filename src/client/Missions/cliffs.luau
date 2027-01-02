--!nonstrict
-- The Last Ember, the part you see and feel. Owner: night. Rules and truth: server/Missions/cliffs. Aiming, pressing and carrying: Missions/_point.
--   a flame that is as big as what is left of it, and lights your way · beacons that catch with a whump, one above the other, till there is a line of them down the cliff · wind you can see coming, and where from
local Point = require("./_point")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Ride = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").night_ember)
local Moon = require("./_moon")
local function sib(name)
	local ok, m = pcall(require, "../" .. name)
	return ok and type(m) == "table" and m or nil
end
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
	-- ── the sea: it leans up the stones and is pulled back; seen from the beach, the climb and the fall ──
	local surf = nil
	C:frame(function(_, t)
		if not surf then
			local map = workspace:FindFirstChild("Area_cliffs", true)
			local g = map and map:FindFirstChild("Surf", true)
			if not g then return end
			surf = {}
			for _, p in g:GetDescendants() do if p:IsA("BasePart") then surf[p] = p.CFrame end end
		end
		local y, z = math.sin(t * 0.62) * 0.2, math.sin(t * 0.62 - 1.1) * 1.9 + math.sin(t * 0.23) * 0.8
		for p, cf in surf do if p.Parent then p.CFrame = cf + V3(math.sin(t * 0.17) * 1.2, y, z) else surf = nil break end end
	end)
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
	-- the first time up: a ring round what is meant. The ember; then the next cold beacon; then the nest
	C:frame(function()
		if C.marked == nil then
			local log = ((require("../ClientState").data.flags or {}).missions or {}).cliffs
			C.marked = C.Ui and C.Ui.mark and not C.late and not (log and (log.n or 0) > 0) and C.Ui.mark(2.2) or false
			if C.marked then C:keep(C.marked.destroy) end
		end
		if not C.marked then return end
		if C.nested then
			C.marked.destroy()
			C.marked = false
			return
		end
		local eye, at, low = C:eye(), nil, 1e9
		if #P.held == 0 then
			if ember and ember.Parent then at = ember.Position + V3(0, 0.9, 0) end
		else
			local top = nil
			for _, q in P.targets do
				if q.kind == "fire" and (not q.mem.lit or spark) then
					local p = P.at(q)
					local d = if spark then (p - eye).Magnitude else p.Y
					if d < low then low, at = d, p end
				elseif q.kind == "nest" then top = P.at(q) end
			end
			at = at or top
			if at and not C.lightTold and not spark and (at - eye).Magnitude < 27 then
				C.lightTold = true
				C:hint("Cast", "Point at the cold beacon. Light it")
				C:after(4, function() C:hint(nil) end)
			end
		end
		C.marked.at(at)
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
	for i = 1, if C.small then 12 else 22 do streaks[i] = { p = Draw.wisp(WIND, 0.1 + 0.2 * rng:NextNumber()), k = i / 22, o = V3(rng:NextNumber(-13, 13), rng:NextNumber(-4, 6), rng:NextNumber(-13, 13)) } end
	C:keep(function() for _, s in streaks do s.p.free() end end)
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
				s.p.set(a + bend * 0.6, a + gust.dir * (4 + 9 * v) + bend + V3(0, math.sin(s.k * 9) * 0.5, 0), 0.28 * math.sin(t * 2.3 + i * 1.7), (0.5 + 0.5 * v) * math.sin(s.k * math.pi) * (1 - 0.6 * broken))
			else s.p.set(V3(), V3(0, 0, 1), 0, 0) end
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
	-- ───────── a new fire breathes out, and up you go ─────────
	local BEFORE = Enum.RenderPriority.Camera.Value - 1
	local ups = 0
	C:on("cl_up", function(d)
		local flat = (d.to - d.from) * FLAT
		if (ups or 0) == 0 or d.by == C.uid then
			for j = 0, if C.small then 3 else 7 do
				C:after(j * 0.09, function() C:fx(if j % 2 == 0 then "fire" else "embers", CF(d.from + V3(math.sin(j * 2.1), 1 + j * 2.4, 1 + math.cos(j * 2.1))), { size = 2.4, time = 0.7 }) end)
			end
			C:sound("cast_fire", d.from, { pitch = 0.6, vol = 1 })
		end
		if d.by ~= C.uid then return end
		ups += 1
		C:rumble(1, 0.7, 0.5)
		C:shake(0.45, 0.8)
		C:sound("whoosh", nil, { pitch = 0.55, vol = 1 })
		local name = "EmberUp"
		local high = math.max(d.to.Y, d.from.Y) + 9
		RunService:BindToRenderStep(name, BEFORE, function()
			local me = C:me()
			local k = math.clamp((C:now() - d.t0) / d.time, 0, 1)
			if not me then return end
			-- straight up out of the smoke, over the edge, and down on your feet
			local rise = 1 - (1 - math.min(1, k / 0.72)) ^ 2.2
			local y = if k < 0.72 then d.from.Y + (high - d.from.Y) * rise else high + (d.to.Y - high) * ((k - 0.72) / 0.28) ^ 2
			local side = math.clamp((k - 0.3) / 0.7, 0, 1)
			side = side * side * (3 - 2 * side)
			local at = d.from + flat * side + V3(0, 0, 6 * math.sin(math.pi * math.min(1, k * 1.15)))
			me.CFrame = CF(at.X, y + 3, at.Z) * me.CFrame.Rotation
			if k >= 1 then
				RunService:UnbindFromRenderStep(name)
				C:shake(0.25, 0.25)
				C:rumble(0.5, 0.2, 0.15)
				C:fx("dust", CF(d.to), { size = 1.5 })
			end
		end)
	end)
	C:keep(function() RunService:UnbindFromRenderStep("EmberUp") end)
	-- ───────── the storm, the fall, and what comes after you ─────────
	local Camera, Atmosphere = sib("Camera") or {}, sib("Atmosphere")
	local fall, bird, moon = nil, nil, Moon(C)
	-- the sky, and her road over the sea to wherever you stand
	local above = require("./_nightsky")(C, { moon = V3(0.3, 0.3, 1), size = 21, clouds = 6, tint = "#4c5d85", lit = "#cdd8ee" })
	local shine, shore = require("./_moonwater")(C), nil
	C:frame(function(_, t)
		above.show(fall == nil)
		if not shore then
			local map = workspace:FindFirstChild("Area_cliffs", true)
			local mk = map and map:FindFirstChild("Markers")
			local a = mk and mk:FindFirstChild("Arrive1")
			if not a then return end
			shore = a.Position * V3(1, 0, 1) + V3(0, 0.9, 19) -- the edge of the water; its swells stand that high
		end
		shine(t, fall == nil, above.dir, shore.Y, function(at) return at.Z > shore.Z end, true)
	end)
	local handle, release, eyeCF, eyeFov = nil, nil, CF(), 84
	local flash = Instance.new("ColorCorrectionEffect")
	flash.Name, flash.Parent = "EmberDawn", game:GetService("Lighting")
	C:keep(flash)
	local white = 0
	C:on("cl_storm", function(d)
		C.nested = true
		C:hint(nil)
		gust = { t = d.t, time = 1.2, dir = d.dir, k = 3 }
		broken = 0
		local left = math.max(0.1, d.t - C:now())
		C:shake(0.3, left)
		C:rumble(0.3, 0.6, left)
		C:hint("Cast", "Turn into the wind!")
		C:after(left, function()
			C:hint(nil)
			C:shake(1, 1.2)
			C:rumble(1, 1, 0.8)
			C:sound("wind_gust", nil, { vol = 1, pitch = 0.6 })
			C:sound("whoosh", nil, { vol = 1, pitch = 0.4 })
		end)
	end)
	local S, SEATS = Ride.SIZE, { V3(0, 2.28, 0.55), V3(-0.3, 2.2, 1.15), V3(0.3, 2.2, 1.15), V3(0, 2.15, 1.75) }
	local mine, passed, windT, cryT = 1, {}, 0, 0
	local function seat(i, cf) return cf * CF((SEATS[i] or SEATS[1]) * S) end
	local function finish()
		RunService:UnbindFromRenderStep("EmberFall")
		if release then release() release = nil end
		if handle then handle.stop() handle = nil end
		if fall then moon.off() end
		fall, bird = nil, nil
		C:hint(nil)
	end
	C:keep(finish)
	local lookAt, lastEye = nil, nil
	C:on("cl_fall", function(d)
		if not d or not d.plan or fall then return end
		local i = table.find(d.order, C.uid)
		if not i then return end
		mine, fall, passed = i, d.plan, {}
		eyeCF = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CF()
		if Camera.cutscene then handle = Camera.cutscene(function() return eyeCF, eyeFov end, { hold = true, blend = 0.25, sway = 0.3 }) end
		release = C:grab({ "Cast" }, function(_, down)
			if not down or not fall then return end
			C:sound("cast", nil, { vol = 0.4, pitch = 1.2 })
			C:rumble(0.3, 0.2, 0.1)
			C:send("cry", {})
		end)
		local start = nil
		RunService:BindToRenderStep("EmberFall", BEFORE, function(dt)
			if not fall then return end
			local t = C:now() - fall.t0
			local body = if t < Ride.CATCH then Ride.fall(fall, t, mine) else (seat(mine, Ride.bird(fall, t))).Position - V3(0, 1.5, 0)
			local me = C:me()
			start = start or (me and me.Position or body)
			if t < 0.5 then body = start:Lerp(body, (t / 0.5) ^ 1.5) end
			local eye = body + V3(0, 1.6, 0)
			if t < Ride.CATCH then
				-- first the sea; then you turn over, and see how far up you were; then what is coming
				local down = V3(0.12 * math.sin(t * 1.7), -1, 0.55 * math.exp(-t * 1.2) + 0.06)
				local up = (fall.top + V3(0, 4, 0) - eye).Unit
				if t > Ride.WAKE then up = up:Lerp((Ride.bird(fall, t).Position - eye).Unit, math.clamp((t - Ride.WAKE) * 1.6, 0, 1)).Unit end
				local k = math.clamp((t - 1.05) / 0.75, 0, 1)
				k = k * k * (3 - 2 * k)
				local a, b = down.Unit, up
				local over = V3(1, 0, 0.2).Unit -- over by the shoulder, not through the feet
				local dir = (a * (1 - k) + b * k + over * math.sin(k * math.pi) * 0.9).Unit
				local roll = CFrame.lookAt(eye, eye + dir, V3(math.sin(t * 0.9) * 0.4, 0.15, -1))
				eyeCF = eyeCF.Rotation:Lerp(roll.Rotation, 1 - math.exp(-dt * 11)) + eye
				eyeFov = 84 + 12 * math.clamp(t / 2, 0, 1)
			else
				local cf = Ride.bird(fall, t)
				local s = seat(mine, cf)
				local q = Ride.bird(fall, t + 0.35) -- you look where it is going a little before it does
				local want = cf.Rotation:Lerp(q.Rotation, 0.45) * CFrame.Angles(-0.13, 0, 0)
				local e = s.Position + cf.UpVector * (2.05 * S) - cf.LookVector * (0.85 * S) + V3(0, 0.12 * math.sin(t * 7), 0)
				eyeCF = eyeCF.Rotation:Lerp(want, 1 - math.exp(-dt * (4 + 5 * math.clamp(t - Ride.CATCH, 0, 1)))) + (if t < Ride.CATCH + 0.4 then eye:Lerp(e, (t - Ride.CATCH) / 0.4) else e)
				eyeFov = 90 - 6 * math.clamp((t - Ride.CATCH - 14) / 5, 0, 1)
			end
			if me then me.CFrame = CF(body) * CFrame.lookAt(Vector3.zero, (eyeCF.LookVector * FLAT) + V3(0, 0, 1e-3)).Rotation end
			for k, uid in d.order do
				if uid ~= C.uid then for _, p in Players:GetPlayers() do if p.UserId == uid then
					local o = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
					if o then o.CFrame = if t < Ride.CATCH then CF(Ride.fall(fall, t, k)) * CFrame.Angles(t * 2.2 + k, k, t) else seat(k, Ride.bird(fall, t)) * CF(0, 1.2, 0) end
				end end end
			end
		end)
	end)
	C:on("cl_bird", function(d)
		if not d or not d.actor or bird then return end
		bird = d.actor
		local plan = d.plan
		C:drive(d.actor, function()
			local t = C:now() - plan.t0
			return if fall and t > Ride.WAKE then Ride.bird(plan, t) else nil
		end)
		local lp = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = CF(0, -500, 0) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = GOLD, 46, 0, false
		l.Parent = lp
		local caught, trail, stop = false, 0, nil
		if fall then
			white = 0.5
			C:sound("phoenix_rebirth", nil, { vol = 0.8 })
		end
		stop = C:frame(function(_, t0)
			if not bird or not bird.Parent then
				lp:Destroy()
				stop()
				return
			end
			local t = t0 - plan.t0
			local cf = if fall then Ride.bird(plan, t) else bird.CFrame
			lp.CFrame = cf * CF(0, 1.9 * S, -1.6 * S)
			l.Brightness = 3.2 + 0.4 * math.sin(t0 * 9) + 5 * math.max(0, 1 - math.abs(t - Ride.CATCH))
			if t0 > trail and fall then
				trail = t0 + (if C.small then 0.12 else 0.05)
				for side = -1, 1, 2 do C:fx("embers", CF((cf * CF(side * (3 + 2.4 * math.random()) * S, 1.9 * S, 0.8 * S)).Position), { size = 1.4, time = 0.4 }) end
				if t < Ride.CATCH then C:fx("fire", CF((cf * CF(0, 1.8 * S, 1.2 * S)).Position), { size = 3, time = 0.5 }) end
			end
			if not fall then return end
			if t > Ride.CATCH - 0.15 and not caught then
				caught = true
				white = 0.28
				C:shake(0.8, 0.7)
				C:rumble(1, 0.8, 0.5)
				C:sound("dragon_wing", nil, { vol = 1, pitch = 1.2 })
				C:sound("levelup", nil, { vol = 0.5 })
				C:after(1.6, function()
					if not fall then return end
					C:hint("Cast", "Press, and it sings")
					C:after(4, function() C:hint(nil) end)
				end)
			end
			if t > windT and t > 0.4 then
				windT = t + (if t < Ride.CATCH then 0.55 else 1.7)
				C:sound("wind_gust", nil, { vol = if t < Ride.CATCH then 0.7 else 0.28, pitch = if t < Ride.CATCH then 1.3 else 0.9 })
				if t < Ride.CATCH then C:rumble(0.4, 0.6, 0.5) end
			end
			-- every beacon you carried it to, as it goes by
			if t > Ride.CATCH + 1 then
				local i, far = Ride.near(plan, cf.Position)
				if far < 34 and not passed[i] and fires[i] then
					passed[i] = true
					fires[i].flare = 1.8
					C:fx("fire", CF(plan.fires[i] + V3(0, 1, 0)), { size = 5, time = 1.4 })
					C:fx("embers", CF(plan.fires[i] + V3(0, 4, 2)), { size = 4 })
					C:sound("forge_bloom", plan.fires[i], { pitch = 0.75 + 0.07 * i, vol = 1, rolloff = 300 })
					C:rumble(0.5, 0.2, 0.2)
				end
				if t0 < 1e12 and (plan.top - cf.Position).Magnitude < 90 then moon.at((workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or cf.Position) + V3(-0.45, 0.3, 0.84).Unit * 420, 46, 0) end
			end
		end)
	end)
	C:on("cl_cry", function(d)
		if bird then C:fx("feathers", CF(bird.Position + V3(0, 6, 0)), { size = 1.4, color = "#ffb04a" }) end
		white = math.max(white, 0.08)
		C:shake(0.15, 0.4)
		C:rumble(0.4, 0.5, 0.25)
		if d.i and fires[d.i] and fires[d.i].at then
			fires[d.i].flare = 1.6
			C:fx("fire", CF(fires[d.i].at + V3(0, 1, 0)), { size = 4, time = 1 })
		end
	end)
	C:on("cl_set", function(d)
		local on = fall ~= nil
		local face = eyeCF
		finish()
		if on then
			C:shake(0.2, 0.4)
			C:fx("dust", CF(d.at), { size = 3 })
			C:fx("feathers", CF(d.at + V3(0, 6, 0)), { size = 2, color = "#ff8a3c" })
		end
	end)
	C:on("cl_dark", function(d)
		C.nested = true
		local f = fires[d.i]
		if not f or not f.l then return end
		C:fx("smoke", CF(f.at + V3(0, 2, 0)), { size = 3 })
		f.l:Destroy()
		f.l, f.lit = nil, false
	end)
	C:frame(function(dt)
		white = math.max(0, white - dt * 0.7)
		flash.Brightness, flash.TintColor = white, Color3.new(1, 1, 1):Lerp(GOLD, math.min(1, white * 2))
	end)
end
