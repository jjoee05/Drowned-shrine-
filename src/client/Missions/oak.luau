--!nonstrict
-- The Falling Oak, the part you see and feel: grain that only shows by grazing lantern light, the chalk, the swing, the two-handled saw, the leaning shadow, the fall. Owner: missions.
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local SAP, CHALK = Color3.fromHex("#ffb45e"), Color3.fromHex("#f3e9d2")
return function(C)
	local Draw = C.Draw
	local grain, notched = nil, false

	-- ── the grain ──
	-- each face of the trunk carries six long threads. Straight on they are bark; with the light along the bark they burn. They slant towards the way the tree wants to go.
	local ghost, ghostAt = {}, 0
	local function dirOf(g, deg) local a = math.rad(deg) return g.fwd * math.cos(a) + g.left * math.sin(a) end
	C:on("oak_grain", function(g)
		if grain then return end
		grain = g
		for i, s in g.spots do
			local across = Vector3.yAxis:Cross(s.n).Unit
			s.threads, s.seen, s.k, s.read = {}, 0, 0, false
			-- which way "towards the lean" lies on this face; on a face that looks along the lean the threads bow out instead
			local pull = dirOf(g, math.sign(g.lean) * 90)
			local slant = pull:Dot(across) * math.abs(g.lean) / 23
			for r = 1, 6 do
				local pts = {}
				for j = 0, 7 do
					local h = -2.7 + j * 0.95
					local x = (r - 3.5) * 0.85 + slant * (j * 0.42) + math.sin(j * 1.3 + r * 2.1 + i) * 0.16
					local from = s.at + across * x + V3(0, h, 0) + s.n * 6
					local hit = Draw.ray(from, -s.n * 12)
					pts[j] = if hit then hit.Position + s.n * 0.06 else s.at + across * x + V3(0, h, 0)
				end
				local parts = {}
				for j = 0, 6 do
					parts[j + 1] = Draw.stroke(pts[j], pts[j + 1], 0.07 + 0.03 * math.sin(j + r), SAP, { trans = 1 })
					C:keep(function() Draw.free(parts[j + 1]) end)
				end
				table.insert(s.threads, { parts = parts, off = math.random() })
			end
			s.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(s.at + s.n * 1.2) })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = SAP, 11, 0
			l.Parent = s.lamp
			s.light = l
		end
	end)
	C:on("oak_read", function(d)
		local s = grain and grain.spots[d.i]
		if not s then return end
		s.read, s.flash = true, 1
		C:sound("grain_read", s.at)
		C:fx("glowrune", CFrame.new(s.at + s.n), { color = "#ffb45e" })
	end)
	C:frame(function(dt, t)
		if not grain or notched then return end
		local eye, look = C:eye()
		local hinting = false
		for i, s in grain.spots do
			local v = eye - s.at
			local dist = v.Magnitude
			local graze = v.Unit:Dot(s.n) -- 1 = straight on, 0 = right along the bark
			local want = 0
			if dist < 26 then
				local lit = math.clamp(1 - math.abs(graze - 0.34) / 0.3, 0, 1)
				local aim = math.clamp((look:Dot(-v.Unit) - 0.72) / 0.2, 0, 1)
				want = lit * aim * math.clamp((26 - dist) / 8, 0, 1)
				if dist < 17 and aim > 0.6 and lit < 0.15 and not s.read then hinting = true end
				if want > 0.4 and dist < 16.5 and not s.read then
					s.seen += dt
					if s.seen > 1.1 and not s.sent then
						s.sent = true
						C:send("grain", { i = i })
						C:after(1.5, function() s.sent = s.read end)
					end
				else s.seen = math.max(0, s.seen - dt * 0.5) end
			end
			if s.read then want = math.max(want, 0.35) end
			s.flash = math.max(0, (s.flash or 0) - dt * 0.8)
			s.k += (want - s.k) * math.min(1, dt * 6)
			s.light.Brightness = s.k * 1.2 + s.flash * 2
			if s.k > 0.01 or s.dark ~= true then
				s.dark = s.k <= 0.01
				for _, th in s.threads do
					local run = (t * 0.45 + th.off) % 1.25 * 8 -- sap creeping up the thread
					for j, p in th.parts do
						local bead = math.max(0, 1 - math.abs(j - run) * 0.8)
						p.Transparency = 1 - s.k * (0.35 + 0.6 * bead) - s.flash * 0.4
					end
				end
			end
		end
		if hinting and os.clock() - (C.creakT or -9) > 5 then -- you are staring at it too straight: it creaks, a little to the side
			C.creakT = os.clock()
			C:sound("creak_soft", eye + look * 8, { vol = 0.35 })
		end
		-- where a notch cut from here would point: a chalk line running out from the trunk to the stakes
		if os.clock() - ghostAt > 0.12 then
			ghostAt = os.clock()
			local r = C:me()
			local f = r and (r.Position - grain.center) * FLAT
			local deg = f and math.deg(math.atan2(f:Dot(grain.left), f:Dot(grain.fwd))) or 99
			local on = f ~= nil and f.Magnitude < grain.r + 11 and math.abs(deg) < 40
			deg = math.clamp(deg, -28, 28)
			if on then
				local d = dirOf(grain, deg)
				for i = 1, 9 do
					local a = grain.center + d * (grain.r + 1 + i * 4)
					local g1, g2 = Draw.ground(a, 14, 40), Draw.ground(a + d * 2.1, 14, 40)
					if not ghost[i] then ghost[i] = Draw.stroke(g1, g2, 0.2, CHALK, { mat = "SmoothPlastic" }) end
					Draw.setStroke(ghost[i], g1 + V3(0, 0.08, 0), g2 + V3(0, 0.08, 0), 0.2)
					ghost[i].Transparency = 0.25 + i * 0.07
				end
			elseif ghost[1] then
				for i, p in ghost do Draw.free(p) ghost[i] = nil end
			end
		end
	end)
	C:keep(function() for _, p in ghost do Draw.free(p) end end)

	-- ── the notch ──
	C:on("oak_chalk", function(d)
		if notched then return end
		notched = true
		for i, p in ghost do Draw.free(p) ghost[i] = nil end
		for _, s in grain and grain.spots or {} do
			s.light.Brightness = 0
			for _, th in s.threads do for _, p in th.parts do p.Transparency = 1 end end
		end
		-- two chalk strokes on the bark, a mouth for the axe
		local across = Vector3.yAxis:Cross(d.dir).Unit
		local face = d.at + d.dir * 0.4
		local marks = { Draw.stroke(face - across * 2.4 + V3(0, 1.3, 0), face + across * 2.4 + V3(0, 1.3, 0), 0.16, CHALK, { mat = "SmoothPlastic" }), Draw.stroke(face - across * 2.4 - V3(0, 1, 0), face + across * 2.4 - V3(0, 1, 0), 0.16, CHALK, { mat = "SmoothPlastic" }) }
		local w, release, last, phase = nil, nil, 0, 0
		local function stop()
			if release then release() release = nil end
			if w then w.destroy() w = nil end
			C:hint(nil)
			C:hold(nil)
		end
		local done = false
		C:frame(function(dt)
			if done then return end
			local r = C:me()
			local near = r and ((r.Position - d.at) * FLAT).Magnitude < 11 and C:aimingAt(d.at) > 0.5
			if near and not w then
				w = C:ui("swing")
				C:hold("axe")
				C:hint("Cast", "Swing when the axe hangs true")
				release = C:grab({ "Cast" }, function(_, down)
					if not down or os.clock() - last < 0.62 or not w then return end
					last = os.clock()
					local x = math.abs(math.sin(phase))
					local q = math.clamp(1 - math.max(0, x - (if C:easy() then 0.16 else 0.07)) / 0.62, 0, 1)
					w.hit(q)
					local lag = C:gesture("chop", 1.9)
					C:send("chop", { q = q })
					C:after(math.max(0.03, lag), function()
						C:shake(0.1 + 0.14 * q, 0.2)
						C:rumble(0.5 + 0.4 * q, 0.3, 0.12)
					end)
				end)
			elseif not near and w then stop() end
			if w then
				if os.clock() - last > 0.45 then phase += dt * (2.5 + C.depth * 1.3) end
				w.set(math.sin(phase))
			end
		end)
		C:on("oak_chop", function(x)
			C.depth = x.k
			if w then w.fill(x.k) end
		end)
		C:on("oak_chopdone", function()
			done = true
			stop()
			for _, m in marks do Draw.free(m) end
		end)
	end)
	C.depth = 0

	-- ── the saw ──
	local saw, mine, track, grab = nil, nil, nil, nil
	local beats, swing, swingGoal, bind, lean = {}, 0, 0, false, 0
	local function letgoSaw()
		if grab then grab() grab = nil end
		if track then track.destroy() track = nil end
		mine = nil
		C:hint(nil)
		C:hold(nil)
	end
	C:on("oak_saw", function(d)
		saw = d
		beats = {}
		-- the blade slides with the strokes; the server only knows where it lies
		local home = CFrame.lookAt(d.at, d.at + d.perp)
		C:drive(d.actor, function(t) return home * CFrame.new(if bind then math.sin(t * 40) * 0.02 else 0, -0.2, -swing * 2.6) end)
	end)
	C:on("oak_sawdone", function()
		saw = nil
		letgoSaw()
	end)
	C:on("beat", function(b)
		beats[b.i] = b
		beats[b.i - 8] = nil
		if track then track.add(b.i, b.t, b.side) end
	end)
	local function pull(action)
		local side = if action == "Cast" then 1 else 2
		local now, best, bd = C:now(), nil, 0.5
		for i, b in beats do
			local off = math.abs(b.t - now)
			if not b.used and (mine.both or b.side == mine.side) and off < bd and (mine.both == false or b.side == side) then best, bd = b, off end
		end
		if not best then
			if track then track.late() end
			C:rumble(0.2, 0, 0.08)
			return
		end
		best.used = true
		swingGoal = if best.side == 1 then 1 else -1
		C:gesture("saw", 1.4)
		C:send("saw", { i = best.i, e = math.max(0, bd - (if C:easy() then 0.1 else 0.03)) })
	end
	C:on("saw_me", function(d)
		if not d.on then
			letgoSaw()
			return
		end
		if track then
			mine = d
			track.role(d.both, d.side)
			return
		end
		mine = d
		C:hold("saw")
		track = C:ui("beat", { both = d.both, side = d.side })
		for i, b in beats do if b.t > C:now() then track.add(i, b.t, b.side) end end
		C:hint(if d.both then "Ward" else if d.side == 1 then "Cast" else "Ward", if d.both then "Left hand, right hand, on the line" else "Pull on the line, then let them have it")
		C:after(7, function() if track then C:hint("Back", "Let go of the saw") end end)
		grab = C:grab({ "Cast", "Ward", "Dodge" }, function(action, down)
			if not down then return end
			if action == "Dodge" then C:send("letgo") else pull(if mine and not mine.both then (if mine.side == 1 then "Cast" else "Ward") else action) end
		end)
	end)
	C:on("stroke", function(d)
		swingGoal = if d.side == 1 then 1 else -1
		if track then track.judge(d.i, d.q, d.streak) end
		if saw then
			local r = C:me()
			if r and (r.Position - saw.at).Magnitude < 20 then
				C:shake(0.05 + 0.05 * d.q, 0.15)
				if mine then C:rumble(0.12 + 0.2 * d.q, 0.25, 0.09) end
			end
		end
	end)
	C:on("oak_bind", function(d) bind = d.on end)
	C:on("wedge", function(d)
		C:shake(0.16, 0.2)
		C:gesture("chop", 2)
		C:fx("dust", CFrame.new(d.at), {})
	end)
	C:on("knock", function(d)
		C:shake(0.05, 0.12)
		C:rumble(0.25, 0, 0.06)
		if d.by and saw then C:fx("dust", CFrame.new(d.at), { size = 0.4 }) end
	end)
	C:frame(function(dt)
		swing += (swingGoal - swing) * math.min(1, dt * 9)
		if track then track.step(C:now()) end
	end)

	-- ── ropes ──
	local ropes = {}
	local function sag(a, b, down, n)
		local l = {}
		for i = 0, n do
			local k = i / n
			l[i] = a:Lerp(b, k) - V3(0, 4 * down * k * (1 - k), 0)
		end
		return l
	end
	local function dropRopes()
		for _, r in ropes do for _, p in r.parts do Draw.free(p) end end
		ropes = {}
	end
	C:keep(dropRopes)
	C:on("oak_ropes", function(d)
		dropRopes()
		for i, r in d.list do
			ropes[i] = { at = r.at, side = r.side, top = d.top, parts = {}, tight = 0, goal = 0 }
			for j = 1, 9 do ropes[i].parts[j] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.32, Color3.fromHex("#a98556"), { mat = "Fabric" }) end
		end
	end)
	C:on("oak_rope", function(d) if ropes[d.i] then ropes[d.i].goal = 0.75 end end)
	local topShift = Vector3.zero
	C:frame(function(dt, t)
		for _, r in ropes do
			r.tight += (r.goal - r.tight) * math.min(1, dt * 5)
			r.jerk = math.max(0, (r.jerk or 0) - dt * 4)
			local top = r.top + topShift
			local foot = r.at + V3(0, 1.4 + r.tight * 1.6 + r.jerk * 0.4, 0)
			local l = sag(top, foot, 9 * (1 - r.tight) + 0.6 + math.sin(t * 1.7 + r.side) * 0.35, 9)
			for j, p in r.parts do Draw.setStroke(p, l[j - 1], l[j], 0.32) end
		end
	end)

	-- ── it hangs: the shadow on the ground says where it would land ──
	local steer, phi, sway, dial, hauling = nil, 0, 0, nil, nil
	local shade = {}
	local top = nil
	local function clearShade()
		for _, p in shade do Draw.free(p) end
		shade = {}
	end
	C:keep(clearShade)
	C:on("oak_steer", function(d)
		steer, phi = d, d.phi
		dial = C:ui("dial", { good = d.good, max = 40 })
		top = top or C:turnGroup("OakTop")
		C:shake(0.25, 1.2)
		C:rumble(0.4, 0.1, 0.8)
	end)
	C:on("oak_phi", function(d) phi, sway, lean = d.phi, d.sway, d.k end)
	C:on("oak_gust", function(d)
		C:shake(0.2, 1.4)
		local r = C:me()
		if r then C:fx("leafburst", CFrame.new(r.Position - d.dir * 12 + V3(0, 6, 0)), { dir = d.dir }) end
	end)
	C:on("oak_tug", function(d)
		for _, r in ropes do if r.side == d.side then r.jerk = if d.good then 1.4 else 0.7 r.goal = 1 end end
		if d.who == game:GetService("Players").LocalPlayer.UserId then
			C:shake(if d.good then 0.12 else 0.05, 0.2)
			C:rumble(if d.good then 0.6 else 0.25, 0.1, 0.1)
		end
	end)
	C:on("steer_me", function(d)
		if hauling then hauling() hauling = nil end
		C:hint(nil)
		if not d.on then return end
		C:hint("Cast", "Haul as the crown swings your way")
		hauling = C:grab({ "Cast", "Dodge" }, function(action, down)
			if not down then return end
			if action == "Dodge" then C:send("letgo") else
				C:gesture("reach", 2)
				C:send("tug")
			end
		end)
	end)
	local shadeT = 0
	C:frame(function(dt, t)
		if not steer then return end
		if dial then dial.set(phi, sway) end
		local d = dirOf(steer, phi + sway * 1.4)
		local axis = Vector3.yAxis:Cross(d)
		local tilt = math.rad(0.4 + 1.2 * lean + 0.35 * sway * lean + 0.12 * math.sin(t * 9) * lean)
		topShift = d * math.sin(tilt) * 34
		if top then
			local h = CFrame.new(steer.center.X, steer.center.Y + 4, steer.center.Z) + d * 5
			top.set(h * CFrame.fromAxisAngle(axis, tilt) * h:Inverse())
		end
		shadeT += dt
		if shadeT > 0.07 then
			shadeT = 0
			local side = V3(-d.Z, 0, d.X)
			local ok = math.abs(phi) < steer.good
			for i = 1, 11 do -- dark, long, tapering: the oak's own shadow leaning out over the lane
				local a = steer.center + d * (steer.r + i * 5.2)
				local g1, g2 = Draw.ground(a, 14, 40), Draw.ground(a + d * 5.4, 14, 40)
				if not shade[i] then shade[i] = Draw.stroke(g1, g2, 1, Color3.fromHex("#120d08"), { mat = "SmoothPlastic", trans = 0.45 }) end
				Draw.setStroke(shade[i], g1 + V3(0, 0.05, 0), g2 + V3(0, 0.05, 0), 5.2 - i * 0.2 + math.sin(t * 3 + i) * 0.2)
				shade[i].Size = V3(shade[i].Size.X, 0.06, shade[i].Size.Z)
				shade[i].Color = Color3.fromHex(if ok then "#1d2a17" else "#2a120c")
			end
			for s = 1, 2 do -- the edges glow so that it can be read on a small screen
				local e = side * (if s == 1 then 2.8 else -2.8)
				local a, b = steer.center + d * (steer.r + 6) + e, steer.center + d * (steer.r + 58) + e * 0.7
				local k = 11 + s
				local g1, g2 = Draw.ground(a, 14, 40) + V3(0, 0.3, 0), Draw.ground(b, 14, 40) + V3(0, 0.3, 0)
				if not shade[k] then shade[k] = Draw.stroke(g1, g2, 0.14, SAP, {}) end
				Draw.setStroke(shade[k], g1, g2, 0.14)
				shade[k].Color = if ok then Color3.fromHex("#9fd08a") else SAP
				shade[k].Transparency = 0.45
			end
		end
	end)

	-- ── the fall ──
	C:on("oak_fall", function(d)
		if C:now() > d.t0 + (#d.angles + 6) * d.step then return end -- joined after it was all over: it already lies where it lies
		steer = nil
		if dial then dial.destroy() dial = nil end
		if hauling then hauling() hauling = nil end
		C:hint(nil)
		clearShade()
		dropRopes()
		top = top or C:turnGroup("OakTop")
		local h = CFrame.new(d.hinge)
		local over, struck, whoosh = false, false, 0
		C:frame(function(dt)
			if over then return end
			local x = (C:now() - d.t0) / d.step
			local i = math.floor(x)
			local a: number = if i < 1 then math.max(0, x) * (d.angles[1] or 0) elseif i >= #d.angles then d.angles[#d.angles] else d.angles[i] + (d.angles[i + 1] - d.angles[i]) * (x - i)
			if top then top.set(h * CFrame.fromAxisAngle(d.axis, a) * h:Inverse()) end
			whoosh += dt
			local r = C:me()
			if not struck and whoosh > 0.22 then
				whoosh = 0
				local k = math.clamp(a / 1.5, 0, 1)
				C:shake(0.05 + 0.3 * k * k, 0.3)
				C:rumble(0.15 + 0.5 * k, 0.1, 0.2)
				C:fx("leafburst", CFrame.new(d.hinge + (Vector3.yAxis * math.cos(a) + d.dir * math.sin(a)) * 40), { size = 1 + k })
			end
			if not struck and x * d.step >= d.hit then
				struck = true
				local off = 60
				if r then -- how close did it come down to me
					local v = (r.Position - d.hinge) * FLAT
					local along = math.clamp(v:Dot(d.dir), 0, d.len)
					off = (v - d.dir * along).Magnitude
				end
				local k = math.clamp(1 - off / 70, 0.25, 1)
				C:shake(0.55 + 0.45 * k, 1.4)
				C:rumble(1, 0.8, 0.5)
				C:sound("tree_crash", d.hinge + d.dir * 30, { vol = 1 })
				C:sound("birds_scatter", d.hinge + V3(0, 30, 0), { delay = 0.8 })
				for i2 = 1, 6 do
					local p = Draw.ground(d.hinge + d.dir * i2 * 10, 20, 60)
					C:after(0.05 * i2, function()
						C:fx("dust", CFrame.new(p), { size = 3.4 })
						if i2 > 2 then C:fx("leafburst", CFrame.new(p + V3(0, 3, 0)), { size = 2.5 }) end
					end)
				end
			end
			if x > #d.angles + 4 then over = true end
		end)
	end)
	C:on("oak_land", function(d) if d.grade == "split" then C:sound("tree_split", d.at) end end)
	-- a little light on the sleeper in the stump
	C:on("oak_sleeper", function(d)
		local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(d.at + V3(0, 2.2, 0)) })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = SAP, 9, 0.9
		l.Parent = p
		C:frame(function(_, t) l.Brightness = 0.75 + 0.25 * math.sin(t * 1.9) end) -- it breathes
		C:every(3.3, function() C:sound("snore_small", d.at, { vol = 0.5 }) end)
	end)
end
