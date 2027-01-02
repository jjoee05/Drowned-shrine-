--!nonstrict
-- The Drowned Bell, the part you see and feel. Owner: night. Rules and truth: server/Missions/church. Aiming, pressing and carrying: Missions/_point.
--   a bell struck from across the nave: it swings, it glows, rings run out over the water towards it · green light on the canal bed where a scale lies · your own ripples, which it can feel, and the water that bulges where it turns
local Point = require("./_point")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local BRONZE, SEA, HOT = Color3.fromHex("#ffb866"), Color3.fromHex("#69e0c8"), Color3.fromHex("#ff8a4a")
local sin, cos, pi = math.sin, math.cos, math.pi
return function(C)
	local above = require("./_nightsky")(C, { moon = Vector3.new(-0.62, 0.52, -1), size = 19, clouds = 6, tint = "#35494f", lit = "#c6dcdc" }) -- over the broken roof, to the left of the tower
	-- she glitters on the flood: in the churchyard, and inside only where the roof is gone
	local shine, mid = require("./_moonwater")(C), nil
	local HOLES = { { -1, 11, 10 }, { 3, -24, 9 }, { -2, -57, 7 } }
	C:frame(function(_, t)
		if not mid then
			local map = workspace:FindFirstChild("Area_church", true)
			local mk = map and map:FindFirstChild("Markers")
			local a = mk and mk:FindFirstChild("Arrive1")
			if not a then return end
			mid = Vector3.new(a.Position.X - 2, 0, a.Position.Z - 94) -- the middle of the church, at the height of the water
		end
		shine(t, true, above.dir, 0.06, function(at)
			local x, z = at.X - mid.X, at.Z - mid.Z
			if z > 46 then return z < 84 and math.abs(x) < 60 end
			for _, h in HOLES do if (x - h[1]) ^ 2 + (z - h[2]) ^ 2 < h[3] ^ 2 then return true end end
			return false
		end)
	end)
	local Draw = C.Draw
	local bells, S, level = {}, nil, 0
	local rings = {}
	local loose, tug = 0, 0
	local P
	P = Point(C, { reach = 58, hold = true, wide = 5, hang = 4.6, pick = function(t)
		if t.kind == "bell" then return P == nil or P.holding ~= true end
		return if t.kind == "wild" then 1.8 else 1.3
	end, feel = function(t, own, color, at)
		if not t then return end
		if t.kind == "bell" then
			C:fx("castHit", CFrame.lookAt(at, C:eye()), { color = color, power = 0.4 })
			if own then
				C:shake(0.1, 0.3)
				C:rumble(0.5, 0.3, 0.2)
			end
		else
			local w = Draw.wisp(SEA, 0.3, 1)
			w.set(at, if own then P.tip() else at + V3(0, 3, 0), 0.15, 1)
			C:after(0.16, function() w.free() end)
			C:sound("wisp", at, { pitch = 0.8 + 0.6 * loose, vol = 0.7 })
			tug = 1
			if t.kind == "wild" then
				C:sound("creak", at, { pitch = 1.2 + loose * 0.5, vol = 0.8 })
				C:fx("splash", CF(at), { size = 0.6 })
			else C:fx("splash", CF(V3(at.X, level + 0.1, at.Z)), { size = 0.7 }) end
			if own then C:rumble(0.35, 0.3, 0.09) end
		end
	end, sure = function(d, own)
		if own and d.got and not C.gotOne then
			C.gotOne = true
			C:hint(nil)
		end
	end })
	-- a hoop of light running out over the water
	local function hoop(at, far, time, color, thick)
		local h = { at = V3(at.X, level + 0.2, at.Z), far = far, time = time, t = 0, r = Draw.ring(color or SEA, if C.small then 6 else 9), thick = (thick or 0.12) * 9 }
		table.insert(rings, h)
	end
	C:frame(function(dt)
		for i = #rings, 1, -1 do
			local h = rings[i]
			h.t += dt
			local k = h.t / h.time
			if k >= 1 then
				h.r.free()
				table.remove(rings, i)
				continue
			end
			local r = 1 + (h.far - 1) * (1 - (1 - k) * (1 - k))
			h.r.set(h.at, r, 0.8 * (1 - k), h.thick * (1 + k))
		end
	end)
	C:keep(function() for _, h in rings do h.r.free() end end)
	local function light(part, color, range)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, 0, false
		l.Parent = part
		return l
	end
	C:on("ch_begin", function(d)
		if S then return end
		S, level = d.serpent, d.level
		for i, a in d.bells do
			local lp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(a.Position + V3(0, 4.5, 0)) })
			bells[i] = { a = a, amp = 0, want = 0.02, ph = i * 1.3, till = 0, glow = 0, light = light(lp, BRONZE, 20) }
		end
		for i, cf in d.stones do -- where it can't feel you: somebody still leaves a candle
			local lp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = cf * CF(2.1, 1.5, 1.8) })
			local l = light(lp, BRONZE, 14)
			C:every(0.12, function() l.Brightness = 1 + 0.18 * sin(C:now() * 9 + i) * sin(C:now() * 5.3 + i * 2) end)
		end
		if not C.late then C:after(3, function() if not C.pullTold then C:hint("Cast", "Point at a bell. Ring it") C.taught = false end end) end
	end)
	C:on("ch_ring", function(d)
		local b = bells[d.i]
		if not b then return end
		b.till, b.want, b.glow = d.till, 1, 1
		if not C.pullTold and not C.late then -- the second half of it, which nobody had ever said: while it listens to the bell, pull
			C.pullTold = true
			C:after(1, function() C:hint("Cast", "While it listens: pull a green light out of the water") end)
			C:after(6.5, function() C:hint(nil) end)
		end
		local me = C:me()
		C:shake(0.08, 0.6)
		if me and (me.Position - b.a.Position).Magnitude < 20 then C:rumble(0.6, 0.3, 0.5) end
		for i = 0, 2 do C:after(i * 0.45, function() hoop(b.a.Position, 34, 2.4, BRONZE, 0.14) end) end
	end)
	C:frame(function(dt, t)
		for _, b in bells do
			local on = t < b.till
			if not on then b.want = 0.02 end
			b.amp += (b.want - b.amp) * math.min(1, dt * (if on then 4 else 0.7))
			local before = b.ph
			b.ph += dt * pi / (0.85 + 0.5 * math.min(1, b.amp))
			if on and math.floor(before / pi) ~= math.floor(b.ph / pi) then
				b.glow = 1
				local left = math.min(1, (b.till - t) / 4)
				C:sound("bell_tower", b.a.Position + V3(0, 6, 0), { pitch = 0.9, vol = 0.35 * left })
				hoop(b.a.Position, 14, 1.3, BRONZE, 0.09)
			end
			local rig = C:rig(b.a)
			local ang = sin(b.ph) * b.amp * 1.1
			if rig then rig.pose.Bell, rig.pose.Clapper = CFrame.Angles(ang, 0, 0), CFrame.Angles(-ang * 0.7 + 0.25 * sin(b.ph - 0.6) * b.amp, 0, 0) end
			b.glow = math.max(0, b.glow - dt * 0.9)
			b.light.Brightness = if b.dead then 0.25 else 0.55 + 2.4 * b.glow
		end
		-- the first time: a ring round the bell that is meant, and when it rings, round the green light that is meant
		if C.marked == nil then
			local log = ((require("../ClientState").data.flags or {}).missions or {}).church
			C.marked = C.Ui and C.Ui.mark and not C.late and not (log and (log.n or 0) > 0) and C.Ui.mark(2.6) or false
			if C.marked then C:keep(C.marked.destroy) end
		end
		if C.marked then
			local eye, look = C:eye()
			local best, bs, rings = nil, 1e9, false
			for _, b in bells do if t < b.till then rings = true end end
			local function try(at)
				local v = at - eye
				local s = v.Magnitude * (1.6 - math.clamp(v.Unit:Dot(look), -1, 1))
				if v.Magnitude < 90 and s < bs then best, bs = at, s end
			end
			local left = 0
			for _, q in P.targets do
				if q.kind == "scale" then
					left += 1
					if rings then try(P.at(q)) end
				end
			end
			C.most = math.max(C.most or 0, left)
			if not rings and not C.pullTold then for _, b in bells do if not b.dead then try(b.a.Position + V3(0, 4.5, 0)) end end end
			if left < C.most or #P.held > 0 then -- one is out: he knows
				C.marked.destroy()
				C.marked = false
			else C.marked.at(best) end
		end
		-- the scales, down in the dark
		tug = math.max(0, tug - dt * 3)
		for id, q in P.targets do
			if q.kind == "scale" or q.kind == "wild" then
				local m = q.mem
				if not m.lp then
					m.lp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
					m.l = light(m.lp, SEA, if q.kind == "wild" then 11 else 15)
				end
				local at = P.at(q)
				if q.kind == "wild" and q.actor then
					local rig = C:rig(q.actor)
					local ok, cf = pcall(function() return rig and rig:boneCF("Jaw") end)
					if ok and cf then
						at = cf.Position
						P.posOf[id] = function()
							local r2 = C:rig(q.actor)
							local good, c2 = pcall(function() return r2:boneCF("Jaw") end)
							return good and c2 and c2.Position or nil
						end
					end
				end
				m.lp.CFrame = CF(at + V3(0, 0.8, 0))
				m.l.Brightness = (if q.kind == "wild" then (if q.on then 2.6 + 2.5 * loose else 0.7) else 1.9) * (0.8 + 0.2 * sin(t * 2.6 + #id)) + tug * 0.8
			end
		end
	end)
	-- ── what it can feel ──
	local feel, hintT, stepT = 0, 0, 0
	C:on("ch_feel", function(d)
		if d.k > 0.45 and feel <= 0.45 and C:now() > hintT then
			hintT = C:now() + 14
			C:hint("Move", "It can feel you. Stand still")
			C:after(2.6, function() C:hint(nil) end)
		end
		feel = d.k
	end)
	C:frame(function(dt, t)
		local me = C:me()
		if not me or not S then return end
		if feel > 0.08 and t > stepT then -- your ripples, bigger the more it knows; and your heart
			stepT = t + 0.75 - 0.35 * feel
			hoop(me.Position, 4 + 16 * feel, 1.1, if feel > 0.6 then HOT else SEA, 0.05 + 0.08 * feel)
			if feel > 0.35 then
				C:sound("bench_thump", nil, { vol = 0.2 + 0.5 * feel, pitch = 0.55 })
				C:rumble(0.1 + 0.4 * feel, 0, 0.08)
			end
		end
	end)
	local wake = 0
	C:frame(function(dt)
		if not S or not S.Parent then return end
		wake += dt * ((S:GetAttribute("Speed") or 0) + 1)
		if wake > 7 then -- the water it pushes
			wake = 0
			C:fx("splash", CF(V3(S.Position.X, level + 0.1, S.Position.Z)), { size = 0.8 })
			C:sound("serpent_move", S.Position, { vol = 0.4 })
		end
	end)
	-- ── the bite: a rim of light on the water where the jaws will shut ──
	local bite, rim = nil, {}
	local function clear()
		for _, s in rim do s.free() end
		table.clear(rim)
		if bite and bite.part then bite.part:Destroy() end
		bite = nil
	end
	C:keep(clear)
	C:on("ch_strike", function(d)
		clear()
		bite = d
		bite.top = math.max(level, (Draw.ground(d.at + V3(0, 3, 0), 1, 8)).Y) + 0.25 -- on the water, or on the stone if that is where you stand
		local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CF(d.at.X, bite.top + 1.6, d.at.Z) })
		bite.lamp, bite.part = light(p, HOT, d.r * 2.6), p
		rim[1], rim[2] = Draw.ring(HOT, 9), Draw.ring(HOT, 7) -- where the jaws will shut, and how near they are
		C:fx("embers", CF(V3(d.at.X, level + 0.2, d.at.Z)), { color = "#bfe9df", time = math.max(0.3, d.t - C:now()), size = 2 }) -- it is boiling under there
		C:sound("tell_blow", d.at, { vol = 0.8 })
		local me = C:me()
		if me and ((me.Position - d.at) * FLAT).Magnitude < d.r + 1 then
			C:rumble(0.7, 0.5, 0.3)
			C:hint("Dodge", "Get out from under it!")
			C:after(1.4, function() C:hint(nil) end)
		end
	end)
	C:frame(function(_, t)
		if not bite then return end
		local k = math.clamp((t - bite.from) / (bite.t - bite.from), 0, 1)
		local c = V3(bite.at.X, bite.top, bite.at.Z)
		local beat = 0.85 + 0.15 * sin(t * (9 + 16 * k))
		rim[1].set(c, bite.r, 1, 2.6 + 0.6 * beat)
		rim[2].set(c, math.max(0.6, bite.r * k), 0.6 + 0.4 * k, 1.6 + 1.6 * k)
		if bite.lamp then bite.lamp.Brightness = (2 + 7 * k * k) * beat end
		if t > bite.t + 0.4 then clear() end
	end)
	C:on("ch_bite", function(d)
		clear()
		local me = C:me()
		local k = if me then math.clamp(1 - (me.Position - d.at).Magnitude / 60, 0, 1) else 0
		C:shake(0.2 + 0.7 * k, 0.6)
		C:rumble(k, 0.6 * k, 0.4)
		for i = 1, 4 do C:fx("splash", CF(d.at + V3(sin(i * 1.7) * 3, 0.5, cos(i * 1.7) * 3)), { size = 2.2 }) end
		hoop(d.at, 22, 2, SEA, 0.2)
	end)
	-- ── the wave: the water draws off towards it, stands up, and comes down the whole church, wall to wall ──
	local T = require("./_things")(C)
	local wave
	C:on("ch_wave", function(d)
		if wave then return end
		wave = { d = d, l = {}, spit = 0 }
		for _, way in { -1, 1 } do
			for i = 1, 4 do
				local n = 4
				table.insert(wave.l, { h = T.make("night_surge_" .. (if (i + way) % 4 < 2 then "b" else "a"), 1.02), way = way, x = (i - (n + 1) / 2) * 12.62 * way, seed = way })
			end
		end
		C:hint("Move", "Up on a stone!")
		C:shake(0.7, 1.4)
		C:rumble(0.6, 0.3, d.t - C:now())
		C:sound("amb_river", d.at, { vol = 1, pitch = 0.6, fade = 1.2 })
	end)
	C:frame(function(dt, t)
		if not wave then return end
		local d = wave.d
		local k = t - d.t
		local r = math.max(0, k) * d.speed
		if r > d.far + 14 then
			for _, q in wave.l do T.free(q.h) end
			T.flush()
			wave = nil
			C:hint(nil)
			return
		end
		local stand = math.clamp((k + 1.1) / 1.1, 0, 1) * math.clamp((d.far + 12 - r) / 22, 0, 1) -- it gathers, runs, and dies away
		stand = stand * stand * (3 - 2 * stand)
		for _, q in wave.l do
			local z = d.at.Z + q.way * (3 + r + 0.7 * sin(t * 1.3 + q.seed))
			local y = level - 4 * (1 - stand) + 0.25 * sin(t * 5 + q.seed * 2) * stand - 0.15
			T.put(q.h, CF(d.at.X + q.x, y, z) * CFrame.Angles(0, if q.way > 0 then pi else 0, 0))
		end
		T.flush()
		wave.spit -= dt
		if wave.spit < 0 and stand > 0.4 then
			wave.spit = if C.small then 0.22 else 0.11
			for _, way in { -1, 1 } do C:fx("splash", CF(d.at.X + math.random(-22, 22), level + 2.4, d.at.Z + way * (4 + r)), { size = 1.6 }) end
		end
		local me = C:me()
		if me and k > 0 then
			local near = math.clamp(1 - math.abs(math.abs(me.Position.Z - d.at.Z) - r) / 26, 0, 1)
			C:shake(0.5 * near, 0.12)
			C:rumble(0.8 * near, 0.4 * near, 0.1)
			if near > 0.85 and not wave.hit then
				wave.hit = true
				C:sound("slam", nil, { vol = 0.9, pitch = 0.6 })
				C:sound("splash", nil, { vol = 1, pitch = 0.45 })
			end
		end
	end)
	-- ── the one that itches ──
	C:on("ch_loose", function(d) loose = d.k end)
	C:on("ch_free", function(d)
		loose = 0
		C:hint(nil)
		C:shake(0.5, 0.9)
		C:rumble(1, 0.7, 0.5)
		C:sound("wood_crack", d.at, { pitch = 1.3 })
		C:fx("castHit", CF(d.at), { color = "#69e0c8", power = 1 })
		C:fx("splash", CF(V3(d.at.X, level, d.at.Z)), { size = 3 })
		for i = 0, 3 do C:after(i * 0.2, function() hoop(d.at, 40, 2.6, SEA, 0.16) end) end
	end)
	-- ───────── it sings, and you ring it back ─────────
	local need, turn = nil, false
	local NOTE = { "#ffb866", "#ffd9a0", "#ff9a6a", "#ffe9c8" }
	C:on("ch_note", function(d)
		local b = bells[d.i]
		if not b then return end
		b.glow, b.amp = 1.6, math.max(b.amp, if d.own then 0.75 else 0.4)
		b.till, b.want = 0, 0.02
		b.light.Color = if d.own then BRONZE else SEA
		b.sung = if d.own then nil else C:now()
		local at = b.a.Position + V3(0, 3.5, 0)
		hoop(b.a.Position, if d.own then 26 else 16, 1.6, if d.own then BRONZE else SEA, 0.16)
		C:fx("sparkle", CF(at), { color = if d.own then NOTE[d.i] else "#69e0c8", size = 2, time = 0.8 })
		if S and S.Parent and not d.own then -- from its throat to the bell: look where it goes
			local rig = C:rig(S)
			local ok, cf = pcall(function() return rig and rig:boneCF("Jaw") end)
			local from = if ok and cf then cf.Position else S.Position + V3(0, 9, 0)
			local w, t0, stop = Draw.wisp(SEA, 0.55, 1), 0, nil -- a breath of light, going over in an arch
			stop = C:frame(function(dt)
				t0 += dt
				local u = math.min(1, t0 / 0.35)
				w.set(from, from:Lerp(at, u), 0.9, 1 - math.clamp((t0 - 0.4) / 0.6, 0, 1))
				if t0 > 1 then
					stop()
					w.free()
				end
			end)
			C:keep(w.free)
		end
		if d.own then C:rumble(0.45, 0.3, 0.2) end
	end)
	C:on("ch_turn", function(d)
		turn, need = d.on, d.need
		if d.on and (C.songTold or 0) < 1 then
			C.songTold = 1
			C:hint("Cast", "Ring them back to it, in order")
			C:after(8, function() C:hint(nil) end)
		elseif not d.on then C:hint(nil) end
	end)
	C:on("ch_wrong", function()
		C:shake(0.25, 0.4)
		C:rumble(0.5, 0.5, 0.25)
		if S then hoop(S.Position, 18, 1.1, HOT, 0.14) end
	end)
	C:on("ch_right", function(d)
		C:rumble(0.7, 0.4, 0.5)
		for i = 0, 3 do C:after(i * 0.16, function() for _, b in bells do b.glow = 1.3 b.amp = 0.3 end if S then hoop(S.Position, 20 + 8 * i, 1.8, BRONZE, 0.12) end end) end
	end)
	C:frame(function(_, t)
		if turn and need and bells[need] then bells[need].glow = math.max(bells[need].glow, 0.55 + 0.35 * sin(t * 5)) end
	end)
	-- ── over your head ──
	C:on("ch_leap", function(d)
		local flat = (d.to - d.from) * FLAT
		local run = flat.Magnitude + d.high * 0.7
		local T0, T1 = d.t, d.t + (run + 5) / d.pace -- its nose goes in
		local T2 = d.t + 62 / d.pace -- its tail comes out
		local T3 = T1 + 62 / d.pace
		local out_, in_, drip, thumped = false, false, 0, false
		C:sound("tell_blow", d.from, { vol = 0.7 })
		hoop(d.from, 9, 0.8, SEA, 0.2)
		local stop
		stop = C:frame(function(_, t)
			local me = C:me()
			local function near(p) return if me then math.clamp(1.25 - (me.Position - p).Magnitude / 55, 0.1, 1) else 0.3 end
			if t > T0 and not out_ then
				out_ = true
				local k = near(d.from)
				C:shake(0.7 * k, 0.8)
				C:rumble(k, 0.6 * k, 0.4)
				C:sound("splash", d.from, { vol = 1, pitch = 0.55 })
				for i = 1, if C.small then 3 else 7 do C:fx("splash", CF(V3(d.from.X + sin(i * 2.4) * 2.4, level + 0.2, d.from.Z + cos(i * 2.4) * 2.4)), { size = 3.4 }) end
				hoop(d.from, 30, 2.4, SEA, 0.22)
				C:sound("whoosh", d.from:Lerp(d.to, 0.5) + V3(0, d.high, 0), { pitch = 0.45, vol = 1 })
			end
			if t > drip and t > T0 and t < T3 then -- it streams
				drip = t + (if C.small then 0.16 else 0.07)
				local u = math.clamp((t - T0) / (T1 - T0), 0, 1) * math.random()
				if t > T1 then u = 1 - math.clamp(1 - (t - T2) / (T3 - T2), 0, 1) * math.random() end
				local p = d.from + flat * u
				C:fx("splash", CF(p + V3(0, 4 * d.high * u * (1 - u) - 1.5, 0)), { size = 0.7 })
				if math.random() < 0.5 then C:fx("splash", CF(V3(p.X + math.random(-2, 2), level + 0.1, p.Z + math.random(-2, 2))), { size = 0.5 }) end
				if t < T2 then C:fx("splash", CF(V3(d.from.X, level + 0.1, d.from.Z)), { size = 1.2 }) end
				if t > T1 then
					C:fx("splash", CF(V3(d.to.X, level + 0.1, d.to.Z)), { size = 2.2 })
					C:rumble(0.35 * near(d.to), 0.3 * near(d.to), 0.1)
				end
			end
			if t > T1 and not in_ then
				in_ = true
				local k = near(d.to)
				C:shake(0.9 * k, 1.1)
				C:rumble(k, 0.8 * k, 0.6)
				C:sound("splash", d.to, { vol = 1, pitch = 0.42 })
				C:sound("slam", d.to, { vol = 0.7, pitch = 0.6 })
				for i = 1, if C.small then 4 else 9 do C:fx("splash", CF(V3(d.to.X + sin(i * 2.4) * 3, level + 0.2, d.to.Z + cos(i * 2.4) * 3)), { size = 4 }) end
				for i = 0, 2 do C:after(i * 0.22, function() hoop(d.to, 46 - 8 * i, 2.8, SEA, 0.24) end) end
				for _, b in bells do b.amp = math.max(b.amp, 0.25) b.glow = 0.8 end -- the wave sets them all murmuring
				C:sound("bell_tower", bells[1] and bells[1].a.Position or d.to, { pitch = 0.6, vol = 0.3 })
			end
			if t > T3 + 0.2 then stop() end
		end)
	end)
	C:on("ch_hush", function()
		turn = false
		for i, b in bells do C:after(i * 0.25, function()
			C:sound("bench_crack", b.a.Position, { pitch = 0.6, vol = 0.8 })
			C:fx("dust", CF(b.a.Position + V3(0, 3, 0)), { size = 1 })
			b.amp, b.dead = 0, true
			b.light.Color = Color3.fromHex("#5a6a78")
		end) end
	end)
end
