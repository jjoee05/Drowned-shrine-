--!nonstrict
-- The unicorn's glade as you see and feel it: the score of hoofprints you walk by, empty hands, hoofbeats that may be missing, light on the water that may be missing, the hand and the nose. Owner: missions (glade).
local Still = require("./_wood_still")
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local MOON, TAR, WARM = Color3.fromHex("#dfe9ff"), Color3.fromHex("#4a3b2a"), Color3.fromHex("#ffe2b0")
return function(C)
	local Draw = C.Draw
	local T = C.Ui and C.Ui.Theme
	Still.gutter(C)
	local centre, uni = nil, nil
	local walkers = {} -- actors with hooves: { a, last, run }
	local function hooves(a) if a then walkers[a] = walkers[a] or { last = a.Position, run = 0 } end end
	C:on("gl_begin", function(d)
		centre, uni = d.centre, d.actor
		hooves(uni)
	end)
	C:on("gl_calm", function(d) C:hold(if d.on then "none" else nil) end)

	-- ── the score: two rows of prints running to a line. Top: what it's about to do. Bottom: what you did ──
	local score, strip, mine = nil, nil, {}
	local W, AHEAD, BEHIND = 760, 3.4, 2.6
	local function X(t, now) return 40 + (t - now + BEHIND) / (AHEAD + BEHIND) * (W - 80) end
	local function closeStrip()
		if strip then strip.f:Destroy() strip = nil end
	end
	C:keep(closeStrip)
	local function openStrip()
		if strip or not T then return end
		local s = C.Ui.stage()
		local f = T.box(s, UDim.new(0.5, 0), UDim.new(1, -210), W, 150, { anchor = { 0.5, 1 }, name = "Hoofprints" })
		local page = T.parchment(f, 0, 0, W, 150, { tone = "old", seed = 31 })
		T.text(page, "It", 14, 26, 60, 40, { font = T.F.hand, size = 32, color = T.C.ink, v = "m" })
		T.text(page, "You", 14, 86, 60, 40, { font = T.F.hand, size = 32, color = T.C.ink, v = "m" })
		local x = X(0, 0)
		T.line(f, x, 14, x, 136, 5, T.C.wax, { round = true, z = 9 })
		strip = { f = f, prints = {}, word = T.text(f, "", 0, -46, W, 40, { font = T.F.hand, size = 34, color = T.C.paperLight, align = "c", v = "m", z = 9 }) }
		for i = 1, 40 do
			local p = T.box(f, 0, 0, 15, 21, { anchor = { 0.5, 0.5 }, corner = 0.5, color = T.C.ink, z = 7 })
			p.Visible = false
			strip.prints[i] = p
		end
	end
	C:on("gl_score", function(d)
		score = if #d.segs > 0 then d.segs else nil
		if not score then closeStrip() end
	end)
	local function on(t) -- is it walking at that moment?
		local r = false
		for _, s in score or {} do if s.t <= t then r = s.on end end
		return r
	end
	local stepT, was, myLast = 0, nil, nil
	C:frame(function(dt, now)
		if not score then return end
		openStrip()
		local me = C:me()
		local going = false
		if me then
			going = myLast ~= nil and ((me.Position - myLast) * FLAT).Magnitude / math.max(dt, 1e-3) > 2.2
			myLast = me.Position
		end
		stepT += dt
		if stepT > 0.3 then
			stepT = 0
			table.insert(mine, { t = now, on = going })
			while mine[1] and mine[1].t < now - BEHIND do table.remove(mine, 1) end
		end
		local s = on(now)
		if was ~= nil and s ~= was then C:rumble(0.12, 0.28, if s then 0.07 else 0.14) end
		was = s
		if not strip then return end
		local n = 0
		local function put(x, y, good, wide)
			n += 1
			local p = strip.prints[n]
			if not p then return end
			p.Visible = true
			p.Position = UDim2.fromOffset(x, y)
			p.Size = UDim2.fromOffset(if wide then 9 else 15, if wide then 9 else 21)
			p.BackgroundColor3 = if good == nil then T.C.ink elseif good then T.C.good else T.C.bad
		end
		local g = 0.3
		for i = math.ceil((now - BEHIND) / g), math.floor((now + AHEAD) / g) do
			local t = i * g
			put(X(t, now), 46 + (if i % 2 == 0 then 8 else -8), nil, not on(t))
		end
		for i, m in mine do put(X(m.t, now), 106 + (if i % 2 == 0 then 8 else -8), m.on == on(m.t), not m.on) end
		for i = n + 1, #strip.prints do strip.prints[i].Visible = false end
		local soon = on(now + 0.7)
		local word = if soon ~= s then (if soon then "it's lifting a foot…" else "it's slowing…") else (if s then "walk" else "stand still")
		if strip.word.Text ~= word then strip.word.Text = word end
	end)

	-- ── hooves, and the light it leaves on the water ──
	local pair, lights = nil, {}
	local function dark()
		for _, l in lights do for _, p in l do Draw.free(p) end end
		table.clear(lights)
	end
	C:keep(dark)
	C:on("gl_two", function(d)
		pair = d
		hooves(d.real)
		hooves(d.wrong)
		dark()
		for i, a in { d.real, d.wrong } do
			if a and not a:GetAttribute("Absent") then
				lights[a] = {}
				for k = 1, 5 do lights[a][k] = Draw.stroke(Vector3.zero, V3(1, 0, 0), 0.2, MOON, { trans = 0.35 }) end
			end
		end
		C:sound("amb_hush", nil, { vol = 0.4, fade = 0.5 })
	end)
	C:on("gl_twoEnd", function()
		pair = nil
		dark()
	end)
	C:frame(function(dt, t)
		for a, w in walkers do
			if not a.Parent then
				walkers[a] = nil
				continue
			end
			local step = ((a.Position - w.last) * FLAT).Magnitude
			w.last = a.Position
			if step > 20 then continue end
			w.run += step
			if w.run > (if step / math.max(dt, 1e-3) > 14 then 5 else 2.6) then
				w.run = 0
				if not a:GetAttribute("Quiet") then
					C:sound("hoof", a.Position, { vol = 0.75, rolloff = 75, pitch = 1.1 })
					C:fx("sparkle", CFrame.new(a.Position + V3(0, 0.2, 0)), { small = true, color = "#dfe9ff" })
				end
			end
		end
		if pair and centre then
			for a, l in lights do
				if a.Parent then
					local v = (centre - a.Position) * FLAT
					local dir = if v.Magnitude > 0.1 then v.Unit else Vector3.xAxis
					local side = V3(-dir.Z, 0, dir.X)
					for k, p in l do -- a white shape, upside down and in pieces, as still water does it
						local at = V3(a.Position.X, centre.Y + 0.05, a.Position.Z) + dir * (6 + k * 2.1) + side * math.sin(t * 1.3 + k * 1.7) * 0.35
						local wide = (2.6 - k * 0.38) * (0.85 + 0.15 * math.sin(t * 2.1 + k))
						Draw.setStroke(p, at - side * wide, at + side * wide, 0.16)
					end
				end
			end
		end
	end)

	-- ── bushes with boots ──
	local bushes = {}
	C:on("gl_bush", function(d)
		if not d.actor then return end
		bushes[d.actor] = if d.gone then nil else d.actor.Position
		if d.gone then C:rumble(0.3, 0.2, 0.12) end
	end)
	C:every(0.55, function()
		for a, last in bushes do
			if not a.Parent then bushes[a] = nil elseif (a.Position - last).Magnitude > 0.5 then
				bushes[a] = a.Position
				C:fx("leafburst", CFrame.new(a.Position + V3(0, 1, 0)), { small = true })
			end
		end
	end)
	-- the net: tarred string over its back
	local net = nil
	local function dropNet()
		for _, p in net and net.s or {} do Draw.free(p) end
		net = nil
	end
	C:keep(dropNet)
	C:on("gl_net", function(d)
		if not d.on then
			dropNet()
			return
		end
		if net or not d.actor then return end
		net = { a = d.actor, s = {} }
		for i = 1, 14 do net.s[i] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.09, TAR, { mat = "Fabric" }) end
		C:shake(0.2, 0.3)
		C:rumble(0.6, 0.3, 0.25)
	end)
	C:frame(function(_, t)
		if not net or not net.a.Parent then return end
		local cf = net.a.CFrame
		for i = 1, 7 do -- ribs over the back, ropes along it
			local z = -3.6 + i * 0.95
			local j = math.sin(t * 9 + i) * 0.12
			Draw.setStroke(net.s[i], (cf * CFrame.new(-2.4, 1.2, z)).Position, (cf * CFrame.new(0.2 + j, 6.7, z + j)).Position, 0.09)
			Draw.setStroke(net.s[7 + i], (cf * CFrame.new(0.2 + j, 6.7, z + j)).Position, (cf * CFrame.new(2.4, 1.2, z + 0.4)).Position, 0.09)
		end
	end)

	-- ── your hand, its nose ──
	local hand, grab, ringS, glow = nil, nil, {}, 0
	local function off()
		hand = nil
		if grab then grab() grab = nil end
		for _, p in ringS do Draw.free(p) end
		table.clear(ringS)
		C:hint(nil)
	end
	C:keep(off)
	C:on("gl_hand", function(d)
		if d.off then
			off()
			return
		elseif d.at then
			off()
			hand = { t0 = d.t0, at = d.at, side = d.side, k = 0, ok = false }
			C:gesture("reach", 0.7)
			C:hint("Cast", "Hold out your hand, and follow its nose")
			for i = 1, 12 do ringS[i] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.05, MOON, { trans = 0.2 }) end
			grab = C:grab({ "Cast" }, function(_, down)
				if hand then hand.down = down end
				C:send("hand", { on = down })
			end)
		elseif hand then
			hand.k, hand.ok = d.k, d.ok
		end
	end)
	local tickT = 0
	C:frame(function(dt, now)
		if not hand then return end
		local t = now - hand.t0
		local nose = hand.at + hand.side * (0.75 * math.sin(t * 1.15)) + V3(0, 0.42 * math.sin(t * 1.9 + 1), 0) -- the server judges by the same line
		glow += ((if hand.ok then 1 else 0) - glow) * math.min(1, dt * 7)
		local r = 0.5 - 0.22 * glow
		local out = (nose - C:eye())
		local fwd = if out.Magnitude > 0.1 then out.Unit else Vector3.zAxis
		local right = fwd:Cross(Vector3.yAxis).Unit
		local up = right:Cross(fwd)
		local n = #ringS
		for i, p in ringS do -- closes round the nose, and lights up as far as you've got
			local a, b = (i - 1) / n * 2 * math.pi, i / n * 2 * math.pi
			Draw.setStroke(p, nose + (right * math.sin(a) + up * math.cos(a)) * r, nose + (right * math.sin(b) + up * math.cos(b)) * r, 0.03 + 0.03 * glow)
			p.Color = if i / n <= hand.k + 0.01 then WARM else MOON
		end
		tickT -= dt
		if tickT <= 0 then
			tickT = 0.9
			if hand.ok then
				C:rumble(0.16, 0.05, 0.3) -- it breathes into your palm
				C:fx("mist", CFrame.new(nose), { small = true, size = 0.3 })
			end
		end
	end)
	C:on("gl_given", function(d)
		C:rumble(0.3, 0.5, 0.5)
		C:sound("unicorn_chime", nil, { vol = 0.9 })
		for i = 1, 8 do C:after(i * 0.12, function() C:fx("sparkle", CFrame.new(d.at + V3(math.sin(i * 0.8) * i, 0.4, math.cos(i * 0.8) * i)), { color = "#dfe9ff" }) end) end
	end)
	C:on("gl_taken", function(d)
		C:shake(0.5, 0.5)
		C:rumble(0.9, 0.6, 0.4)
		C:fx("ghost", CFrame.new(d.at + V3(0, 4, 0)), {})
		C:sound("sting_wrong", nil, { vol = 0.7 })
	end)
end
