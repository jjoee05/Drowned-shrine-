--!nonstrict
-- The Dragon, the part you see and feel. Owner: nights. Rules and truth: server/Missions/dragon. Casting, warding and dodging are client/Combat's; the ride is shared/night_dragon and this file.
--   the sweep: which side it starts from, how far it goes, and the cool dark behind every rock that will hold · rocks that glow, and burst · breath that follows its teeth · lanes of fire you can read on a small screen
--   the light in its chest, and a note that says now · the plate coming off in heavy pieces · and its back: one button, tap to its heart, hold when it looks round
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Ride = require(RS:WaitForChild("Shared").night_dragon)
local Ids = require(RS.Shared.gen.AssetIds)
local Things = require("./_things")
local Clouds = require("./_clouds")
local Moon = require("./_moon")
local V3, CF, ANG, FLAT, UP = Vector3.new, CFrame.new, CFrame.Angles, Vector3.new(1, 0, 1), Vector3.yAxis
local sin, cos, min, max, clamp, pi, exp = math.sin, math.cos, math.min, math.max, math.clamp, math.pi, math.exp
local function sib(name)
	local ok, m = pcall(require, "../" .. name)
	return ok and type(m) == "table" and m or nil
end
local function hex(s) return Color3.fromHex(s) end
return function(C)
	local Draw = C.Draw
	local kind, tint, color = "cinder", Color3.fromHex("#ff7a2a"), "#ff7a2a"
	C:on("dr_type", function(d)
		kind, color, tint = d.type, d.color, Color3.fromHex(d.color)
	end)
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

	local WOUND = V3(0, 10.6, -12.2)
	local T = Things(C)
	local Break = require("./_break")(C, function(m, k) return T.make(m, k) end, function(h, cf) T.mid(h, cf) end, function(h) T.free(h) end)
	local FX = sib("FX")

	-- ───────── the rocks, and the fire they are for ─────────
	local rocks, sweep, marks, lamps = {}, nil, {}, {}
	local function group(name)
		local map = workspace:FindFirstChild(C.area or "Area_mountain")
		return name and map and map:FindFirstChild(name, true)
	end
	C:on("dr_rocks", function(d)
		for i, k in d.rocks do
			local old = rocks[i]
			rocks[i] = { at = k.at, r = k.r, out = k.out, name = k.name, heat = old and old.heat or 0, want = if k.hot > 0 then 1 else 0, glow = old and old.glow, tint = old and old.tint }
		end
	end)
	C:on("dr_hot", function(d)
		local k = rocks[d.i]
		if not k then return end
		k.want = 1
		C:sound("bench_crack", k.at, { pitch = 0.5, vol = 0.8 })
		C:fx("dust", CF(k.at + V3(0, 5, 0)), { size = 2 })
	end)
	C:on("dr_burst", function(d)
		local k = rocks[d.i]
		if not k then return end
		k.out, k.want, k.heat = true, 0, 0
		if k.glow then k.glow.light.Brightness, k.glow.sheet.ImageTransparency = 0, 1 end
		local g = Draw.ground(k.at + V3(0, 14, 0), 6, 40)
		local away = if sweep then ((k.at - sweep.from) * FLAT).Unit * 12 else Vector3.zero
		for j = 1, if C.small then 1 else 3 do Break.burst("rock", g + V3(0, 1.5 + j * 1.6, 0), away, g.Y) end
		for j = 0, 3 do C:fx("dust", CF(g + V3(cos(j * 1.6) * 4, 2, sin(j * 1.6) * 4)), { size = 4 }) end
		C:fx("embers", CF(g + V3(0, 3, 0)), { size = 3, time = 1 })
		local me = C:me()
		local near = me and clamp(1.2 - (me.Position - k.at).Magnitude / 60, 0.15, 1) or 0.3
		C:shake(0.8 * near, 0.7)
		C:rumble(0.9 * near, 0.5 * near, 0.3)
		C:sound("slam", k.at, { pitch = 0.8 })
	end)
	C:frame(function(dt) -- heat goes in quickly and comes out slowly
		for _, k in rocks do
			k.heat += (k.want * 0.75 + (k.lick or 0) - k.heat) * min(1, dt * (if (k.lick or 0) > 0 then 9 else 0.9))
			k.lick = max(0, (k.lick or 0) - dt * 3)
			if k.heat > 0.02 and not k.out then
				if not k.glow then
					local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(k.at + V3(0, 3, 0)) })
					local l = Instance.new("PointLight")
					l.Color, l.Range, l.Shadows, l.Brightness = hex("#ff5a1e"), 18, false, 0
					l.Parent = p
					local g, im = Instance.new("BillboardGui"), Instance.new("ImageLabel")
					g.Name, g.LightInfluence, g.MaxDistance, g.Size = "fx_glow", 0, 400, UDim2.fromScale(k.r * 4.4, k.r * 3)
					im.BackgroundTransparency, im.Size, im.ImageColor3, im.ImageTransparency = 1, UDim2.fromScale(1, 1), hex("#ff4a14"), 1
					if Ids.images and Ids.images.fx_glow then im.Image = "rbxassetid://" .. string.format("%.0f", Ids.images.fx_glow) end
					im.Parent, g.Parent = g, p
					k.glow = { light = l, sheet = im }
				end
				k.glow.light.Brightness = 3.4 * k.heat
				k.glow.sheet.ImageTransparency = 1 - 0.5 * k.heat
				if not k.tint then
					local g = group(k.name)
					k.tint = {}
					for _, p in g and g:GetDescendants() or {} do if p:IsA("BasePart") and p.Transparency < 1 then table.insert(k.tint, { p = p, c = p.Color }) end end
				end
				for _, q in k.tint do q.p.Color = q.c:Lerp(hex("#c23a12"), clamp(k.heat, 0, 1) * 0.7) end
			end
		end
	end)
	local cracks = {} -- cracks: { h, cf, k open 0..1, want, gone }
	C:frame(function(dt) -- they break up through the floor, and close again under it
		for n = #cracks, 1, -1 do
			local q = cracks[n]
			local to = if q.gone then 0 else q.want
			if q.k ~= to then
				q.k = if to > q.k then min(to, q.k + dt * 7) else max(to, q.k - dt * 1.6)
				T.put(q.h, q.cf * CF(0, -0.75 * (1 - q.k) ^ 2, 0))
				if q.light then q.light.Brightness = 2.6 * q.k end
			end
			if q.gone and q.k <= 0 then
				table.remove(cracks, n)
				T.free(q.h)
				if q.lamp then q.lamp:Destroy() end
			end
		end
	end)
	local function wipe()
		for _, q in cracks do q.gone = true end
		for _, p in marks do Draw.fade(p, 0.3) end
		for _, p in lamps do p:Destroy() end
		table.clear(marks)
		table.clear(lamps)
	end
	C:keep(wipe)
	local function onFloor(p) return (Draw.ground(p + V3(0, 6, 0), 4, 24)) + V3(0, 0.14, 0) end
	local fillK, fillL, stopFill = 0, nil, nil
	-- hit it while it breathes in: every blow goes up a note, and the light in its chest swells
	C:on("dr_fill", function(d)
		fillK = d.k
		C:sound("bench_thump", nil, { pitch = 0.8 + 0.9 * d.k, vol = 0.9 })
		if d.by == C.uid then C:rumble(0.3 + 0.4 * d.k, 0.6 * d.k, 0.07) end
	end)
	C:on("dr_choke", function(d)
		if sweep then sweep.dead = true end
		wipe()
		C:hint(nil)
		local m = bone(d.actor, "Mouth", V3(0, 24, -36))
		for i = 1, 3 do C:after((i - 1) * 0.09, function()
			C:fx("explodeWand", CF(m.Position + V3(math.random(-3, 3), math.random(-2, 3), math.random(-3, 3))), { color = color, size = 3.4 - i * 0.6 })
		end) end
		local p, l = glow(m.Position, 60, 9, nil)
		C:after(0.05, function() game:GetService("TweenService"):Create(l, TweenInfo.new(0.7), { Brightness = 0 }):Play() end)
		C:after(0.9, function() p:Destroy() end)
		C:shake(0.9, 0.7)
		C:rumble(1, 0.8, 0.35)
	end)
	C:on("dr_through", function()
		C:sound("levelup", nil, { vol = 0.45, pitch = 1.35 })
		C:shake(0.3, 0.3)
		C:rumble(0.4, 1, 0.2)
	end)
	C:on("dr_chain", function(d)
		if d.n >= 2 then C:sound("bell_counter", nil, { pitch = min(1.9, 0.9 + 0.09 * d.n), vol = 0.5 }) end
	end)
	-- a ball of fire: it swells between its teeth first, then it comes; a ring closes on it while it is yours to send back
	C:on("dr_spit", function(d)
		local p, l = glow(bone(d.actor, "Mouth", V3(0, 24, -36)).Position, 26, 0)
		local _, im = Draw.halo(p, tint, 8, 1)
		local stop
		stop = C:frame(function(_, t)
			local k = clamp(1 - (d.t - t) / 0.42, 0, 1)
			p.CFrame = bone(d.actor, "Mouth", V3(0, 24, -36))
			l.Brightness = 5 * k
			if im then im.ImageTransparency = 1 - 0.8 * k end
			if t > d.t + 0.05 then stop() p:Destroy() end
		end)
		if d.by == C.uid then
			C:sound("tell_bolt", nil, { pitch = 0.85 + 0.08 * d.i, vol = 0.8 })
			if (C.toldBack or 0) < 4 then
				C.toldBack = (C.toldBack or 0) + 1
				C:hint("Ward", "Just before it lands!")
				C:after(1.9, function() C:hint(nil) end)
			end
		end
	end)
	C:on("dr_back", function(d)
		C.toldBack = 9
		C:hint(nil)
		local b, t0 = Draw.bolt(hex("#ffe9b8"), 2.6), C:now()
		local stop
		stop = C:frame(function(_, t)
			local k = (t - t0) / max(0.05, d.time)
			local to = bone(d.actor, "Breast", WOUND).Position
			if k >= 1 then
				stop()
				b.stop()
				C:fx("explodeWand", CF(to), { color = "#ffd58a", size = 2.6 })
				C:sound("hit_stone", to, { pitch = 0.6 })
				if d.by == C.uid then
					C:sound("levelup", nil, { vol = 0.4, pitch = 1 + 0.08 * d.n })
					C:shake(0.45, 0.35)
					C:rumble(0.9, 0.6, 0.2)
				end
				return
			end
			b.move(d.from:Lerp(to, k) + V3(0, 5 * sin(k * pi), 0), to - d.from)
		end)
	end)
	C:on("dr_sweep", function(d)
		wipe()
		sweep = d
		fillK = 0
		d.shades, d.fan = {}, {}
		-- what is safe: behind each rock that still stands, a cool patch
		for _, k in rocks do
			if k.out then continue end
			local v = (k.at - d.from) * FLAT
			local far, dir = v.Magnitude, v.Unit
			if far > 100 then continue end
			local at = k.at + dir * (k.r + 4)
			local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF((Draw.ground(at + V3(0, 6, 0), 4, 24)) + V3(0, 3.4, 0)) })
			local l = Instance.new("PointLight") -- cold, where the rest is about to be hot
			l.Color, l.Range, l.Brightness, l.Shadows = hex("#5fb4ff"), 13, 0, false
			l.Parent = p
			table.insert(d.shades, l)
			table.insert(lamps, p)
			C:fx("sparkle", CF(p.CFrame.Position - V3(0, 2, 0)), { color = "#9fd8ff", size = 1.4, time = 2 })
		end
		-- where it starts, and which way it goes: spokes of the fan, that light up one after another
		for i = 0, 8 do
			local a = d.a0 + (d.a1 - d.a0) * i / 8
			local dir = V3(sin(a), 0, cos(a))
			local side = V3(-dir.Z, 0, dir.X)
			local from, len = onFloor(d.from + dir * 14), if i == 0 then 62 else 30
			d.fan[i] = {}
			if i % 2 == 0 then -- and it splits: the same broken crust with fire in it that the floor is full of, a length at a time
				local step, n = (if C.small then 11 else 6.6), 0
				local function split(p, a2, count, size, branch) -- a crack finds its own way: it wanders, and it forks
					local at2, base = p, a2
					for _ = 1, count do
						n += 1
						a2 = base + clamp((a2 - base) * 0.6 + (math.random() - 0.5) * 0.95, -0.6, 0.6)
						local to = onFloor(at2 + V3(sin(a2), 0, cos(a2)) * step * size)
						local h = T.make("night_fissure_" .. ({ "a", "b", "c" })[(i + n) % 3 + 1], size)
						for _, id in { "slow", "hot" } do if h.by[id] then h.by[id].Color = if d.type == "cinder" then hex(if id == "hot" then "#e9701f" else "#8c230a") elseif id == "hot" then tint else tint:Lerp(Color3.new(), 0.5) end end
						local q = { h = h, cf = CFrame.lookAt((at2 + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0) * CF(0, -0.1, 0), k = 0, want = 0, i = i, j = branch and branch + n * 0.6 or n }
						if not C.small and n % 2 == 1 and not branch then -- and the rocks beside it are lit from below
							q.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF((at2 + to) / 2 + V3(0, 1.3, 0)) })
							local l = Instance.new("PointLight")
							l.Color, l.Range, l.Brightness, l.Shadows = if d.type == "cinder" then hex("#ff7a3a") else tint, 15, 0, false
							l.Parent = q.lamp
							q.light = l
						end
						table.insert(d.fan[i], q)
						table.insert(cracks, q)
						at2 = to
						if not branch and not C.small and count > 2 and n % 3 == 2 then split(to, a2 + (if math.random() < 0.5 then 0.85 else -0.85), 2, size * 0.62, n) end
					end
				end
				split(from, a, max(1, math.floor(len / step)), if i == 0 then 0.95 else 0.74)
			end
		end
		C:sound("tell_blow", nil, { pitch = 0.7, vol = 0.9 })
		if d.again then C:sound("dragon_growl", nil, { pitch = 1.5, vol = 0.7 }) end
		if (C.toldHide or 0) < 2 and not d.again then
			C.toldHide = (C.toldHide or 0) + 1
			C:hint("Cast", "Its chest! Or behind a rock")
			C:after(max(0.5, d.t - C:now()), function() C:hint(nil) end)
		end
		-- the fire itself
		local nozzle = C:part({ Size = V3(0.2, 0.2, 0.2), Transparency = 1, CFrame = bone(d.actor, "Mouth", V3(0, 24, -36)) })
		C:fx("embers", nozzle, { color = d.type ~= "cinder" and color or nil, time = max(0.2, d.t - C:now()), size = 2.6 }) -- breathing in
		local hot, hl = glow(V3(0, -400, 0), 60, 0, if d.type == "cinder" then hex("#ff8a3a") else nil)
		local lit, burnT, held, stop = false, 0, false, nil
		stop = C:frame(function(_, t)
			if d.dead then
				stop()
				nozzle:Destroy()
				hot:Destroy()
				return
			end
			local m = bone(d.actor, "Mouth", V3(0, 24, -36))
			local dir = Ride.sweep(d, t)
			local to = d.from + dir * 34
			nozzle.CFrame = CFrame.lookAt(m.Position, to)
			local k = clamp(1 - (d.t - t) / 2.05, 0, 1)
			for i, p in d.fan do -- they fill from its side to the other
				local on = if t < d.t then (if i == 0 then 0.35 + 0.6 * k * (0.7 + 0.3 * sin(t * 22)) else 0.65 * clamp(k * 10 - i, 0, 1)) else 0
				for _, q in p do q.want = if t < d.t and k * 14 - i - q.j * 0.45 > 0 then 1 else 0 end
			end
			for _, l in d.shades do l.Brightness = (2.6 + 0.5 * sin(t * 6)) * k end
			if t >= d.t and not lit then
				lit = true
				C:fx(if d.type == "cinder" then "breathFire" else "breathStorm", nozzle, { time = d.time, size = 4, color = if d.type == "pale" then color else nil })
				C:shake(0.45, d.time)
			end
			if lit and t < d.t + d.time then
				hot.CFrame = CF(to + V3(0, 5, 0))
				hl.Brightness = 5 + 1.5 * sin(t * 31)
				if t > burnT then -- what it touches goes on burning a little
					burnT = t + (if C.small then 0.2 else 0.09)
					for _, far in if C.small then { 34 } else { 24, 42, 64 } do
						local at = d.from + dir * (far + math.random(-5, 5))
						local shade = Ride.covered(d.from, at, rocks)
						if not shade then C:fx(if d.type == "cinder" then "fire" else "sparkle", CF(onFloor(at)), { time = 1.3, size = 2.2, color = if d.type == "cinder" then nil else color }) end
					end
				end
				for _, q in rocks do
					local v = (q.at - d.from) * FLAT
					if not q.out and v.Unit:Dot(dir) > Ride.BEAM then q.lick = 1 end
				end
				local r = C:me()
				if r then
					local v = (r.Position - d.from) * FLAT
					local on = v.Unit:Dot(dir)
					local near = clamp((on - 0.9) * 10, 0, 1)
					C:rumble(0.15 + 0.8 * near, 0.7 * near, 0.08)
					if on > Ride.BEAM and not held then
						held = true
						local i = Ride.covered(d.from, r.Position, rocks)
						if i then -- it goes by on both sides of you
							C:shake(0.6, 0.7)
							C:sound("whoosh", rocks[i].at, { pitch = 0.5, vol = 1 })
							local out = v.Unit
							local side = V3(-out.Z, 0, out.X)
							for s = -1, 1, 2 do C:fx("embers", CF(rocks[i].at + side * s * rocks[i].r + V3(0, 4, 0)), { size = 3, time = 0.7 }) end
						end
					end
				end
			end
			if t > d.t + d.time + 0.5 then
				stop()
				nozzle:Destroy()
				hot:Destroy()
				if sweep == d then
					wipe()
					sweep = nil
				end
			end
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
		for _, s in l.seams do s.free(0.6) end
	end
	C:keep(function() for id in lanes do dropLane(id) end end)
	C:on("dr_lane", function(d)
		local l = { fires = {}, edge = {}, seams = {}, till = C:now() + d.time }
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
			local glowLine = Draw.streak(Draw.ground(a, 6, 22) + V3(0, 0.2, 0), Draw.ground(a + d.dir * d.len, 6, 22) + V3(0, 0.2, 0), tint, 5)
			glowLine.set(1)
			table.insert(l.seams, glowLine)
		end
		C:after(d.time, function() if lanes[d.id] == l then dropLane(d.id) end end)
	end)
	C:on("dr_lanes_out", function() for id in table.clone(lanes) do dropLane(id) end end)
	C:on("dr_wind", function(d)
		C:fx("dust", CF(d.at), { size = 3 })
		C:shake(0.35, 0.6)
		C:rumble(0.7, 0.4, 0.25)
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

	-- ── the light in its chest, and the plate over it ──
	local open = nil
	local wp, wl = glow(V3(0, -400, 0), 20, 0)
	local wg, wi = Draw.halo(wp, tint, 8, 1) -- what to shoot at, and how long there is: it is big when it opens and small when it closes
	local wg2, wi2 = Draw.halo(wp, hex("#fff0c8"), 3, 1)
	local function mark(size, k)
		if not wg then return end
		wg.MaxDistance, wg2.MaxDistance = 400, 400
		wg.Size, wg2.Size = UDim2.fromScale(size, size), UDim2.fromScale(size * 0.42, size * 0.42)
		wi.ImageColor3, wi.ImageTransparency, wi2.ImageTransparency = tint, 1 - 0.85 * k, 1 - 0.9 * k
	end
	C:on("dr_plate", function(d)
		if d.half then
			local cf = bone(d.actor, "Wound", WOUND)
			C:fx("dust", CF(cf.Position), { size = 1.6 })
			C:fx("woodchips", CF(cf.Position), { size = 1.5, color = "#4a453f" })
			C:shake(0.3, 0.4)
			C:rumble(0.6, 0.5, 0.2)
			return
		end
		if d.gone then
			open = { actor = d.actor, till = math.huge, soft = true }
			local cf = bone(d.actor, "Wound", WOUND)
			C:sound("hit_stone", cf.Position, { pitch = 0.5 })
			C:fx("dust", CF(cf.Position), { size = 2 })
			for i = 1, 6 do -- it comes off in pieces, and they are heavy
				local p = C:part({ Size = V3(1.5 + i % 3 * 0.5, 0.35, 1.2 + i % 2 * 0.7), Color = Color3.fromHex("#4a453f"), Material = Enum.Material.Slate, CastShadow = true })
				p:SetAttribute("Skin", "boulder")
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
		C:sound("tell_bolt", nil, { pitch = 1.5, vol = 0.7 }) -- now
		if (C.told or 0) < 2 then
			C.told = (C.told or 0) + 1
			C:hint("Cast", "Hit the light in its chest")
			C:after(2.6, function() C:hint(nil) end)
		end
	end)
	C:frame(function(_, t)
		if sweep and not sweep.dead and not sweep.again and t < sweep.t and typeof(sweep.actor) == "Instance" and sweep.actor.Parent then -- it is filling: each blow swells it
			wp.CFrame = bone(sweep.actor, "Breast", WOUND) * CF(0, 0, -1.9)
			wl.Brightness = 2 + 5 * fillK + math.sin(t * 24)
			mark(9 + 6 * fillK + 1.2 * math.sin(t * 24), clamp((sweep.t - t) * 5, 0, 1))
			return
		end
		if not open then
			mark(1, 0)
			wl.Brightness = 0
			return
		end
		if t > open.till or typeof(open.actor) ~= "Instance" or not open.actor.Parent then
			open = nil
			wl.Brightness = 0
			mark(1, 0)
			return
		end
		if not open.soft then mark(5.5 + 7.5 * clamp((open.till - t) / 3.7, 0, 1) + 0.5 * math.sin(t * 9), 1) else mark(1, 0) end
		wp.CFrame = bone(open.actor, "Breast", WOUND) * CF(0, 0, -1.9)
		wl.Brightness = if open.soft then 0.9 + 0.5 * math.sin(t * 2) else 2.2 + 1.4 * math.sin(t * 9)
		if not open.soft and t - (open.s or 0) > 0.5 then
			open.s = t
			C:fx("sparkle", wp.CFrame, { color = "#ffe2a8", size = 1.4 })
		end
	end)

	-- the moon stands behind it, always: a cold edge along neck, back and wings, so that you can read its body against the sky
	local rim, beast = C:part({ Name = "MoonRim", Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(0, -500, 0) }), nil
	local rimL = Instance.new("PointLight")
	rimL.Color, rimL.Range, rimL.Brightness, rimL.Shadows = hex("#a9c2ff"), 58, 0, false
	rimL.Parent = rim
	C:on("dr_type", function(d) beast = d.actor or beast end)
	C:on("dr_sweep", function(d) beast = d.actor or beast end)
	C:on("dr_down", function(d) beast = d and d.actor or beast end)
	C:frame(function()
		local cam = workspace.CurrentCamera
		if not beast or not beast.Parent or not cam then return end
		local at = beast.Position + V3(0, 16, 0)
		local v = at - cam.CFrame.Position
		rim.CFrame = CF(at + (v * FLAT + V3(0, 0, 1e-3)).Unit * 17 + V3(0, 17, 0))
		rimL.Brightness = clamp((v.Magnitude - 14) / 20, 0, 1) * 3.2
	end)

	-- ───────────── ITS BACK ─────────────
	local Camera, Atmosphere = sib("Camera") or {}, sib("Atmosphere")
	local ride: any = nil -- { actor, plan, order, i = my seat }
	local rel, relT = nil, 0
	local pull, show, flash, fling, brace = 0, 0, 0, 0, 0
	local down, hintNow = false, nil
	local clouds, moon, stars = nil, nil, nil
	local above = require("./_nightsky")(C, { moon = V3(0.42, 0.44, -1), size = 20, clouds = 6, tint = "#4a4a62", lit = "#d3d2e2" }) -- over the mountain he comes from; the ride has a sky of its own
	local tint2 = Instance.new("ColorCorrectionEffect")
	tint2.Name, tint2.Parent = "DragonSky", game:GetService("Lighting")
	C:keep(tint2)
	local function clock() return C:now() - ride.plan.t0 end
	local function rootNow(t) return if ride.plan and t > 0 then Ride.at(ride.plan, t) else ride.actor.CFrame end
	local function hint(name, text)
		if hintNow == name then return end
		hintNow = name
		C:hint(if name then "Cast" else nil, text)
	end
	-- the withers, as they really move under you: where the bone was, seen from its feet, a breath late
	local function withers(dt)
		local rig = C:rig(ride.actor)
		local b = rig and rig:boneCF("Back")
		local want = if b and rig.root then rig.root:ToObjectSpace(b) else CF(0, 17, -2)
		rel = if rel then rel:Lerp(want, 1 - exp(-dt * 7)) else want
		return rel
	end
	local SEATS = { V3(0, 0, -1), V3(-1.5, -0.3, 2.6), V3(1.5, -0.3, 5), V3(0, -0.4, 8) }
	local leanX, leanV, burnt, sparks, passed = 0, 0, {}, nil, {}
	local Controls = sib("Controls")
	local function seat(i, base) return base * rel * CF(SEATS[i] or SEATS[1]) * CF(if i == ride.i then leanX * Ride.LANE else 0, 0, 0) end
	-- one lane of fire: a ball that runs down the backbone, and the glow it throws ahead of itself
	local balls = {}
	local function ball(n)
		if balls[n] then return balls[n] end
		local p, l = glow(V3(0, -400, 0), 11, 0)
		local g, im = Draw.halo(p, tint:Lerp(Color3.new(1, 1, 1), 0.75), 3.2, 1)
		local g2, im2 = Draw.halo(p, tint, 8.5, 1)
		balls[n] = { p = p, l = l, g = g, im = im, im2 = im2, way = Draw.seam(V3(0, -400, 0), V3(0, -400, 1), tint, 1.5) }
		C:keep(function() balls[n].way.free() end)
		return balls[n]
	end
	local function rolling(t) -- what it is up to: name, 0..1 of the warning, 0..1 of the thing
		if not ride.plan then return nil, 0, 0 end
		for _, q in Ride.rolls(ride.plan) do
			local u = t - q.t
			if u > -Ride.TELL and u < q.time + 0.4 then return q, clamp(1 + u / Ride.TELL, 0, 1), clamp(u / q.time, 0, 1) end
		end
		return nil, 0, 0
	end
	local HEARTAT = CF(0, 2.7, 3.6)
	local look, handle, release, bound = V3(0, 0, 0), nil, nil, false
	local eyeCF, eyeFov, tilt = CFrame.new(), 78, 0
	-- the line to its heart is light, not a bar: a hair of white, a wide soft glow round it that fades at its edges and flickers, and it lights your hands and the scales it passes over
	local sleeve, lineLight = {}, nil
	local PALE = tint:Lerp(Color3.new(1, 1, 1), 0.82)
	local function strand(a, b, k, t)
		ride.parts = ride.parts or {}
		local parts = ride.parts
		local n = if C.small then 10 else 18
		local function at(x) return a:Lerp(b, x) + V3(sin(x * 9 + t * 1.3) * 0.35, -sin(x * pi) * 0.5 + sin(x * 7 - t) * 0.16, cos(x * 8 + t) * 0.3) * sin(x * pi) end
		local flick = 0.86 + 0.09 * sin(t * 23) + 0.05 * sin(t * 37 + 1)
		for i = 1, n do
			if not parts[i] then
				parts[i] = Draw.stroke(Vector3.zero, V3(0, 0, 1), 0.1, PALE, { trans = 1 })
				C:keep(function() Draw.free(parts[i]) end)
			end
			local x0, x1 = (i - 1) / n, i / n
			if x0 < k then
				local near = 0.10 + 0.9 * min(1, (1 - x0) * 1.5) ^ 1.6 -- (b is your hand) by your eye it would be as broad as an arm
				Draw.setStroke(parts[i], at(x0), at(min(k, x1)), (0.030 + 0.010 * sin(t * 9 - i * 0.9) + 0.035 * flash) * near)
				parts[i].Transparency = 0.12 + 0.88 * clamp((x0 - 0.3) / 0.35, 0, 1) -- and no thread is thin enough beside your eye: there only the soft light is left
			else parts[i].Transparency = 1 end
		end
		local m = if C.small then 3 else 5
		for i = 1, m do
			for w, q in { { 1.5, 0.5 }, { 0.30, 1 } } do
				local id = (i - 1) * 2 + w
				if not sleeve[id] then
					sleeve[id] = Draw.seam(V3(0, -400, 0), V3(0, -400, 1), if w == 1 then tint else PALE, q[1])
					C:keep(function() sleeve[id].free() end)
				end
				local x0, x1 = (i - 1.45) / m, (i + 0.45) / m -- each piece fades at both ends, so they lie over one another
				x0, x1 = max(0.03, x0), min(k, x1)
				if x1 - x0 > 0.04 and k > 0 then
					sleeve[id].move(at(x0), at(x1))
					sleeve[id].set(q[2] * (flick + 0.3 * flash) * (if i == m then 0.6 else 1))
				else sleeve[id].set(0) end
			end
		end
		if not lineLight then
			lineLight = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Shadows, l.Parent = tint, 11, false, lineLight
		end
		lineLight.CFrame = CF(at(0.7 * k))
		local l = lineLight:FindFirstChildOfClass("PointLight")
		if l then l.Brightness = if k > 0.05 then (1.6 + 1.6 * flash) * flick else 0 end
	end
	local function unstrand() -- no line held: nothing of it may stay behind in the air
		for _, q in sleeve do q.set(0) end
		local l = lineLight and lineLight:FindFirstChildOfClass("PointLight")
		if l then l.Brightness = 0 end
	end
	local heartP, heartL, beatG, ringG = nil, nil, nil, nil
	local function begin()
		if bound then return end
		bound = true
		C:hint(nil)
		heartP, heartL = glow(V3(0, -400, 0), 16, 0, tint)
		local function sheet(trans)
			local g, im = Instance.new("BillboardGui"), Instance.new("ImageLabel")
			g.Name, g.LightInfluence, g.MaxDistance, g.AlwaysOnTop = "fx_glow", 0, 400, false
			im.BackgroundTransparency, im.Size, im.ImageColor3, im.ImageTransparency = 1, UDim2.fromScale(1, 1), tint:Lerp(Color3.new(1, 1, 1), 0.25), trans
			if Ids.images and Ids.images.fx_glow then im.Image = "rbxassetid://" .. string.format("%.0f", Ids.images.fx_glow) end
			im.Parent, g.Parent = g, heartP
			return { g = g, i = im }
		end
		beatG, ringG = sheet(0.2), sheet(1)
		if Camera.cutscene then
			handle = Camera.cutscene(function() return eyeCF, eyeFov end, { hold = true, blend = 0.7, sway = 0.25 })
			C:keep(function() if handle then handle.stop() end end)
		end
		release = C:grab({ "Cast" }, function(_, d)
			down = d
			if not ride or not ride.plan then return end
			local t = clock()
			C:send("hold", { on = d })
			if d and not rolling(t) then C:send("beat", { t = t }) end
			if d then
				brace = 1
				C:sound("wisp", nil, { pitch = 0.7 + 0.7 * pull, vol = 0.35 })
			end
		end)
		C:keep(function() if release then release() end end)
		RunService:BindToRenderStep("DragonRide", Enum.RenderPriority.Camera.Value - 1, function(dt)
			if not ride or not ride.actor.Parent then return end
			dt = min(dt, 0.08)
			local t = if ride.plan then clock() else -1
			withers(dt)
			do -- the stick: left and right along its back
				local ax = Controls and Controls.axis and Controls.axis("Move")
				local want = clamp(if C.lean then C.lean(t) or 0 elseif ax then ax.X else 0, -1, 1)
				if ride.plan and ride.plan.calm then want = 0 end
				leanV += ((want - leanX) * 90 - leanV * 15) * dt
				leanX = clamp(leanX + leanV * dt, -1.15, 1.15)
			end
			local base = rootNow(t)
			local cf = seat(ride.i, base)
			local q, warn, k = rolling(if ride.plan then t else -99)
			-- the body of a rider: thrown about by it, and holding on
			fling = max(0, fling - dt / 1.7)
			local hang = sin(min(1, (1 - fling) * 1.0) * pi) * (if fling > 0 then 1 else 0)
			local eye = (cf * CF(0.9 * hang * ride.side, 6.2 - 3.8 * hang - (if down then 1.1 else 0), 2.4)).Position
			local pitch = -0.04 - (if down then 0.10 else 0) + 0.10 * warn * (1 - k)
			local turn = if q and k <= 0 then 0.10 * warn * -q.dir else 0
			tilt += ((0.35 * hang * ride.side - 0.13 * leanX) - tilt) * min(1, dt * 8)
			local want = CF(eye) * cf.Rotation * ANG(pitch, turn, tilt)
			eyeCF = want
			eyeFov = 78 + (if q then 12 * sin(pi * k) + 5 * warn else 0) + 3 * flash
			local me = C:me()
			if me then me.CFrame = CF(eye - UP * 1.6) * CFrame.lookAt(Vector3.zero, cf.LookVector * FLAT + V3(0, 0, 1e-3)).Rotation end
			for i, uid in ride.order or {} do
				if uid ~= C.uid then
					local o = nil
					for _, p in Players:GetPlayers() do if p.UserId == uid then o = p.Character and p.Character:FindFirstChild("HumanoidRootPart") end end
					if o then o.CFrame = seat(i, base) * CF(0, 1.4, 0) end
				end
			end
		end)
		C:keep(function() RunService:UnbindFromRenderStep("DragonRide") end)
	end
	C:on("dr_down", function(d)
		if not d or not d.actor then return end
		ride = ride or { actor = d.actor, i = 1, side = 1, order = {} }
	end)
	C:on("dr_on", function(d)
		if d.by == C.uid and ride then
			begin()
			C:shake(0.25, 0.4)
			C:rumble(0.5, 0.2, 0.2)
		end
	end)
	C:on("dr_ride", function(d)
		if not d or not d.actor then return end
		local new = not ride or not ride.plan
		ride = ride or { actor = d.actor, side = 1 }
		ride.actor, ride.plan, ride.order = d.actor, d.plan, d.order
		ride.i = table.find(d.order, C.uid) or 1
		if new then
			C:drive(d.actor, function() return if ride and ride.plan and clock() > 0 then Ride.at(ride.plan, clock()) else nil end)
			if table.find(d.order, C.uid) then begin() end
			above.show(false)
			clouds, moon = Clouds(C, { air = "#34446e" }), Moon(C)
			C:keep(function() clouds.off() end)
		end
	end)
	C:on("dr_pull", function(d)
		pull = d.k
		if d.by == C.uid and d.q and d.q > 0 then
			flash = d.q
			if d.run and d.run >= 2 then C:sound("bell_counter", nil, { pitch = min(2, 0.8 + 0.07 * d.run), vol = 0.4 }) end
			C:sound(if d.q > 0.5 then "bench_thump" else "ui_error", nil, { pitch = if d.q > 0.5 then 0.6 + 0.5 * pull else 0.8, vol = if d.q > 0.5 then 0.9 else 0.4 })
			if d.q > 0.5 and heartP then C:fx("embers", CF(heartP.Position), { small = true, color = color, size = 0.7 }) end
			C:rumble(0.3 + 0.5 * d.q, 0.2, 0.08)
		end
	end)
	C:on("dr_flung", function(d)
		if d.by ~= C.uid then return end
		fling = 1
		ride.side = if math.random() < 0.5 then -1 else 1
		C:shake(1, 1.1)
		C:rumble(1, 1, 0.6)
		C:sound("whoosh", nil, { pitch = 0.6, vol = 1 })
		C:sound("bench_crack", nil, { pitch = 0.7, vol = 0.6 })
		C.flungTold = (C.flungTold or 0) + 1
		C:after(1.5, function() if C.flungTold <= 2 then hint("late", "Hold when it looks round") C:after(2.2, function() if hintNow == "late" then hint(nil) end end) end end)
	end)
	C:on("dr_held", function(d)
		if d.by ~= C.uid then return end
		C:sound("levelup", nil, { vol = if d.fine then 0.6 else 0.25, pitch = if d.fine then 1.5 else 1.2 })
		C:rumble(if d.fine then 1 else 0.6, 0.3, 0.5)
		if d.fine then flash = 1 end
	end)
	C:on("dr_torn", function(d) -- out it comes
		flash = 1.6
		C:shake(1, 0.9)
		C:rumble(1, 1, 0.6)
		C:sound("bench_crack", nil, { pitch = 0.6, vol = 1 })
		if heartP then for i = 0, 3 do C:after(i * 0.1, function() if heartP then C:fx("explodeWand", CF(heartP.Position + UP * i), { color = color, size = 2.2 }) end end) end end
	end)
	C:on("dr_calm", function()
		hint(nil)
		C:shake(0.3, 0.8)
		C:rumble(0.8, 0.8, 0.5)
		C:sound("levelup", nil, { vol = 0.6 })
	end)
	-- with somebody up, it carries its neck low and its head high, where you can see it; and it looks round at you, first the neck, then the eye: that is your warning
	function C.ridePose(rig)
		if not ride or not ride.plan or not rig.pose then return end
		local t = clock()
		local P = rig.pose
		local on = clamp((t - 1.5) / 1.5, 0, 1) * (if ride.plan.home then clamp((ride.plan.home + 8 - t) / 2, 0, 1) else 1)
		local q, warn, k = rolling(t)
		local e = if q then min(1, warn * 1.8) * min(1, 3 * (1 - k)) else 0
		e = e * e * (3 - 2 * e)
		for i = 1, 6 do
			local n = "Neck" .. i
			if P[n] then P[n] *= ANG((if i <= 2 then -0.2 elseif i >= 4 then 0.17 else 0) * on, (if i >= 3 then 0.46 else 0.08) * e * (q and q.dir or 0), 0) end
		end
		if P.Head then P.Head *= ANG(-0.1 * on - 0.14 * e, 0.62 * e * (q and q.dir or 0), 0) end
		rig:apply(rig.root)
	end
	local wasRoll, high, nextWind = nil, false, 0
	C:frame(function(dt, t0)
		flash = max(0, flash - dt * 4)
		brace = max(0, brace - dt * 5)
		if not ride then
			Break.step(dt, t0)
			T.flush()
			return
		end
		local plan = ride.plan
		local t = if plan then clock() else -1
		local mine = bound
		-- it looks round at you: neck first, then the head, and that is your warning
		local q, warn, k = rolling(if plan then t else -99)
		local rig = C:rig(ride.actor)
		if rig and rig.pose and rig.root and plan then C.ridePose(rig) end
		if plan then
			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position or Vector3.zero
			local sea = plan.mid.Y + Ride.CLOUD
			local gone = plan.home and t > plan.home + 9.6
			if eye.Y > sea - 70 and not gone then
				clouds.shown = clamp((eye.Y - (sea - 62)) / 40, 0, 1)
				clouds.sea(eye, sea)
			elseif high then clouds.off() end
			local _, _, roll = (cam and cam.CFrame or CF()):ToOrientation()
			clouds.air(roll)
			local up = eye.Y > sea - 12 and not gone
			if up ~= high then
				high = up
				if Atmosphere and Atmosphere.set then Atmosphere.set(if up then "Area_glade" else nil, 1.6) end
				C:sound("wind_gust", nil, { vol = 0.9, pitch = 0.8 })
				C:shake(0.3, 0.5)
				for i = 1, if C.small then 5 else 12 do clouds.puff(eye + V3(math.random(-26, 26), math.random(-10, 14), math.random(-26, 26)), math.random(16, 34), V3(0, if up then -8 else 8, 0), 1.6, 0.15) end
			end
			if high then
				local dir = V3(0.35, 0.34, -0.87).Unit
				moon.at(eye + dir * 420, 46, roll)
			else moon.off() end
			tint2.Brightness = 0.35 * exp(-((eye.Y - sea) / 9) ^ 2)
		end
		-- its heart, through its back
		local base = rootNow(t)
		-- the fire that runs along its spine
		if rel and plan and mine then
			sparks = sparks or Ride.sparks(plan)
			local n = 0
			local quiet = plan.calm or (plan.last and plan.last - Ride.LAST)
			for i, s in sparks do
				local u = (t - (s.t - s.run)) / s.run -- 0 at its shoulders, 1 at you
				if u <= 0 or u > 1.22 or (quiet and s.t > quiet) then continue end
				if not passed[i] and u > 0 then
					passed[i] = 1
					C:sound("tell_bolt", nil, { pitch = 1.15 - 0.2 * #s.lanes, vol = 0.55 })
					if (C.toldLean or 0) < 3 then
						C.toldLean = (C.toldLean or 0) + 1
						hintNow = "lean"
						C:hint("Move", "Lean out of its way")
						C:after(s.run + 0.2, function() if hintNow == "lean" then hint(nil) end end)
					end
				end
				if passed[i] == 1 and u >= 1 then
					passed[i] = 2
					local hit = false
					for _, x in s.lanes do if math.abs(leanX - x) < Ride.WIDE then hit = true end end
					if hit then
						C:send("burn", { i = i })
						C:shake(0.8, 0.5)
						C:rumble(1, 0.7, 0.3)
						C:sound("wand_explode", nil, { vol = 0.5, pitch = 1.3 })
						C:fx("embers", base * rel * CF(leanX * Ride.LANE, 3.5, -3), { color = color, size = 1.6 })
					else
						C:sound("whoosh", nil, { pitch = 1.5, vol = 0.6 })
						C:rumble(0.15, 0.5, 0.08)
					end
				end
				for _, x in s.lanes do
					n += 1
					local b = ball(n)
					local function along(v) -- from between its shoulder blades to under your knees
						return (base * rel * CF(x * Ride.LANE * (0.45 + 0.55 * clamp(v, 0, 1)), 3.3 + 1.2 * (1 - clamp(v, 0, 1)) ^ 2 + 0.6 * max(0, v) - 0.7 * math.abs(x), -21 + 20 * v)).Position
					end
					local k = clamp(u * 6, 0, 1) * clamp((1.22 - u) * 6, 0, 1)
					local flick = 0.88 + 0.12 * sin(t0 * 37 + x)
					b.p.CFrame = CF(along(u) + UP * 0.6)
					b.l.Brightness = 3.4 * k * flick
					if b.im then b.im.ImageTransparency, b.im2.ImageTransparency = 1 - 0.96 * k, 1 - 0.7 * k * flick end
					b.way.move(along(u), along(min(1.05, u + 0.5)))
					b.way.set(k * 0.9 * (1 - 0.4 * u))
				end
			end
			for i = n + 1, #balls do
				local b = balls[i]
				b.l.Brightness = 0
				if b.im then b.im.ImageTransparency, b.im2.ImageTransparency = 1, 1 end
				b.way.set(0)
			end
		end
		if rel and mine then
			local at = base * rel * CF(0, 1.5, -6.6)
			local nb = rig and rig:boneCF("Neck2")
			if nb then at = CF((base * rig.root:ToObjectSpace(nb) * HEARTAT).Position) end
			heartP.CFrame = at
			local near = 9
			if plan then for _, b in Ride.beats(plan) do if b > t - 0.3 then near = b - t break end end end
			local hit = exp(-(near / 0.11) ^ 2)
			heartL.Brightness = 0.35 + 3 * hit + 3 * flash
			beatG.g.Size = UDim2.fromScale(2.6 + 4.6 * hit + 2 * flash, 2.6 + 4.6 * hit + 2 * flash)
			beatG.i.ImageTransparency = 0.45 - 0.4 * hit
			local great = plan and plan.last and not plan.calm and near > -0.3 -- the last one: from far, and slow
			local lead = if great then 2.3 else 0.7
			local come = clamp(1 - near / lead, 0, 1) -- a wide soft light that closes on it, and is there on the beat
			local w = 3.5 + (if great then 34 else 15) * (1 - come)
			ringG.g.Size = UDim2.fromScale(w, w)
			ringG.i.ImageTransparency = if near < lead and near > 0 then 1 - (if great then 0.75 else 0.34) * come else 1
			if near < 0.03 and near > -0.2 and ride.beat ~= math.floor((t + near) * 10) then
				ride.beat = math.floor((t + near) * 10)
				C:sound("bench_thump", at.Position, { pitch = 0.42, vol = 0.8 })
				C:rumble(0.22, 0.05, 0.06)
			end
			show += (pull - show) * min(1, dt * 8)
			local cam = workspace.CurrentCamera
			if show > 0.01 and cam then strand(at.Position, (cam.CFrame * CF(0.75, -0.85, -2.2)).Position, min(1, 0.25 + show), t0) else unstrand() end
			-- what to do now, in one word
			if plan and not plan.calm then
				if plan.last then hint("last", if near < 0.3 and near > -0.2 then "NOW!" else "Wait for it...") elseif q and k < 0.9 then hint("hold", if down then "Hold on!" else "HOLD!") elseif t > 9 and t < 11.4 then hint("tap", "Tap with its heart") elseif hintNow ~= "late" and hintNow ~= "lean" then hint(nil) end
			elseif hintNow then hint(nil) end
		end
		if q and wasRoll ~= q.t then -- its muscles gather under you
			wasRoll = q.t
			C:sound("dragon_growl", base.Position, { pitch = 1.35, vol = 1 })
			C:sound("tell_bolt", nil, { pitch = 0.8, vol = 0.7 })
			C:shake(0.2, Ride.TELL)
			C:rumble(0.4, 0.2, Ride.TELL)
			C:after(Ride.TELL, function()
				C:sound("wind_gust", nil, { vol = 1, pitch = 1.2 })
				C:shake(if down then 0.4 else 0.9, q.time)
				C:rumble(0.8, 0.6, q.time)
			end)
		end
		if plan and t > nextWind and t > 1 then
			nextWind = t + 2.6
			C:sound("wind_gust", nil, { vol = 0.35, pitch = 0.7 + 0.2 * math.random() })
		end
		Break.step(dt, t0)
		T.flush()
	end)
	C:on("dr_end", function(d)
		hint(nil)
		if release then release() release = nil end
		if handle then handle.stop() handle = nil end
		RunService:UnbindFromRenderStep("DragonRide")
		bound = false
		unstrand()
		if ride then for _, p in ride.parts or {} do Draw.fade(p, 1.2) end end
		if heartP then heartP:Destroy() heartP = nil end
		if clouds then clouds.off() moon.off() end
		above.show(true)
		if Atmosphere and Atmosphere.set then Atmosphere.set(nil, 1) end
		ride = nil
		open = nil
		wl.Brightness = 0
		C:shake(0.4, 0.8)
		C:rumble(0.8, 0.8, 0.5)
		C:sound("levelup", nil, { vol = if d.how == "kind" then 0.6 else 0.2 })
	end)
end
