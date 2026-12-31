--!nonstrict
-- The Unicorn, the part you see and feel. Owner: nights. Rules of the sky: shared/night_sky. Rules and truth: server/Missions/glade.
--   You sit behind her neck. Stick or look: which way. Hold Cast: light runs out ahead of her feet and is a road. Let go: she leaps off the end of it.
--   Every star is a note, and a line of them is a tune. Your light is her light: when she goes dim, so does the road.
local RS = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local Shared = RS:WaitForChild("Shared")
local Rig = require(Shared.Rig)
local Sky = require(Shared.night_sky)
local NightWand = require(Shared.NightWand)
local WandMath = require(Shared.WandMath)
local Ids = require(Shared.gen.AssetIds)
local ClientState = require("../ClientState")
local Me = require("../Feel/Me")
local Unicorn = require("../Anim/unicorn")
local Things = require("./_things")
local Moon = require("./_moon")
local V3, CF, ANG, FLAT, UP = Vector3.new, CFrame.new, CFrame.Angles, Vector3.new(1, 0, 1), Vector3.new(0, 1, 0)
local sin, cos, min, max, abs, clamp, pi, exp = math.sin, math.cos, math.min, math.max, math.abs, math.clamp, math.pi, math.exp
local ss = Sky.ss
local WHITE = Color3.new(1, 1, 1)
local function hex(s) return Color3.fromHex(s) end
local function sib(name)
	local ok, m = pcall(require, "../" .. name)
	return ok and type(m) == "table" and m or nil
end
local TUNE = { 1, 1.1225, 1.2599, 1.4983, 1.6818, 2, 2.2449, 2.5198 } -- the five notes that cannot go wrong together
local SEAT = V3(0, 9.7, 2.5) -- where a rider's eyes are, from her feet
return function(C)
	local Camera, Controls, Atmosphere, Audio = sib("Camera") or {}, sib("Controls") or {}, sib("Atmosphere"), sib("Audio")
	local T = Things(C)
	local Draw = C.Draw
	local meshes = RS:FindFirstChild("Meshes")
	local small = C.small
	local rng = Random.new()
	local mode = "ground" -- "fly" | "moon"
	local unis = {} -- [uid] = the server's own
	local rigs = {} -- [uid] = mine, that goes where I say
	local lay, st, w, order = nil, Sky.new(), nil, {}
	local T0, glade = 0, nil
	local color = hex("#bfe4ff")

	-- ── the sky of this night: stars, and one moon that stays where it is until you get there ──
	do
		local ids = Ids.images
		if ids and ids.sky_ft and ids.sky_up then
			local s = Instance.new("Sky")
			local function uri(n) return "rbxassetid://" .. string.format("%.0f", ids[n]) end
			s.Name, s.SkyboxFt, s.SkyboxLf, s.SkyboxBk, s.SkyboxRt, s.SkyboxUp, s.SkyboxDn = "GladeSky", uri("sky_ft"), uri("sky_lf"), uri("sky_bk"), uri("sky_rt"), uri("sky_up"), uri("sky_dn")
			s.CelestialBodiesShown, s.StarCount = false, 3000
			s.Parent = Lighting
			C:keep(s)
		end
	end
	local tint = Instance.new("ColorCorrectionEffect")
	tint.Name, tint.Parent = "NightSky", Lighting
	C:keep(tint)
	local bank_ = nil -- how far the world leans
	local white, dim, flash = 0, 0, 0 -- how white, how stormy, how lit by lightning
	local moon = Moon(C)
	local function moonAt(at, _, r) moon.at(at, r, bank_ and bank_() or 0) end
	C:frame(function(dt)
		flash = max(0, flash - dt * 3.2)
		tint.Brightness = white * 0.95 - dim * 0.05 + flash * 0.16
		tint.Contrast = dim * 0.12 - white * 0.3
		tint.TintColor = WHITE:Lerp(hex("#a9b6dc"), dim * 0.7 * (1 - flash))
	end)

	-- ── the moon on the water: every ripple that happens to lean the right way sends you a splinter of it ──
	local glints, moonDir = nil, nil
	-- the moon on the pool: soft gleams that swell on a ripple's shoulder, run together in the middle of her road and break up at its edges; a few hard sparks on top
	local GLOW = Ids.images and Ids.images.fx_glow
	local function water(t, on)
		if not (glade and moonDir) or not (on or glints) then return end
		if not glints then
			glints = {}
			for i = 1, if small then 90 else 230 do
				local soft = GLOW and i % 5 ~= 0
				local g = { t0 = -9, life = 0, soft = soft }
				g.p = C:part({ Size = V3(0.1, 0.03, 0.05), Material = Enum.Material.Neon, Color = hex("#fff6e2"), Transparency = 1, CFrame = T.FAR })
				if soft then
					g.g = Instance.new("BillboardGui")
					g.g.Name, g.g.LightInfluence, g.g.MaxDistance, g.g.Enabled = "fx_glow", 0, 300, false
					g.i = Instance.new("ImageLabel")
					g.i.BackgroundTransparency, g.i.Size, g.i.Image = 1, UDim2.fromScale(1, 1), "rbxassetid://" .. string.format("%.0f", GLOW)
					g.i.ImageColor3 = hex(({ "#f4f1ea", "#dfe6fb", "#fff4dc" })[i % 3 + 1])
					g.i.Parent, g.g.Parent = g.g, g.p
				end
				glints[i] = g
			end
		end
		local cam = workspace.CurrentCamera
		if not cam then return end
		local eye = cam.CFrame.Position
		local up_ = eye.Y - glade.Position.Y
		local ma, me_ = math.atan2(moonDir.X, moonDir.Z), math.asin(moonDir.Y)
		for _, g in glints do
			local k = (t - g.t0) / max(0.01, g.life)
			if k >= 1 or k < 0 then -- this one has rolled over; another ripple has it now
				g.t0, g.life = t, if g.soft then rng:NextNumber(0.35, 1.3) else rng:NextNumber(0.1, 0.3)
				g.on = false
				local function bell() return (rng:NextNumber() + rng:NextNumber() + rng:NextNumber() - 1.5) / 0.75 end
				for _ = 1, 6 do -- as many tries as it takes to fall on water
					local el, off = me_ * 0.62 + 0.66 * rng:NextNumber() ^ 1.25, bell()
					local az = ma + (if g.soft then 0.1 else 0.13) * off
					if on and up_ > 0.5 and el > 0.03 then
						local d = up_ / math.tan(el)
						local at = V3(eye.X + sin(az) * d, glade.Position.Y + 0.05, eye.Z + cos(az) * d)
						local x, z = at.X - glade.Position.X, at.Z - glade.Position.Z
						if (x / 33) ^ 2 + (z / 23) ^ 2 < 1 then
							g.on = true
							if g.soft then
								local w = clamp(d * rng:NextNumber(0.07, 0.24) * (1.25 - 0.7 * abs(off)), 0.8, 13)
								g.w, g.h = w, clamp(w * rng:NextNumber(0.1, 0.2) * (0.5 + 1.3 * sin(min(el, 1.2))), 0.16, 2)
								g.b = min(1, rng:NextNumber(0.55, 1.1) * (1.1 - 0.5 * abs(off)))
								g.drift = V3(cos(az), 0, -sin(az)) * rng:NextNumber(-0.7, 0.7)
							else
								g.b = rng:NextNumber(0.6, 1)
								local w = clamp(d * rng:NextNumber(0.0022, 0.006), 0.04, 0.3)
								g.p.Size = V3(w, 0.03, w * 0.45)
							end
							g.at = if g.soft then at + UP * (g.h * 0.5) else at -- it faces the eye: kept clear of the water, or half of it drowns
							g.p.CFrame = CFrame.lookAt(at, V3(eye.X, at.Y, eye.Z))
						end
					end
					if g.on then break end
				end
				if g.soft then g.g.Enabled = g.on end
				k = 0
			end
			if g.soft then
				if g.on then
					local s = sin(k * pi)
					g.i.ImageTransparency = 1 - g.b * s
					g.g.Size = UDim2.fromScale(g.w * (0.65 + 0.35 * s), g.h * (0.55 + 0.45 * s))
					g.p.CFrame = CF(g.at + g.drift * (k - 0.5))
				end
			else g.p.Transparency = if g.on then 1 - g.b * sin(k * pi) else 1 end
		end
	end

	-- ── the road ──
	local roads = {} -- [uid] = { segs, i, n, color }
	local LEN, BEDW = 3.4, 5.4
	local FRONT = 7
	-- it is not a floor. It is light, spun: threads that swing across one another and never lie flat, two to say where the edge is, thin ones between
	local THREAD = {
		{ w = 0.07, t = 0.1, white = 0.7, a = 1, f = 0, p = -pi / 2 }, { w = 0.07, t = 0.1, white = 0.7, a = 1, f = 0, p = pi / 2 },
		{ w = 0.075, t = 0.2, white = 0.55, a = 0.82, f = 0.19, p = 0 }, { w = 0.05, t = 0.35, white = 0.2, a = 0.9, f = 0.13, p = 2.1 }, { w = 0.05, t = 0.3, white = 0.4, a = 0.6, f = 0.27, p = 4 },
	}
	if not small then
		for _, q in { { w = 0.035, t = 0.45, white = 0.1, a = 0.95, f = 0.23, p = 1.1 }, { w = 0.04, t = 0.3, white = 0, gold = true, a = 0.7, f = 0.17, p = 5.2 }, { w = 0.03, t = 0.5, white = 0.3, a = 0.45, f = 0.31, p = 3 }, { w = 0.03, t = 0.5, white = 0.1, a = 0.86, f = 0.1, p = 0.4 } } do table.insert(THREAD, q) end
	end
	local HAZE = {} -- [segment] = the soft light round it, that makes one glow of all the threads
	local hazeId = Ids.images and Ids.images.fx_glow
	local function haze(s, c)
		local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = T.FAR })
		local g, i = Instance.new("BillboardGui"), Instance.new("ImageLabel")
		g.Name, g.LightInfluence, g.AlwaysOnTop, g.MaxDistance, g.Size, g.ClipsDescendants = "fx_glow", 0, false, 260, UDim2.fromScale(BEDW * 2.3, BEDW * 1.7), false
		i.BackgroundTransparency, i.Size, i.ImageColor3, i.ImageTransparency = 1, UDim2.fromScale(1, 1), c:Lerp(WHITE, 0.15), 0.55
		if hazeId then i.Image = "rbxassetid://" .. string.format("%.0f", hazeId) end
		i.Parent, g.Parent = g, p
		HAZE[s] = { p = p, i = i, g = g }
	end
	local function road(uid, k, c)
		local r = { segs = {}, i = 0, n = k, last = nil, color = c }
		for i = 1, k do
			local s = {}
			for j = 1, #THREAD do
				local q = THREAD[j]
				s[j] = C:part({ Size = V3(q.w, q.w * 0.6, LEN), Material = Enum.Material.Neon, Color = if q.gold then hex("#ffe3a6"):Lerp(c, 0.2) else c:Lerp(WHITE, q.white), Transparency = q.t, CFrame = T.FAR })
			end
			r.segs[i] = s
			if i % (if small then 3 else 2) == 0 then haze(s, c) end
		end
		roads[uid] = r
		return r
	end
	local function long(p, n) if abs(p.Size.Z - n) > 0.04 then p.Size = V3(p.Size.X, p.Size.Y, n) end end
	-- from joint a to joint b, each { middle, half width, u = studs along }
	local function strand(j, q)
		local th = THREAD[j]
		local x = th.a * sin(q.u * th.f + th.p)
		return q[1] + q.side * (x * q[2]) + UP * ((if j > 2 then 0.2 * cos(q.u * th.f * 1.3 + th.p) else 0) * min(1, q[2] / 1.5))
	end
	local function laySeg(s, a, b)
		local d = b[1] - a[1]
		if d.Magnitude < 0.05 then return end
		b.side = b.side or (d:Cross(UP)).Unit
		a.side = a.side or b.side
		local hz = HAZE[s]
		if hz then T.part(hz.p, CF((a[1] + b[1]) / 2)) end
		for j, part in s do
			local p, q = strand(j, a), strand(j, b)
			local n = (q - p).Magnitude
			if n > 0.02 then
				long(part, n * 1.015)
				T.part(part, CFrame.lookAt((p + q) / 2, q))
			end
		end
	end
	local function hideSeg(s)
		for _, p in s do T.part(p, T.FAR) end
		if HAZE[s] then T.part(HAZE[s].p, T.FAR) end
	end
	local function commit(r, a, b) -- behind her it stays, until the wand needs that bit of light again
		r.i = r.i % (r.n - FRONT) + 1
		laySeg(r.segs[FRONT + r.i], a, b)
	end

	-- ── her ──
	local function mount(uid)
		local q = rigs[uid]
		if q then return q end
		local a = unis[uid]
		local rig = Rig.new("unicorn", {}, C.folder, meshes)
		local vals = { Glow = 0.8, Trust = 1 }
		q = { rig = rig, vals = vals, anim = "idle", t = 0, sp = 0, cf = a and a.CFrame or T.FAR, seed = #order + 1 }
		q.s = { anim = "idle", animT = 0, speed = 0, seed = q.seed, tells = {}, attr = function(k) return vals[k] end }
		q.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = hex("#cfe6ff"), 26, 1.6, false
		l.Parent = q.lamp
		q.light = l
		rigs[uid] = q
		return q
	end
	-- what a gallop is not: the leap. Her legs stop where a horse's stop in the air (hind out behind, knees up), her neck goes forward over it, the forefeet reach for the road, and the weight arrives after them
	local AIR_PH = 0.43 -- where in her stride the hind feet have just left
	local function carry(q, cf, on, vy, dt) -- before the pose: how the body hangs on the way she goes. Nothing turns at once
		q.dip, q.dv = q.dip or 0, q.dv or 0
		if q.on == nil then q.on = on end
		if on and not q.on then q.dv -= clamp(-(q.vy or 0) * 0.34, 1.5, 11) q.air0 = nil end -- down: knees give
		if not on and q.on then q.dv += 3.5 q.air0 = 0 end
		q.on, q.vy = on, vy
		if q.air0 then q.air0 += dt end
		q.dv += (-q.dip * 150 - q.dv * 13) * dt
		q.dip = clamp(q.dip + q.dv * dt, -1.05, 0.5)
		q.w = (q.w or 0) + ((if on then 0 else 1) - (q.w or 0)) * min(1, dt * (if on then 13 else 9))
		local o = q.o or cf.Rotation
		q.o = o:Lerp(cf.Rotation, 1 - exp(-dt * (if mode == "fly" and st.s < Sky.JOIN + 30 then 24 elseif on then 10 else 6.5)))
		local mem = q.rig.mem
		if not on then -- the stride runs on to where the ground leaves her, and waits there
			local ph = mem.ph or 0
			local left = (AIR_PH + 0.055 * clamp(-vy / 22, 0, 1) - ph) % 1
			q.hold = if left < 0.93 then min(left, dt * 2.7) else 0
		else q.hold = nil end
		return q.o + cf.Position + UP * q.dip
	end
	local function leapPose(q, vy)
		local k = q.w or 0
		if k < 0.02 then return end
		local P = q.rig.pose
		local up_, over_, down_ = clamp(vy / 13, 0, 1), exp(-(vy / 11) ^ 2), clamp(-vy / 16, 0, 1)
		local function add(b, x) if P[b] then P[b] = P[b] * ANG(math.rad(x) * k, 0, 0) end end
		local tuck = 0.55 * up_ + over_
		for i, n in { "R", "L" } do
			local late = if i == 1 then 1 else 0.86 -- never both the same
			add("FUp" .. n, 34 * tuck * late + 16 * down_)
			add("FLow" .. n, -74 * tuck * late + 6 * down_)
			add("HThigh" .. n, -13 * up_ * late + 12 * over_ + 20 * down_)
			add("HCan" .. n, -16 * over_ * late)
		end
		add("Chest", 5 * up_ - 4 * over_ - 3 * down_)
		add("Neck1", 8 * up_ - 17 * over_ + 7 * down_)
		add("Neck2", 4 * up_ - 9 * over_ + 5 * down_)
		add("Head", -6 * up_ + 14 * over_ - 6 * down_)
	end
	local function show(q, cf, anim, speed, now, dt, vy)
		if q.anim ~= anim then q.anim, q.t = anim, 0 end
		q.t += dt
		q.cf = cf
		local s = q.s
		s.anim, s.animT, s.speed, s.root, s.lookAt = anim, q.t, speed, cf, q.look
		local mem = q.rig.mem
		local ph = mem.ph
		local ok, err = pcall(Unicorn, q.rig, s, now, if dt > 0 then dt else 0.001)
		if vy and q.hold and ph then mem.ph = (ph + q.hold) % 1 end
		if vy then leapPose(q, vy) end
		if not ok and not q.bad then q.bad = true warn("[Glade] " .. tostring(err)) end
		q.rig:apply(cf)
		q.lamp.CFrame = cf * CF(0, 6, -7)
	end
	local function rootOf(uid)
		for _, p in Players:GetPlayers() do if p.UserId == uid then return p.Character and p.Character:FindFirstChild("HumanoidRootPart") end end
		return nil
	end

	-- ── the wand ──
	local function wand()
		local i = Me.info()
		local mine = i and i.wandId and ClientState.data.wands and ClientState.data.wands[i.wandId] or nil
		local ok, c = pcall(function() return mine and WandMath.combat(mine) end)
		return Sky.wand(NightWand.of(mine, ok and c or nil))
	end
	w = wand()
	color = Draw.color(w.color):Lerp(hex("#a8dcff"), 0.45)

	-- ── on the ground: draw, and she comes to look ──
	local hold, drew, sentDraw = false, 0, false
	C:on("gl_begin", function(d)
		for _, q in d.unis do
			if q.a and not unis[q.by] then
				unis[q.by] = q.a
				C:drive(q.a, function() return if mode == "ground" then nil else T.FAR end)
			end
		end
		if not roads[C.uid] then road(C.uid, if small then 34 else 58, color) end
		if not sentDraw then C:hint("Cast", "Hold") end
	end)
	C:on("gl_come", function(d)
		if d.by == C.uid then
			C:sound("unicorn_chime", nil, { vol = 0.6 })
			C:hint(nil)
		end
	end)
	C:frame(function(dt, t)
		if mode ~= "ground" then return end
		local r = roads[C.uid]
		local me = C:me()
		if not r or not me then return end
		drew = clamp(drew + (if hold then dt * 1.5 else -dt * 0.8), 0, 1)
		local a = unis[C.uid]
		local o = me.Position - UP * 2.9
		local _, look = C:eye()
		local far = (look * FLAT).Magnitude > 0.05 and (look * FLAT).Unit * 30 or V3(0, 0, -30)
		local goal = if a and a.Parent then a.Position - o else far
		local prev = { o + far.Unit * 2.4 - UP * 0.4, 0.2, u = 0 }
		for i = 1, FRONT + 3 do
			local k = i / (FRONT + 3)
			local s = r.segs[i]
			if k <= drew + 0.001 and drew > 0 then -- it leaves the way you point, and bends round to her
				local p = o + far * k * (1 - k) + goal * (k * k) + UP * (0.35 + 0.25 * sin(t * 3 + i))
				local g = Draw.ground(p + UP * 3)
				p = V3(p.X, g.Y + 0.35 + 0.12 * sin(t * 4 - i), p.Z)
				local jo = { p, 1.2 + 0.25 * sin(t * 3 - i), u = i * 3.4 - t * 5 }
				laySeg(s, prev, jo)
				prev = jo
			else hideSeg(s) end
		end
		if hold and drew > 0.25 and not sentDraw then
			sentDraw = true
			C:send("draw", {})
		end
	end)

	-- ── stars, clouds, the sea of cloud: whatever is near enough to see ──
	local fallen = {}
	local shown = { stars = {}, clouds = {}, puffs = {}, set = {} }
	local caught = {}
	local EDGE = if small then 330 else 460
	local puffs = nil
	local function startStars()
		local r = Sky.dice(lay.seed + 5)
		puffs = {}
		for i = 1, 70 do -- harmless ones, to feel how fast you go
			local s = 430 + i * (lay.total - 700) / 70
			local side_ = if r() < 0.5 then -1 else 1
			puffs[i] = { s = s, x = side_ * r(58, 130), y = r(-22, 46), k = r(1.1, 3.2), a = r(0, 6) }
		end
	end
	-- clouds are pictures of real light in real vapour (tools/cloud_bake.py), that turn to face you. The moon stands behind them, as it does here
	local SHEET = Ids.images and Ids.images.night_clouds
	local CELL = { { 0, 0 }, { 512, 0 }, { 0, 256 }, { 512, 256 }, { 0, 512 }, { 512, 512 }, { 0, 768 }, { 512, 768 } } -- 1..4 float, 5..7 banks for the sea, 8 a rag of mist
	local AIR = hex("#34446e")
	local cards, spare = {}, {}
	local function card(n, at, wide, o)
		local c = table.remove(spare)
		if not c then
			c = { p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 }) }
			c.g = Instance.new("BillboardGui")
			c.g.LightInfluence, c.g.AlwaysOnTop, c.g.MaxDistance, c.g.ClipsDescendants = 0, false, 2500, false
			c.i = Instance.new("ImageLabel")
			c.i.BackgroundTransparency, c.i.Size, c.i.AnchorPoint, c.i.Position = 1, UDim2.fromScale(1, 1), Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
			if SHEET then c.i.Image = "rbxassetid://" .. string.format("%.0f", SHEET) end
			c.i.Parent, c.g.Parent = c.g, c.p
		end
		c.at, c.wide, c.o = at, wide, o or {}
		c.i.ImageRectOffset, c.i.ImageRectSize = Vector2.new(CELL[n][1], CELL[n][2]), Vector2.new(512, 256)
		c.g.Size = UDim2.fromScale(wide, wide / 2)
		c.p.CFrame = CF(at)
		c.g.Enabled = true
		c.base = c.o.color or WHITE
		cards[c] = true
		return c
	end
	local function uncard(c)
		cards[c] = nil
		c.g.Enabled = false
		table.insert(spare, c)
	end
	local function airCards(roll) -- far ones sink into the air, near ones open to let you through
		local cam = workspace.CurrentCamera
		if not cam then return end
		local eye, turn = cam.CFrame.Position, math.deg(roll)
		for c in cards do
			local d = (c.at - eye).Magnitude
			local far = clamp((d - 120) / 760, 0, 1) ^ 0.7
			local open = clamp((d - c.wide * 0.16) / (c.wide * 0.34), 0, 1)
			c.i.ImageColor3 = c.base:Lerp(AIR, far * 0.86)
			c.i.ImageTransparency = 1 - (1 - (c.o.trans or 0)) * open * (1 - clamp((d - 760) / 240, 0, 1))
			c.i.Rotation = turn
		end
	end
	local seaC = {}
	local function seaCards(at)
		local key = math.floor(at.X / 20) .. "," .. math.floor(at.Z / 20)
		if seaC.key == key then return end
		seaC.key = key
		local want = {}
		for L, q in (if small then { { 62, 0, 180, 1 }, { 150, 180, 720, 2.1 } } else { { 40, 0, 150, 1 }, { 80, 150, 340, 1.6 }, { 200, 340, 900, 3.2 } }) do
			local cell, r0, r1, k = q[1], q[2], q[3], q[4]
			local n = math.ceil(r1 / cell)
			local ci, cj = math.floor(at.X / cell), math.floor(at.Z / cell)
			for i = ci - n, ci + n do for j = cj - n, cj + n do
				local h = Sky.dice((i * 7919 + j * 104729 + L * 31) % 1e6 + 11)
				local x, z = (i + 0.5 + h(-0.42, 0.42)) * cell, (j + 0.5 + h(-0.42, 0.42)) * cell
				local d = V3(x - at.X, 0, z - at.Z).Magnitude
				if d >= r0 and d < r1 then want[L .. "," .. i .. "," .. j] = { x = x, z = z, w = cell * h(2.3, 3.4) + 12, n = math.floor(h(5, 7.99)), y = h(-3, 5) * k } end
			end end
		end
		for id, c in seaC.l or {} do if want[id] then want[id].c = c else uncard(c) end end
		local l = {}
		for id, q in want do l[id] = q.c or card(q.n, V3(q.x, lay.sea - 3 + q.y, q.z), q.w) end
		seaC.l = l
	end
	local seaT = {}
	local function sea(at) -- what is under the clouds: more night
		if not seaT.p then seaT.p = C:part({ Size = V3(2000, 1, 2000), Color = hex("#141d38"), Material = Enum.Material.SmoothPlastic }) end
		seaT.p.CFrame = CF(at.X, lay.sea - 34, at.Z)
	end
	local function clearSea()
		for c in cards do uncard(c) end
		seaC = {}
		if seaT.p then seaT.p:Destroy() end
		seaT = {}
	end
	local function field(s, t, dt)
		for k = max(1, st.next - 6), #lay.stars do
			local q = lay.stars[k]
			if q.s > s + EDGE then break end
			if q.s > s - 14 and not st.got[k] and not shown.stars[k] then
				shown.stars[k] = { h = T.make("night_star", if q.big then 4.4 else 2.3, { color = if q.big then "#ffd98a" else "#fff6da" }), at = Sky.world(lay, q.s, q.x, q.y), q = q }
			end
		end
		for k, h in shown.stars do
			if h.q.s < s - 14 or st.got[k] then
				if not st.got[k] then T.free(h.h) end
				shown.stars[k] = nil
			else T.mid(h.h, CF(h.at + UP * 0.4 * sin(t * 2 + k)) * ANG(0, t * 1.4 + k, 0.35 * sin(t + k))) end
		end
		for k, q in lay.clouds do
			local h = shown.clouds[k]
			local on = q.s > s - 30 and q.s < s + EDGE
			if on and not h then
				h = { l = {} }
				shown.clouds[k] = h
				local at = Sky.world(lay, q.s, q.x, q.y)
				for j = -1, 1 do h.l[j + 2] = card((k + j) % 4 + 1, at + V3(j * q.r * 0.5, j * j * -1.5, j * 3), q.r * 3.1, { color = hex("#5a4f86") }) end
			elseif h and not on then
				for _, c in h.l do uncard(c) end
				shown.clouds[k] = nil
			elseif h then -- it mutters: light goes about inside it
				for j, c in h.l do
					local f = sin(t * 2.3 + k * 1.7 + j) + sin(t * 7.1 + k + j * 2)
					c.base = hex("#4c4374"):Lerp(hex("#cdbcff"), if f > 1.25 then 0.5 + 0.5 * rng:NextNumber() else 0)
				end
			end
		end
		for k, q in puffs do
			local h = shown.puffs[k]
			local on = q.s > s - 60 and q.s < s + EDGE + 120
			if on and not h then
				h = card(if k % 7 == 0 then 8 else k % 4 + 1, Sky.world(lay, q.s, q.x, q.y), q.k * 34)
				shown.puffs[k] = h
			elseif h and not on then
				uncard(h)
				shown.puffs[k] = nil
			end
		end
		-- a star that is yours: to the tip of her horn, and it is light
		for i = #caught, 1, -1 do
			local c = caught[i]
			c.t += dt / 0.28
			local q = rigs[C.uid]
			local tip = q and (q.cf * CF(0, 10.6, -6.4)).Position or c.from
			if c.t >= 1 then
				T.free(c.h)
				table.remove(caught, i)
			else T.mid(c.h, CF(c.from:Lerp(tip, c.t * c.t)) * ANG(0, t * 9, 0)) end
		end
	end

	-- ── the wonders ──
	local function neon(props) props.Material = Enum.Material.Neon return C:part(props) end
	local function openSet(set)
		local o = { set = set, l = {} }
		shown.set[set.i] = o
		if set.kind == "whale" then
			for _, n in { "head", "mid", "tail", "fluke", "fin" } do o[n] = T.make("night_whale_" .. n, 1) end
			o.fin2 = T.make("night_whale_fin", 1, { trans = 0 })
			o.tilt = 0
		elseif set.kind == "storm" then
			for k, q in set.list do
				local b = { at = Sky.world(lay, q.s, q.x, 0), p = {}, seed = k * 13.7 }
				for j = 1, 24 do b.p[j] = neon({ Size = V3(0.3, 1, 0.3), Color = hex(if j > 12 then "#8f8cff" else "#f1f2ff"), Transparency = 1, CFrame = T.FAR }) end
				o.l[k] = b
			end
			o.roof = {}
			for j = 1, 9 do o.roof[j] = card(j % 3 + 5, Sky.world(lay, set.s0 + j * 46, (j % 3 - 1) * 60, 66 + j % 2 * 14), 210, { color = hex("#3d3a63") }) end
			o.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = hex("#c8ccff"), 60, 0, false
			l.Parent = o.lamp
		elseif set.kind == "curtain" then
			for k, q in set.list do
				for j = 0, 1 do
					local h = T.make("night_curtain", 1, { trans = 0.72 })
					for i = 0, 6 do if h.by["b" .. i] then h.by["b" .. i].Transparency = 0.62 + 0.052 * i end end -- it goes out upwards
					table.insert(o.l, { h = h, cf = CF(Sky.world(lay, q.s + j * 7, q.x, q.y - 16)) * Sky.at(lay, q.s).Rotation * ANG(0, if j == 0 then 0 else pi, 0), k = k * 2 + j })
				end
			end
		elseif set.kind == "comets" then
			for k, q in set.list do
				o.l[k] = { h = T.make("night_star", 7, { color = "#ffe2a8", light = { k = "#ffd9a0", r = 40, b = 3 } }), tail = neon({ Size = V3(0.8, 0.8, 46), Color = hex("#ffcf86"), Transparency = 0.45, CFrame = T.FAR }), core = neon({ Size = V3(0.3, 0.3, 26), Color = hex("#fff4dc"), Transparency = 0.05, CFrame = T.FAR }), at = Sky.world(lay, q.s, q.x, q.y), fr = Sky.at(lay, q.s), q = q }
			end
		end
		return o
	end
	local function closeSet(o)
		for _, n in { "head", "mid", "tail", "fluke", "fin", "fin2" } do if o[n] then T.free(o[n]) end end
		for _, q in o.l do
			if q.h then T.free(q.h) end
			for _, p in q.p or {} do p:Destroy() end
			if q.tail then q.tail:Destroy() q.core:Destroy() end
		end
		for _, q in o.lit or {} do T.free(q.h) end
		for _, q in o.vap or {} do uncard(q.c) end
		for _, q in o.roof or {} do uncard(q) end
		if o.lamp then o.lamp:Destroy() end
		shown.set[o.set.i] = nil
	end
	local function wonders(s, t, dt)
		local storm = 0
		for _, set in lay.sets do
			local o = shown.set[set.i]
			if s > set.s0 - 260 and s < set.s1 + 60 then o = o or openSet(set) elseif o then closeSet(o) continue else continue end
			if set.kind == "whale" then
				local c, up, u = Sky.whale(set, max(s, set.s0 - 200))
				local base = Sky.at(lay, clamp(c, 0, lay.total)) + UP * up
				local beat = sin(t * 1.25)
				local mid = base * CF(0, 0, 0)
				o.base = base
				for j, q in o.lit or {} do -- the stars her hoofs woke: they stay on its back where she trod, and go out one by one
					local age = t - q.t
					if age < 0 or age > 2.6 then T.put(q.h, T.FAR) else
						local z = q.size * ss(0, 0.12, age) * (1 - ss(0.5, 2.6, age))
						T.put(q.h, base * CF(q.p) * ANG(0, q.a, 0) * CF(0, (1 - z / q.size) * -1.5, 0))
					end
				end
				-- it comes up under the clouds: they heap, tear open and are thrown aside, and pour off its back in rags
				local over = base.Position.Y + 15 - lay.sea -- how far its back is out of them
				o.vap = o.vap or {}
				local function vap(n, at, wide, v, life, g, hold)
					table.insert(o.vap, { c = card(n, at, wide, { trans = 1 }), n = n, p = at, wide = wide, v = v, t = t, life = life, g = g, hold = hold or 0.12 })
				end
				if u < 0.6 and over > -20 and not o.heap then
					o.heap = true
					C:rumble(0.5, 0.1, 0.9)
					for i = 1, if small then 7 else 13 do
						local a, w = i * 2.4, 5 + 4.2 * math.sqrt(i)
						vap(5 + i % 3, V3(base.X, lay.sea - 9, base.Z) + base:VectorToWorldSpace(V3(cos(a) * w, 0, sin(a) * w * 2.6)), 46 - i, UP * (15 - i * 0.5) + base:VectorToWorldSpace(V3(cos(a) * 3, 0, 0)), 2.3, 5, 0.3)
					end
				end
				if u < 0.6 and over > -9 and not o.torn then
					o.torn = true
					C:shake(0.8, 1.4)
					C:rumble(1, 0.5, 1.2)
					C:sound("splash", base.Position, { pitch = 0.22, vol = 1, rolloff = 600 })
					local n = if small then 26 else 60
					for i = 1, n do
						local a = i * 2.39996
						local dir = V3(cos(a), 0, sin(a))
						local thick = i % 2 == 0 -- a lump of cloud to every sheet of spray, and the spray goes highest
						local h, side = if thick then 38 + math.random() * 62 else 50 + math.random() * 66, 6 + math.random() * 26
						vap(if thick then 5 + i % 3 else 8, V3(base.X, lay.sea - 2, base.Z) + base:VectorToWorldSpace(V3(dir.X * 13, 0, dir.Z * 44 - 14)), if thick then 15 + math.random() * 24 else 18 + math.random() * 26, base:VectorToWorldSpace(V3(dir.X * side, h, dir.Z * side * 0.6)), 2.3 + math.random() * 1.3, 38, 0.08 + math.random() * 0.2)
					end
				end
				if u < 0.75 and over > -3 and over < 40 and t > (o.ragT or 0) then
					o.ragT = t + (if small then 0.14 else 0.07)
					local z, side = -52 + math.random() * 96, if math.random() < 0.5 then -1 else 1
					local wet = clamp(1 - (over - 6) / 20, 0.25, 1)
					vap(if math.random() < 0.6 then 8 else 4 + math.random(3), (base * CF(side * (8 + math.random() * 7), 9 - math.random() * 9, z)).Position, (9 + math.random() * 13) * (0.5 + 0.5 * wet), base:VectorToWorldSpace(V3(side * (4 + math.random() * 6), 2, 6)), 1.5, 12)
				end
				for i = #o.vap, 1, -1 do
					local q = o.vap[i]
					local age = t - q.t
					if age > q.life then
						uncard(q.c)
						table.remove(o.vap, i)
					else
						q.c.at = q.p + q.v * (1 - exp(-0.9 * age)) / 0.9 - UP * (q.g * age * age / 2)
						q.c.p.CFrame = CF(q.c.at)
						local w = q.wide * (0.7 + 0.75 * ss(0, q.life, age))
						q.c.wide = w
						q.c.g.Size = UDim2.fromScale(w, w / 2)
						q.c.o.trans = 1 - 0.92 * ss(0, q.hold, age) * (1 - ss(q.life * 0.45, q.life, age))
					end
				end
				if u > 0.3 and u < 0.8 and t > (o.spoutT or 0) then -- it breathes
					o.spoutT = t + 2.7
					local hole = mid * CF(0, 14.5, -36)
					C:sound("splash", hole.Position, { pitch = 0.55, vol = 0.8, rolloff = 260 })
					for i = 0, 4 do C:after(i * 0.07, function() C:fx("mist", hole * CF(0, i * 3.4, 0), { size = 1.4 + i * 0.7 }) end) end
				end
				T.put(o.mid, mid * CF(0, 0, -22))
				T.put(o.head, mid * CF(0, 0, -22) * ANG(0.035 * sin(t * 1.25 + 1), 0, 0))
				local tail = mid * CF(0, 0, 18) * ANG(-0.1 * beat, 0, 0)
				T.put(o.tail, tail)
				T.put(o.fluke, tail * CF(0, 3.4, 51) * ANG(-0.32 * sin(t * 1.25 - 0.9), 0, 0))
				T.put(o.fin, mid * CF(13, -5, -16) * ANG(0, 0, -0.25 + 0.3 * sin(t * 1.25 - 0.4)))
				T.put(o.fin2, mid * CF(-13, -5, -16) * ANG(0, pi, 0) * ANG(0, 0, -0.25 + 0.3 * sin(t * 1.25 - 0.4)) * CF(0, 0, 0))
				if u > 0.04 and not o.sang then
					o.sang = true
					C:sound("troll_voice", base.Position, { pitch = 0.32, vol = 1, rolloff = 500 })
					C:after(1.6, function() C:sound("unicorn_neigh", nil, { pitch = 0.28, vol = 0.8 }) end)
				end
				if u > 0.12 and not o.up then
					o.up = true
					C:shake(0.5, 1.6)
					C:rumble(0.8, 0.2, 1)
					C:sound("splash", nil, { pitch = 0.3, vol = 1 })
					for i = -2, 2 do C:fx("mist", CF((base * CF(i * 9, 12, i * 12)).Position), { size = 5 }) end
				end
			elseif set.kind == "storm" then
				storm = ss(set.s0 - 200, set.s0 + 20, s) * (1 - ss(set.s1 - 40, set.s1 + 50, s))
				local near, nd = nil, 1e9
				for k, b in o.l do
					local q = set.list[k]
					local d = q.s - s
					local on = d > -20 and d < 210
					local hot = d < 125 or st.spent[set.i * 100 + k]
					if on then
						local flick = if hot then (if sin(t * 38 + b.seed) > -0.5 then 1 else 0.35) else 0.13
						local jag = math.floor(t * (if hot then 11 else 2) + b.seed)
						local r2 = Random.new(jag * 7 + k * 100)
						local top = b.at + UP * 82
						local wx, wz = 0, 0
						local fork = nil
						for j = 1, 12 do -- eight down, and a branch of four that comes to nothing
							if j == 9 then
								if not hot then T.part(b.p[j], T.FAR) T.part(b.p[j + 12], T.FAR) continue end
								top = fork
							elseif j > 9 and not hot then T.part(b.p[j], T.FAR) T.part(b.p[j + 12], T.FAR) continue end
							local pull = if j > 8 then 1 else 0
							wx = clamp(wx + r2:NextNumber(-5, 5) + pull * (if k % 2 == 0 then 4 else -4), -7 - pull * 14, 7 + pull * 14)
							wz = clamp(wz + r2:NextNumber(-5, 5), -7, 7)
							local p = V3(b.at.X + wx, top.Y - r2:NextNumber(9, 19) * (1 - pull * 0.45), b.at.Z + wz)
							if j == 8 then p = V3(b.at.X, b.at.Y - 34, b.at.Z) end
							local n = (p - top).Magnitude + 0.1
							local m = CFrame.lookAt((top + p) / 2, p) * ANG(pi / 2, 0, 0)
							local thin = (if j > 8 then 0.12 else 0.26) * (if hot then 1 else 0.5)
							b.p[j].Size, b.p[j + 12].Size = V3(thin, n, thin), V3(thin * 5, n, thin * 5)
							T.part(b.p[j], m)
							T.part(b.p[j + 12], m)
							b.p[j].Transparency, b.p[j + 12].Transparency = 1 - flick, 1 - flick * 0.2
							top = p
							if j == 3 then fork = p end
						end
						if hot and not b.hot then
							b.hot = true
							flash = max(flash, 0.55)
							C:sound("thunder", b.at, { vol = 0.9, pitch = 0.9 + 0.3 * rng:NextNumber(), rolloff = 400 })
							C:rumble(0.4, 0.2, 0.15)
						end
						if hot and abs(d) < nd then near, nd = b, abs(d) end
					elseif b.on then for _, p in b.p do T.part(p, T.FAR) end end
					b.on = on
				end
				if o.lamp:FindFirstChildOfClass("PointLight") then
					local l = o.lamp:FindFirstChildOfClass("PointLight")
					l.Brightness = if near then 5 * (0.5 + 0.5 * rng:NextNumber()) else 0
					if near then o.lamp.CFrame = CF(near.at) end
				end
			elseif set.kind == "curtain" then
				for _, q in o.l do T.put(q.h, q.cf * CF(1.6 * sin(t * 0.7 + q.k), 1.5 * sin(t * 0.5 + q.k * 2), 1.2 * sin(t * 1.1 + q.k)) * ANG(0, 0.12 * sin(t * 0.8 + q.k), 0)) end
			elseif set.kind == "comets" then
				for k, q in o.l do
					local d = q.q.s - s
					if d > -40 and d < 300 and not st.spent[set.i * 100 + k] then
						local off = q.fr:VectorToWorldSpace(V3(q.q.side * 0.62, 0.7, -0.35) * d)
						local at = q.at + off
						local dir = -(if d >= 0 then off else -off)
						dir = if dir.Magnitude > 0.1 then dir.Unit else -UP
						T.mid(q.h, CF(at) * ANG(t * 5, t * 3, 0))
						T.part(q.tail, CFrame.lookAt(at - dir * 23, at))
						T.part(q.core, CFrame.lookAt(at - dir * 13, at))
						if d < 120 and not q.cry then
							q.cry = true
							C:sound("whoosh", at, { pitch = 1.5, vol = 0.6, rolloff = 300 })
						end
					elseif not q.gone then
						q.gone = d < -40 or st.spent[set.i * 100 + k]
						T.put(q.h, T.FAR)
						T.part(q.tail, T.FAR)
						T.part(q.core, T.FAR)
					end
				end
			end
		end
		dim += (storm - dim) * min(1, dt * 2)
	end

	-- ── loops of sound ──
	local loops = {}
	local function set(name, vol, pitch)
		local h = loops[name]
		if not h then
			h = C:sound(name, nil, { loop = true, vol = 0, group = "Ambience" })
			if not h then return end
			loops[name] = h
			C:keep(function() if h.stop then h:stop(0.4) end end)
		end
		if h.set then h:set({ vol = vol, pitch = pitch }) end
	end

	-- ── flying ──
	local others = {} -- [uid] = last word from them
	C:on("gl_at", function(d)
		local o = others[d.by]
		if not o then
			o = { s = d.s, x = d.x, y = d.y, n = 0 }
			others[d.by] = o
		end
		o.d, o.t = d, C:now()
	end)
	local mine = {} -- the road I drew, for afterwards: { {x, y, on} }
	local lean = 0
	local lastYaw, bank, sendT, kick, taught, idle, speedK, sampleS = nil, 0, 0, 0, 0, 0, 0, 0
	local rootCF = CF()
	bank_ = function() return if mode == "fly" then bank * 0.62 else 0 end
	local wasHold = false
	local puffT = 0
	local seated = 0
	local function events(out, root)
		for _, e in out do
			local what = e[1]
			if what == "star" then
				local h = shown.stars[e[2]]
				if h then
					table.insert(caught, { h = h.h, from = h.at, t = 0 })
					shown.stars[e[2]] = nil
				end
				local n = e[3]
				C:sound("unicorn_chime", nil, { pitch = TUNE[(n - 1) % #TUNE + 1] * 0.9, vol = 0.28 })
				C:rumble(0, 0.22, 0.05)
				if e[4] then
					C:sound("sparkle", nil, { vol = 0.6 })
					C:fx("sparkle", CF((root * CF(0, 9, -14)).Position), { size = 2 })
					if Camera.punchFov then Camera.punchFov(3) end
				end
			elseif what == "leap" then
				C:sound("whoosh", nil, { pitch = 1.1, vol = 0.45 })
				C:sound("unicorn_snort", nil, { vol = 0.35 })
				C:rumble(0.3, 0.1, 0.09)
				if taught < 2 then taught = 2 C:hint(nil) end
			elseif what == "swoop" then
				C:sound("whoosh", nil, { pitch = 0.55, vol = 0.6 + 0.4 * e[2] })
				C:sound("parry", nil, { pitch = 0.7, vol = 0.35 })
				C:rumble(0.4 + 0.5 * e[2], 0.3, 0.18)
				if Camera.punchFov then Camera.punchFov(4 + 6 * e[2]) end
				kick = 1
			elseif what == "road" then C:sound("charge_full", nil, { pitch = 1.3, vol = 0.18 })
			elseif what == "dark" then
				C:sound("wand_fizzle", nil, { vol = 0.8 })
				C:rumble(0.7, 0.5, 0.25)
			elseif what == "dunk" then
				C:sound("splash", nil, { pitch = 0.55, vol = 0.7 })
				C:sound("wind_gust", nil, { vol = 0.6 })
				C:fx("mist", CF((root * CF(0, 2, -14)).Position), { size = 4 })
				C:shake(0.35, 0.4)
				C:rumble(0.6, 0.2, 0.25)
				white = max(white, 0.45)
			elseif what == "cloud" or what == "zap" then
				C:sound("thunder", nil, { vol = if what == "zap" then 1 else 0.6, pitch = if what == "zap" then 1.2 else 1.5 })
				C:sound("unicorn_neigh", nil, { vol = 0.6, pitch = 1.1 })
				C:shake(if what == "zap" then 0.9 else 0.5, 0.5)
				C:rumble(1, 0.8, 0.3)
				if Camera.kick then Camera.kick(-7, rng:NextNumber(-6, 6), rng:NextNumber(-12, 12)) end
				flash = if what == "zap" then 1.6 else 0.8
			elseif what == "near" then C:sound("bolt_pass", nil, { vol = 0.5 })
			elseif what == "back" then
				C:sound("unicorn_chime", nil, { pitch = 0.5, vol = 0.7 })
				C:shake(0.25, 0.4)
				C:rumble(0.8, 0.2, 0.25)
			elseif what == "blow" then
				C:sound("wind_gust", nil, { pitch = 0.6, vol = 1 })
				C:sound("splash", nil, { pitch = 0.5, vol = 1 })
				C:sound("sting_legend", nil, { vol = 0.5 })
				for i = 0, 3 do C:fx("mist", CF((root * CF(0, i * 8, -8 - i * 5)).Position), { size = 4 }) end
				C:fx("sparkle", CF((root * CF(0, 12, -16)).Position), { size = 4 })
				C:rumble(1, 1, 0.5)
				if Camera.punchFov then Camera.punchFov(12) end
			elseif what == "curtain" then
				C:sound("lens", nil, { pitch = 0.9 + 0.12 * e[3], vol = 0.9 })
				C:rumble(0.2, 0.6, 0.18)
				if Camera.punchFov then Camera.punchFov(6) end
				white = max(white, 0.12)
			elseif what == "comet" then
				C:sound("phoenix_rebirth", nil, { vol = 0.5, pitch = 1.3 })
				C:sound("whoosh", nil, { pitch = 0.5, vol = 1 })
				C:rumble(1, 0.8, 0.4)
				C:shake(0.4, 0.5)
				white = max(white, 0.3)
				if Camera.punchFov then Camera.punchFov(14) end
			elseif what == "trip" then
				C:sound("wood_crack", nil, { vol = 0.9 })
				C:sound("unicorn_snort", nil, { vol = 0.7 })
				C:fx("woodchips", CF((root * CF(0, 1, -4)).Position), { size = 2 })
				C:shake(0.6, 0.4)
				C:rumble(0.9, 0.5, 0.25)
				if Camera.kick then Camera.kick(-9, 0, 5) end
				local h = fallen[e[2]]
				if h then T.put(h, h.cf * CF(0, 0, -3.5) * ANG(0.1, 0.35, 0.5)) end
			elseif what == "lift" then C:sound("wind_gust", nil, { vol = 0.5 })
			elseif what == "fell" then C:send("fell", { n = st.n })
			elseif what == "moon" then C:send("done", { n = st.n, all = #lay.stars }) end
		end
		table.clear(out)
	end
	C:on("gl_caught", function() -- somebody else's light
		st.fell, st.L, st.dry = nil, 0.5, 0
		C:sound("revive", nil, { vol = 0.8 })
	end)
	local out = {}
	local function pose(s, x, y, vx, vy, v, roll)
		local f = Sky.at(lay, s)
		local at = Sky.world(lay, s, x, y)
		local dir = f:VectorToWorldSpace(V3(vx, 0, -v)) + UP * vy
		return CFrame.lookAt(at, at + dir) * ANG(0, 0, roll or 0), f, dir
	end
	local function pre(dt)
		if mode ~= "fly" or not lay then return end
		dt = min(dt, 0.08)
		local t = C:now()
		if t < T0 then return end
		seated = min(1, seated + dt / 1.1)
		-- which way
		local f = Sky.at(lay, st.s)
		local lv = f.LookVector
		local yaw0, pitch0 = math.atan2(-lv.X, -lv.Z), math.asin(clamp(lv.Y, -1, 1))
		local ax = Controls.axis and Controls.axis("Move")
		local sx = if ax then ax.X else 0
		local wantYaw = yaw0 - math.atan(st.vx / max(20, st.v)) * 0.9
		local wantPitch = pitch0 + math.atan(st.vy / max(30, st.v)) * 0.55 - 0.13
		local lx, ly = 0, 0
		if Camera.turn and Camera.mode == "play" and type(Camera.yaw) == "number" and type(Camera.pitch) == "number" then
			local off = (wantYaw - Camera.yaw + pi) % (2 * pi) - pi
			local up_ = wantPitch - Camera.pitch
			if seated >= 1 then
				lx, ly = clamp(off / 0.4, -1, 1), clamp(-up_ / 0.4, -1, 1)
				if abs(lx) < 0.12 then lx = 0 end
				if abs(ly) < 0.15 then ly = 0 end
			end
			local turn = if lastYaw then (yaw0 - lastYaw + pi) % (2 * pi) - pi else 0
			lastYaw = yaw0
			local pull = min(1, dt * (if seated < 1 then 5 elseif abs(sx) > 0.1 then 3.4 else 1.7))
			Camera.turn(turn + off * pull, up_ * pull)
		end
		local input = { x = clamp(sx + lx, -1, 1), y = ly, hold = hold }
		local help = Sky.pilot(st, lay)
		if workspace:GetAttribute("NightPilot") then -- tests and pictures
			workspace:SetAttribute("NightS", st.s)
		end
		if workspace:GetAttribute("NightLet") then help.hold = false end
		if workspace:GetAttribute("NightPilot") then input = help hold = help.hold else -- she looks where she is going: up and down is mostly her own business
			input.y = clamp(ly * 1.2 + help.y * (if abs(ly) > 0.3 then 0.25 else 0.8), -1, 1)
			idle = if abs(input.x) > 0.1 then 0 else idle + dt
			if idle > 0.8 then input.x = help.x * 0.45 end
		end
		for uid, o in others do
			local d = o.d
			if d and d.h and t - o.t < 1 and abs(o.s - st.s) < 30 and abs(o.x - st.x) < 7 and abs(o.y - st.y) < 8 then input.friend = true end
			local gap = st.x - o.x
			if d and abs(o.s - st.s) < 11 and abs(gap) < 6 and abs(o.y - st.y) < 6 then st.vx += (if gap > 0 or (gap == 0 and uid < C.uid) then 1 else -1) * (6 - abs(gap)) * 9 * dt end -- shoulder to shoulder, not through each other
		end
		local n = max(1, math.ceil(dt * 60))
		for _ = 1, n do Sky.step(st, lay, input, w, dt / n, out) end
		bank += (clamp(-st.vx * 0.014, -0.5, 0.5) - bank) * min(1, dt * 6)
		local cf, _, dir = pose(st.s, st.x, st.y, st.vx, st.vy, st.v, bank)
		rootCF = cf
		local q = mount(C.uid)
		q.vals.Glow = 0.12 + 1.15 * st.L + (if st.comet > 0 then 0.6 else 0)
		q.light.Brightness, q.light.Range = 0.4 + 2.4 * st.L + 0.9 * (if st.hold then 1 else 0), 20 + 14 * st.L
		q.light.Color = hex("#dcecff"):Lerp(color, 0.4)
		cf = carry(q, cf, st.on, st.vy, dt)
		show(q, cf, "bolt", clamp(st.v * 0.52, 18, 34) * (0.94 + 0.09 * math.noise(t * 0.6, 3)), t, dt, st.vy)
		if workspace:GetAttribute("NightPilot") then workspace:SetAttribute("NightRoot", q.cf) workspace:SetAttribute("NightHold", st.hold) end
		local me = C:me()
		if me then
			-- a rider goes with her a little late, and up when she goes up
			local ph = (q.rig.mem.ph or 0) * 2 * pi
			local amp = (1 - (q.w or 0)) * clamp(st.v / 60, 0.5, 1.1)
			q.amp, q.ph = amp, ph
			q.lag = (q.lag or 0) + (q.dip - (q.lag or 0)) * min(1, dt * 11)
			local eye = (cf * CF(SEAT + V3(0.05 * sin(ph + 0.6) * amp, 0.2 * sin(ph * 2 - 1.1) * amp + 0.35 * (q.w or 0), -0.13 * sin(ph - 0.9) * amp))).Position + UP * (q.lag - q.dip)
			local to = CF(eye - UP * 1.6)
			if seated < 1 then
				C.from = C.from or me.Position
				local k = seated * seated * (3 - 2 * seated)
				to = CF(C.from:Lerp(to.Position, k) + UP * 3.5 * sin(k * pi))
			end
			me.CFrame = CFrame.lookAt(to.Position, to.Position + dir * FLAT)
		end
		events(out, cf)
		sendT -= dt
		if sendT <= 0 and #order > 1 then
			sendT = 0.09
			C:send("at", { s = st.s, x = st.x, y = st.y, vx = st.vx, vy = st.vy, v = st.v, h = st.hold, L = st.L })
		end
	end
	RunService:BindToRenderStep("NightSky", Enum.RenderPriority.Camera.Value - 1, function(dt)
		local ok, err = pcall(pre, dt)
		if not ok and C.preWarned ~= err then
			C.preWarned = err
			warn("[NightSky] " .. tostring(err))
		end
	end)
	C:keep(function() RunService:UnbindFromRenderStep("NightSky") end)
	local function ahead(o, d) -- a point on somebody's road, d studs in front of her feet
		local k = d / max(24, o.v)
		return Sky.world(lay, o.s + d, o.x + o.vx * k, o.y + o.vy * k - 0.12)
	end
	local function roadFor(uid, o, grow, dt)
		local r = roads[uid] or road(uid, if small then 22 else 36, hex(({ "#ffd08a", "#a8ffd2", "#ffb3d9", "#bfe4ff" })[(table.find(order, uid) or 1) % 4 + 1]))
		r.k = clamp((r.k or 0) + (if grow then dt * 7 else -dt * 5), 0, 1)
		if grow then
			r.last = r.last or o.s
			while o.s - r.last > LEN do
				local back = (o.s - r.last - LEN) / max(24, o.v)
				local b = { Sky.world(lay, r.last + LEN, o.x - o.vx * back, o.y - o.vy * back - 0.12), BEDW / 2, u = r.last + LEN }
				if r.b then commit(r, r.b, b) end
				r.b = b
				r.last += LEN
			end
		else r.last, r.b = nil, nil end
		local n = FRONT * r.k
		local prev = { ahead(o, 0), BEDW / 2, u = o.s }
		if r.b then prev = { r.b[1], r.b[2], side = r.b.side, u = r.b.u } end
		for i = 1, FRONT do
			if i <= n + 0.5 and (grow or r.k > 0.3) then
				local p = { ahead(o, i * LEN), BEDW / 2 * (1 - 0.94 * (i / FRONT) ^ 2.4), u = o.s + i * LEN }
				laySeg(r.segs[i], prev, p)
				prev = p
			else hideSeg(r.segs[i]) end
		end
		return r
	end
	C:frame(function(dt, t)
		dt = min(dt, 0.1)
		if mode == "ground" and glade then
			local cam = workspace.CurrentCamera
			if cam then moonDir = (glade.Rotation * V3(0.16, 0.42, -0.9)).Unit water(t, true) moonAt(cam.CFrame.Position + (glade * V3(0.16, 0.42, -0.9)).Unit * 210, (glade * V3(0.16, 0.42, -0.9)).Unit, 13) end
		end
		if mode ~= "fly" or not lay or t < T0 then return T.flush() end
		field(st.s, t, dt)
		wonders(st.s, t, dt)
		-- my road
		local r = roadFor(C.uid, st, st.hold and not st.back, dt) -- on the whale's back there is no road: the whale is the road
		local low = clamp(st.L / 0.25, 0, 1)
		local flick = if low < 1 then 0.5 + 0.5 * sin(t * (30 - 14 * low)) else 1
		for i = 1, FRONT do
			local s = r.segs[i]
			for j, p in s do p.Transparency = 1 - (1 - THREAD[j].t) * (0.3 + 0.7 * low) * flick end
			if HAZE[s] then HAZE[s].i.ImageTransparency = 1 - 0.5 * (0.2 + 0.8 * low) * flick end
		end
		-- the others
		for uid, o in others do
			local d = o.d
			local age = min(0.4, t - o.t)
			local k = min(1, dt * 7)
			o.s += (d.s + d.v * age - o.s) * k
			o.x += (d.x + d.vx * age - o.x) * k
			o.y += (d.y + d.vy * age - o.y) * k
			o.vx, o.vy, o.v = d.vx, d.vy, d.v
			local cf = pose(o.s, o.x, o.y, o.vx, o.vy, o.v, clamp(-o.vx * 0.014, -0.5, 0.5))
			local q = mount(uid)
			q.vals.Glow = 0.2 + 1.1 * d.L
			show(q, carry(q, cf, d.h or o.s < Sky.LEAVE, o.vy, dt), "bolt", clamp(d.v * 0.52, 18, 34) * (0.94 + 0.09 * math.noise(t * 0.6, uid % 97)), t, dt, o.vy)
			local on = false
			for _, set in lay.sets do
				if set.kind == "whale" and o.s >= set.s0 and o.s < set.s1 then
					local h = Sky.back(set, o.s, o.x)
					on = h ~= nil and abs(o.y - h) < 1.5
				end
			end
			roadFor(uid, o, d.h and not on, dt)
			local b = rootOf(uid)
			if b then b.CFrame = CFrame.lookAt((cf * CF(0, 8.4, 1.6)).Position, (cf * CF(0, 8.4, -8)).Position) end
			if d.h and abs(o.s - st.s) < 30 and abs(o.x - st.x) < 7 and not o.told then
				o.told = true
				C:sound("unicorn_chime", nil, { pitch = 0.75, vol = 0.8 })
				C:rumble(0.2, 0.5, 0.2)
			end
		end
		-- out through the clouds
		local cloud = ss(430, 505, st.s) * (1 - ss(560, 640, st.s))
		white = max(cloud * 0.42, white - dt * 1.4)
		if st.s > 400 then
			sea(rootCF.Position)
			seaCards(rootCF.Position)
		end
		airCards(bank * 0.62)
		if st.s > 545 and not C.out then
			C.out = true
			C:sound("sting_legend", nil, { vol = 0.7 })
			C:sound("unicorn_neigh", nil, { vol = 0.7 })
		end
		-- the moon gets nearer
		local cam = workspace.CurrentCamera
		if cam then
			local m = lay.moon.Position + lay.moon.LookVector * 40
			local v = m - cam.CFrame.Position
			local dist = max(1, v.Magnitude)
			moonDir = v.Unit
			water(t, st.s < 260)
			local R = max(150, dist * 0.052)
			local dd = min(dist, 440)
			moonAt(cam.CFrame.Position + v.Unit * dd, v.Unit, R * dd / dist)
			if Camera.mode == "play" then -- the head of somebody on a horse: it nods with the stride, leans late, and drops when she lands
				local q = rigs[C.uid]
				local amp, ph = q and q.amp or 0, q and q.ph or 0
				lean += (bank * 0.62 - lean) * min(1, dt * 5)
				local nod = 0.017 * sin(ph - 1.3) * amp + 0.006 * sin(ph * 2) * amp + 0.045 * (q and q.lag or 0)
				cam.CFrame *= ANG(nod, 0.006 * sin(ph * 0.5 + 0.4) * amp, lean + 0.011 * sin(ph + 0.5) * amp + 0.008 * math.noise(t * 0.7, 9))
			end
			white = max(white, ss(lay.total - 260, lay.total - 25, st.s) * 0.95)
		end
		speedK += (clamp((st.v - 34) / 56, 0, 1) - speedK) * min(1, dt * 4)
		if Camera.setFov then Camera.setFov("sky", 4 + 17 * speedK + (if st.hold then 0 else 3)) end
		set("amb_wind", 0.18 + 0.75 * speedK, 0.8 + 0.7 * speedK)
		-- hoofs
		puffT -= dt
		if puffT < 0 and st.on then
			puffT = 0.2
			C:sound("bench_thump", nil, { vol = if st.hold then 0.1 else 0.3, pitch = if st.hold then 2.4 else 1.2 })
			C:rumble(0.07, 0, 0.04)
			C:fx(if st.s < Sky.LEAVE then "splash" else "sparkle", CF((rootCF * CF(0, 0.2, -7)).Position), { size = if st.s < Sky.LEAVE then 0.9 else 0.7, small = true })
			for i, set in lay.sets do
				local o = st.back and set.kind == "whale" and shown.set[set.i]
				if o and o.base then
					o.lit = o.lit or {}
					for j = 1, if small then 2 else 4 do
						o.n = (o.n or 0) % (if small then 10 else 22) + 1
						local q = o.lit[o.n]
						if not q then q = { h = T.make("night_star", 1.5, { color = "#dff0ff" }), size = 1.5 } o.lit[o.n] = q end
						q.t, q.a = t + 0.04 * j, math.random() * pi
						local p = o.base:PointToObjectSpace((rootCF * CF((math.random() - 0.5) * 20, 0, -5 - math.random() * 22)).Position)
						q.p = V3(p.X, 15.6 * math.sqrt(max(0.02, 1 - (p.Z / Sky.HALF) ^ 2)) * math.sqrt(max(0.05, 1 - (p.X / 15.5) ^ 2)) - 0.9, p.Z)
					end
				end
			end
		end
		if st.s < Sky.JOIN then -- on the grass: let go in front of the first tree and you know the whole game
			local q = lay.logs[1]
			if q and not C.toldLog and st.s > q.s - 62 then
				C.toldLog = true
				C:hint("Cast", if st.hold then "Let go" else "Hold")
				C:after(1.6, function() C:hint(nil) end)
			end
		elseif taught == 0 and st.s > 60 and not st.hold then taught = 1 C:hint("Cast", "Hold") elseif taught == 1 and st.hold then taught = 1.5 C:hint(nil) elseif taught == 1.5 and st.s > 760 then taught = 1.7 C:hint("Cast", "Let go") C:after(3, function() if taught < 2 then C:hint(nil) end end) end
		-- the line of it
		if st.s - sampleS > 60 then
			sampleS = st.s
			table.insert(mine, { st.s, st.x, st.y, st.hold })
		end
		T.flush()
	end)
	C:on("gl_ride", function(d)
		if mode ~= "ground" then return end
		order, T0 = d.order, d.t0
		lay = Sky.course(d.seed, d.cf, { easy = d.easy, water = d.water, run = d.run })
		st = Sky.new(lay)
		sampleS = 0
		for i, q in lay.logs do -- three trees that came down in the last storm
			local h = T.make("log_real", 1.3 + 0.12 * (i % 2))
			local g = Draw.ground(Sky.world(lay, q.s, 0, 6))
			T.put(h, CF(g + UP * -0.2) * Sky.at(lay, q.s).Rotation * ANG(0, 0.12 * (i - 2) + pi * (i % 2), 0))
			fallen[i] = h
		end
		startStars()
		for i, u in order do
			mount(u)
			if u == C.uid then st.x = (i - (#order + 1) / 2) * 9 end
		end
		for _, r in roads do for _, s in r.segs do hideSeg(s) end end
		mode = "fly"
		C:hint(nil)
		if d.cf then local v = d.cf.LookVector if Camera.face and C.late then pcall(Camera.face, v) end end
	end)
	C:every(0.3, function()
		local map = workspace:FindFirstChild(C.area or "Area_glade")
		local mk = map and map:FindFirstChild("Markers")
		local a, b = mk and mk:FindFirstChild("Arrive1"), mk and mk:FindFirstChild("Pool")
		if not (a and b) then return nil end
		glade = CFrame.lookAt(V3(b.Position.X, 0, b.Position.Z), V3(b.Position.X, 0, b.Position.Z) + (b.Position - a.Position) * FLAT).Rotation + b.Position
		return false
	end)
	C:keep(C:grab({ "Cast" }, function(_, down)
		hold = down
		if mode == "ground" and down then
			C:gesture("flick", 0.8)
			C:sound("charge", nil, { vol = 0.5 })
		end
	end))

	-- ── the moon is water ──
	C:on("gl_moon", function(d)
		if mode == "moon" then return end
		if not lay or not glade then return end
		mode = "moon"
		hold = false
		C:hint(nil)
		if Camera.setFov then Camera.setFov("sky", nil) end
		for _, o in shown.set do closeSet(o) end
		for k, h in shown.stars do T.free(h.h) shown.stars[k] = nil end
		shown.clouds, shown.puffs = {}, {}
		clearSea()
		for _, r in roads do for _, s in r.segs do hideSeg(s) end end
		dim = 0
		local q0 = if d.short then 8.2 else 0
		local M0 = CF(lay.moon.Position + UP * 400) * lay.up.Rotation -- a quiet place
		local floor_, deep = nil, nil
		local rings = {}
		if not d.short then
			deep = C:part({ Shape = Enum.PartType.Cylinder, Size = V3(1, 1500, 1500), CFrame = M0 * CF(0, -5, 0) * ANG(0, 0, pi / 2), Color = hex("#8fa6d6"), Material = Enum.Material.SmoothPlastic })
			floor_ = C:part({ Shape = Enum.PartType.Cylinder, Size = V3(0.4, 1500, 1500), CFrame = M0 * CF(0, -0.2, 0) * ANG(0, 0, pi / 2), Color = hex("#dfe8fb"), Material = Enum.Material.Glass, Transparency = 0.35, Reflectance = 0.25 })
		end
		local function ring(at, r0, r1, time)
			local r = { at = at, r0 = r0, r1 = r1, t = 0, time = time, p = {} }
			for i = 1, 28 do r.p[i] = C:part({ Size = V3(1, 0.08, 0.16), Material = Enum.Material.Neon, Color = WHITE, Transparency = 1, CFrame = T.FAR }) end
			table.insert(rings, r)
		end
		-- the road you drew goes up among the stars as you drew it, and then it folds itself into her: one line, nose to tail and round
		local fig = { p = {}, stars = {}, n = 0 }
		do
			local HER = { -- a running unicorn in one stroke, 0..100 each way
				{ 0, 47, 1 }, { 6, 56 }, { 14, 60, 1 }, { 20, 58 }, { 30, 61, 1 }, { 42, 58 }, { 53, 60, 1 }, { 60, 71 }, { 67, 83, 1 }, { 71, 92, 1 }, { 73, 85 }, { 90, 108, 1 }, { 77, 82 }, { 81, 77 }, { 88, 70, 1 }, { 87, 65 }, { 81, 66 }, { 75, 70 }, { 71, 63 }, { 69, 53, 1 },
				{ 78, 49 }, { 88, 46, 1 }, { 87, 35 }, { 83, 27, 1 }, { 84, 36 }, { 82, 42 }, { 70, 42 }, { 64, 40, 1 }, { 72, 30 }, { 76, 19 }, { 85, 13, 1 }, { 74, 16 }, { 67, 28 }, { 58, 38 }, { 44, 38 }, { 34, 40, 1 }, { 26, 32 }, { 14, 27, 1 }, { 4, 15 }, { -6, 11, 1 },
				{ 3, 19 }, { 9, 30 }, { 19, 40 }, { 22, 43 }, { 20, 33 }, { 12, 19, 1 }, { 5, 5, 1 }, { 15, 20 }, { 25, 35 }, { 24, 46 }, { 14, 53, 1 }, { 6, 50 }, { -4, 41 }, { -12, 40, 1 },
			}
			local road_ = {}
			for i, m in mine do
				local at = lay.up:PointToObjectSpace(Sky.world(lay, m[1], m[2], m[3]))
				road_[i] = V3((m[1] / lay.total - 0.5) * 96, 34 + clamp(at.X * 0.05, -26, 26) + m[3] * 0.16, 0)
			end
			if #road_ >= 3 and not d.short then
				fig.n = #HER
				for i, q in HER do
					local k = (i - 1) / (#HER - 1) * (#road_ - 1) + 1
					local a, c = road_[math.floor(k)], road_[min(#road_, math.floor(k) + 1)]
					fig.p[i] = { a = a:Lerp(c, k % 1), b = V3((q[1] - 42) * 0.58, 6 + q[2] * 0.5, 0), k = (i - 1) / (#HER - 1), h = if q[3] then T.make("night_star", if i == 12 then 8 else 4.6) else nil }
					if i > 1 then fig.p[i].l = C:part({ Size = V3(0.34, 0.34, 1), Material = Enum.Material.Neon, Color = color:Lerp(WHITE, 0.4), Transparency = 1, CFrame = T.FAR }) end
				end
			end
		end
		local function figure(base, k, fold, t) -- k: how much of the line there is; fold 0..1: road to unicorn
			local last = nil
			for i, q in fig.p do
				local f = ss(0, 1, fold * 1.6 - q.k * 0.6)
				local at = base * (q.a:Lerp(q.b, f) + V3(0, 0, 9 * sin(f * pi)))
				if q.k <= k then
					if q.l and last then
						q.l.Size = V3(0.34, 0.34, max(0.1, (at - last).Magnitude))
						T.part(q.l, CFrame.lookAt((at + last) / 2, at + V3(0, 0.001, 0)))
						q.l.Transparency = 0.12 + 0.2 * (0.5 + 0.5 * sin(t * 2.2 - q.k * 16))
					end
				elseif q.l then T.part(q.l, T.FAR) end
				if q.h then T.mid(q.h, if q.k <= k then CF(at) * ANG(0, t * 0.5 + i, 0) else T.FAR) end
				last = at
			end
		end
		local pool = glade.Position
		local g0 = CF(V3(pool.X, pool.Y, pool.Z)) * glade.Rotation
		local mi = table.find(order, C.uid) or 1
		local bankAt = Draw.ground((g0 * CF((mi - (#order + 1) / 2) * 10, 6, 47)).Position)
		local face = glade.Rotation
		local start = rootCF
		local function rider(i, u) -- where unicorn i is
			local x = (i - (#order + 1) / 2) * 11
			if u < 10 and not d.short then
				local k = ss(0, 1, (u - 0.2) / 4)
				return M0 * CF(x, 0, 52 * (1 - k)), if k < 0.96 then "walk" elseif u > 4.3 then "bow" else "idle", 13 * (1 - k)
			end
			if u < 11.2 then
				if d.short then -- down, all the way
					local k = clamp((u - 8.2) / 3, 0, 1)
					local p0, p1 = start.Position, (g0 * CF(x, -4, 0)).Position
					return CF(p0:Lerp(p1, k * k)) * face * ANG(-0.7, k * 5, k * 3), "bolt", 12
				end
				local k = (u - 10) / 1.2
				return M0 * CF(x, -46 * k * k, 0) * ANG(-0.9 * k, 0, 0), "bolt", 10
			end
			local k = clamp((u - 11.2) / 2.3, 0, 1)
			k = k * (1.18 - 0.18 * k) -- fast out of the water, and it takes the speed off
			local p1 = (g0 * CF(x * 0.6, -9, -6)).Position
			local p2 = Draw.ground((g0 * CF((i - (#order + 1) / 2) * 10, 6, 40)).Position)
			local at = p1:Lerp(p2, k) + UP * 4 * 13 * k * (1 - k)
			if k < 1 then return CF(at) * face * ANG(0, pi, 0) * ANG(0.6 * (0.5 - k), 0, 0), "bolt", 20 end
			local z = ss(13.9, 15.6, u)
			return CF(p2:Lerp((CF(p2) * face * CF(-4.2, 0, 1.5)).Position, z)) * face * ANG(0, pi + 0.95 * z, 0), if z >= 1 then "touch" else "idle", 0
		end
		local handle = nil
		local function view(u)
			local cf = rider(mi, u)
			local eye = (cf * CF(SEAT)).Position
			local look
			if u < 10 and not d.short then
				look = (M0 * CF(0, 4 + 24 * ss(6.4, 7.8, u), -60 - 30 * ss(6.4, 7.8, u))).Position
				return CFrame.lookAt(eye, look), 74 + 8 * ss(6.6, 8, u)
			elseif u < 11.2 then return CFrame.lookAt(eye, eye + cf.LookVector * 5 - UP * 3, UP) * ANG(0, 0, (u - 10) * 0.6), 84 end
			local stand = bankAt + UP * 4.6
			local k = ss(12.3, 14, u)
			local p = eye:Lerp(stand, k) + (cf.RightVector * 7 * (if cf:PointToObjectSpace(stand).X < 0 then -1 else 1) + UP * 2.2) * sin(k * pi) -- off over her shoulder, not through her neck
			local fwd = (eye + (face * V3(0, 0, 1)) * 30 - UP * 2) -- out of the pool, towards the bank
			local her = (cf * CF(0, 7.6, -4)).Position
			local up2 = (g0 * CF(0, 36, -46)).Position
			look = fwd:Lerp(her, ss(12.2, 13.1, u))
			look = look:Lerp(up2, ss(16.4, 17.6, u) * (1 - ss(19.2, 20, u) * 0.75))
			if (look - p).Magnitude < 1 then look = p + face * V3(0, 0, -1) end
			return CFrame.lookAt(p, look), 80 - 8 * k
		end
		local END = if d.short then 16.3 else 20.4
		if Camera.cutscene then
			handle = Camera.cutscene(function() return view(clamp(C:now() - d.t0 + q0, q0, 21)) end, { hold = true, blend = 0.01, sway = 0.35 })
			C:keep(function() if handle then handle.stop() end end)
		end
		local fired = {}
		local function once(k, u, at, fn)
			if u >= at and not fired[k] then
				fired[k] = true
				if u < at + 1.5 then fn() end
			end
		end
		C:frame(function(dt, t)
			local u = t - d.t0 + q0
			dt = min(dt, 0.1)
			for i, id in order do
				local cf, anim, sp = rider(i, u)
				local q = mount(id)
				q.vals.Glow = 1.1
				q.light.Brightness = if u > 12 then 0.7 else 1.6
				q.look = if u > 13.6 and id == C.uid then bankAt + UP * 4.5 else nil
				-- her feet go as fast as the ground does, whatever I meant them to do
				local went = q.was and (cf.Position - q.was.Position).Magnitude / max(dt, 0.005) or sp
				q.was = cf
				if went > 60 then went = sp end
				q.go = (q.go or went) + (went - (q.go or went)) * min(1, dt * 8)
				if anim == "walk" and q.go < 1.2 then anim = "idle" end
				q.o = if u > 9.9 and u < 13.5 then cf.Rotation else (q.o or cf.Rotation):Lerp(cf.Rotation, 1 - exp(-dt * 5))
				local air = u > 11.2 and u < 13.4
				if air then q.w = min(1, (q.w or 0) + dt * 5) else q.w = max(0, (q.w or 0) - dt * 4) end
				if u >= 13.5 and not q.landed and u < 14.5 then q.landed, q.dv, q.dip = true, -9, 0 end
				q.dv, q.dip = (q.dv or 0) + (-(q.dip or 0) * 110 - (q.dv or 0) * 13) * dt, clamp((q.dip or 0) + (q.dv or 0) * dt, -1, 0.4)
				cf = q.o + cf.Position + UP * q.dip
				show(q, cf, anim, if anim == "bolt" then sp else q.go, t, dt, if air then 26 - 23 * (u - 11.2) else nil)
				local b = rootOf(id)
				if b and id ~= C.uid and u < END then b.CFrame = cf * CF(0, 8.4, 1.6) end
			end
			if not d.short then
				once("quiet", u, 0.3, function()
					C:sound("hushed_reveal", nil, { vol = 0.5 })
					C:sound("unicorn_chime", nil, { pitch = 0.5, vol = 0.6 })
				end)
				for k = 1, 7 do
					once("step" .. k, u, 0.5 + k * 0.5, function()
						ring((rider(mi, u) * CF(if k % 2 == 0 then 0.6 else -0.6, 0.06, -7)).Position, 0.3, 7, 2.2)
						C:sound("wisp", nil, { pitch = TUNE[(k - 1) % 5 + 1], vol = 0.35 })
						C:rumble(0.05, 0.1, 0.05)
					end)
				end
				once("touch", u, 5.7, function()
					local at = (rider(mi, u) * CF(0, 0.06, -9)).Position
					for k = 0, 3 do C:after(k * 0.28, function() ring(at, 0.5, 90 - k * 12, 4.5) end) end
					C:sound("bell_silver", nil, { pitch = 0.6, vol = 0.9 })
					C:sound("reveal_good", nil, { vol = 0.6, pitch = 0.8 })
					C:rumble(0.3, 0.8, 0.5)
				end)
			end
			once("fold", u, 7.3, function()
				if d.short then return end
				C:sound("phoenix_rebirth", nil, { pitch = 0.7, vol = 0.45 })
				C:sound("unicorn_chime", nil, { pitch = 0.75, vol = 0.8 })
			end)
			once("through", u, 10, function()
				C:sound("splash", nil, { pitch = 0.6, vol = 1 })
				C:sound("whoosh", nil, { pitch = 0.4, vol = 1 })
				C:rumble(0.8, 0.8, 0.4)
			end)
			once("out", u, 11.2, function()
				C:sound("splash", nil, { pitch = 0.8, vol = 1 })
				C:sound("unicorn_neigh", nil, { vol = 0.8 })
				for i = -2, 2 do C:fx("splash", CF((g0 * CF(i * 3, 0.2, -2)).Position), { size = 4 }) end
				C:shake(0.5, 0.6)
				C:rumble(1, 0.7, 0.4)
				if floor_ then floor_:Destroy() deep:Destroy() floor_ = nil end
			end)
			once("bank", u, 13.5, function() C:sound("slam", nil, { vol = 0.4, pitch = 1.4 }) C:fx("splash", CF(bankAt), { size = 1.5 }) end)
			once("nose", u, 15, function()
				C:sound("unicorn_snort", nil, { vol = 0.6 })
				if not d.short then
					C:sound("heal", nil, { vol = 0.7 })
					C:fx("sparkle", CF((rider(mi, u) * CF(0, 6.5, -6)).Position), { size = 1.4 })
				end
				C:rumble(0.15, 0.3, 0.5)
			end)
			white = if u < 1.3 and not d.short then 1 - ss(0.1, 1.3, u) elseif u > 10.6 and u < 11.8 then 1 - abs(u - 11.15) / 0.6 else 0
			for i = #rings, 1, -1 do
				local r = rings[i]
				r.t += dt / r.time
				if r.t >= 1 then
					for _, p in r.p do p:Destroy() end
					table.remove(rings, i)
				else
					local e = 1 - (1 - r.t) ^ 2
					local R = r.r0 + (r.r1 - r.r0) * e
					for j, p in r.p do
						local a = j / #r.p * 2 * pi
						p.Size = V3(2 * pi * R / #r.p * 1.04, 0.06, 0.14 + 0.25 * R / 40)
						p.Transparency = 0.25 + 0.75 * r.t
						T.part(p, CF(r.at + V3(cos(a) * R, 0, sin(a) * R)) * ANG(0, -a + pi / 2, 0))
					end
				end
			end
			if u < 11.2 and not d.short then figure(M0 * CF(0, 0, -84), ss(5.9, 7.2, u) * 1.001 - 0.0005, ss(7.3, 9.3, u), t) else figure(g0 * CF(17, 12, -46), if u > 11.2 then 1 else -1, 1, t) end
			if not d.short and u > 15.2 and Rig.def("night_lock") then -- a hair, out of her mane, into your hand
				C.hair = C.hair or T.make("night_lock", 0.62, { light = { k = "#dfeaff", r = 9, b = 1.4 } })
				local cf = view(min(u, 20))
				local k = ss(15.2, 17, u)
				local from = (rider(mi, u) * CF(0.4, 7.2, -3)).Position
				local palm = (cf * CF(0.62, -0.95, -2)).Position
				if u > END then
					local o, f = C:eye()
					palm = CFrame.lookAt(o, o + f):PointToWorldSpace(V3(0.62, -0.95, -2))
				end
				T.put(C.hair, CF(from:Lerp(palm, k) + UP * 1.2 * sin(k * pi)) * ANG(0, t * 0.5, 0) * CF(0, 0.93, 0) * ANG(0.09 * sin(t * 1.3) + 0.5 * sin(k * pi), 0, 0.12 * sin(t * 0.9 + 1)) * CF(0, -0.93, 0)) -- it hangs from its knot and swings
			end
			local cam = workspace.CurrentCamera
			if cam then
				if u > 11.2 or d.short then
					local dir = (glade.Rotation * V3(0.5, 0.62, -0.78)).Unit
					moonAt(cam.CFrame.Position + dir * 230, dir, 14)
					moonDir = dir
					water(t, true)
				else moon.off() end
			end
			if u > END and handle then
				handle.stop()
				handle = nil
				if Camera.face then pcall(Camera.face, face * V3(0, 0, -1)) end
				lay.over = true
			end
			T.flush()
		end)
	end)
end
