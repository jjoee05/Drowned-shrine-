--!nonstrict
-- The Drowned Bell, the part you see, hear and hold: rings on the water round everything that breathes, bells that answer a song, a rope that comes and goes in your hands, and where the teeth will land. Owner: missions (church).
local Still = require("./_wood_still")
local V3, CF, FLAT = Vector3.new, CFrame.new, Vector3.new(1, 0, 1)
local sin, cos, pi, rad = math.sin, math.cos, math.pi, math.rad
local HEMP, FOAM, BRONZE, GHOST = Color3.fromHex("#a98556"), Color3.fromHex("#bcd8d6"), Color3.fromHex("#ffcf86"), Color3.fromHex("#a9d8d0")
local PITCH = { 0.75, 0.84, 1, 1.12 }
return function(C)
	local Draw = C.Draw
	local dark = Still.gutter(C)
	local B, level = nil, 0
	local bells = {}

	-- ── rings on the water. Whatever stands in it and breathes makes them ──
	local rings, free = {}, {}
	local N = 10
	local function ring(at, r1, life, color, thick)
		if #rings > 9 then return end
		local r = table.remove(free) or {}
		for i = 1, N do if not r[i] then r[i] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.08, FOAM, { mat = "Glass" }) end end
		for i = 1, N do r[i].Color = color or FOAM end
		r.at, r.r1, r.life, r.t, r.thick = V3(at.X, level + 0.04, at.Z), r1, life, 0, thick or 0.1
		table.insert(rings, r)
	end
	C:keep(function()
		for _, l in { rings, free } do for _, r in l do for i = 1, N do Draw.free(r[i]) end end end
	end)
	C:frame(function(dt)
		for k = #rings, 1, -1 do
			local r = rings[k]
			r.t += dt / r.life
			if r.t >= 1 then
				table.remove(rings, k)
				for i = 1, N do r[i].CFrame = CF(0, -900, 0) end
				table.insert(free, r)
				continue
			end
			local rr = 0.5 + r.r1 * (1 - (1 - r.t) ^ 2)
			for i = 1, N do
				local a, b = i / N * 2 * pi, (i + 0.94) / N * 2 * pi
				Draw.setStroke(r[i], r.at + V3(cos(a) * rr, 0, sin(a) * rr), r.at + V3(cos(b) * rr, 0, sin(b) * rr), r.thick * (1 - 0.6 * r.t))
				r[i].Transparency = 0.25 + 0.75 * r.t
			end
		end
	end)

	-- ── the place ──
	C:on("ch_begin", function(d)
		if B then return end
		B, level = d, d.level
		for i, a in d.bells do
			local b = { a = a, i = i, amp = 0, ph = 0, glow = 0, hum = 0 }
			b.lamp = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = a.CFrame * CF(0, 4.4, -2.4) })
			b.light = Instance.new("PointLight")
			b.light.Color, b.light.Range, b.light.Brightness, b.light.Shadows = BRONZE, 20, 0.7, false
			b.light.Parent = b.lamp
			b.hoops = {}
			for k = 1, 8 do b.hoops[k] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.1, BRONZE, { trans = 1 }) end
			b.rope = {}
			for k = 1, 5 do b.rope[k] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.17, HEMP, { mat = "Fabric" }) end
			C:keep(function()
				for _, l in { b.hoops, b.rope } do for _, p in l do Draw.free(p) end end
			end)
			bells[i] = b
		end
		-- stubs of candle on the stones: this is where it can't feel you
		for _, cf in d.stones do
			local s = C:part({ Size = V3(0.34, 0.8, 0.34), Color = Color3.fromHex("#e6dcc0"), Material = Enum.Material.SmoothPlastic, CFrame = cf * CF(2.4, 0.4, 2) })
			local f = C:part({ Size = V3(0.14, 0.34, 0.14), Color = BRONZE, Material = Enum.Material.Neon, CFrame = s.CFrame * CF(0, 0.56, 0) })
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows = BRONZE, 15, 1.1, false
			l.Parent = f
			local seed = cf.Position.X
			C:every(0.12, function() l.Brightness = 1 + 0.18 * sin(C:now() * 9 + seed) * sin(C:now() * 5.3) end)
		end
		local sign = C:part({ Size = V3(6.6, 3.2, 0.25), Material = Enum.Material.Metal, Color = Color3.fromHex("#6d5a38"), CFrame = CFrame.lookAt(d.plaque, d.plaque + V3(0, 0, 1)), CastShadow = true })
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 60
		g.Parent = sign
		local l = Instance.new("TextLabel")
		l.AnchorPoint, l.Position, l.Size, l.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.9, 0.84), 1
		l.Text, l.TextScaled, l.TextColor3 = d.text, true, Color3.fromHex("#f0dcae")
		l.Font = Enum.Font.Antique
		l.Parent = g
	end)

	-- ── gates and levers ──
	local gates, late = {}, C.late
	C:on("ch_gates", function(d)
		for i = 1, 2 do
			local g = gates[i]
			if not g then
				local t = C:turnGroup("Gate" .. i)
				local down = t ~= nil and t.model:GetAttribute("Down") == true
				g = { t = t, base = if down then 1 else 0, k = if down then 1 else 0, v = 0 }
				gates[i] = g
			end
			if late then g.k = if d.shut[i] then 1 else 0 end
			g.goal = if d.shut[i] then 1 else 0
			g.live = os.clock() + 2.6
		end
		late = false
	end)
	C:frame(function(dt)
		for i, g in gates do
			if g.live > os.clock() then
				if g.goal > g.k then -- iron falls
					g.v += dt * 5
					g.k = math.min(1, g.k + g.v * dt)
					if g.k >= 1 then
						g.v = 0
						C:shake(0.25, 0.4)
						C:rumble(0.8, 0.3, 0.2)
						if g.t then ring(g.t.model:GetPivot().Position, 9, 1.6) end
					end
				elseif g.goal < g.k then g.k = math.max(0, g.k - dt * (0.75 + 0.3 * sin(C:now() * 14))) end
				if g.t then g.t.set(CF(0, -9 * (g.k - g.base), 0)) end
			end
			local rig = B and B.levers[i] and C:rig(B.levers[i])
			if rig then rig.pose.Arm = CFrame.Angles(rad(-70 * g.k), 0, 0) end
		end
	end)

	-- ── bells: they swing by the ring of the rope, hum when they have spoken, and answer when they are sung to ──
	C:on("ch_swing", function(d)
		local b = bells[d.i]
		if b then b.want, b.dir, b.t0 = d.a, d.dir, d.t end
	end)
	C:on("ch_toll", function(d)
		local b = bells[d.i]
		if not b then return end
		b.hum = C:now() + 6 + 4.5 * d.loud
		b.glow = 1.6
		ring(b.a.Position, 16 + 4 * d.loud, 2.4, BRONZE, 0.14)
		C:shake(0.05 + 0.05 * d.loud, 0.7)
		local me = C:me()
		if me and (me.Position - b.a.Position).Magnitude < 16 then C:rumble(0.5 + 0.15 * d.loud, 0.2, 0.6) end
	end)
	C:on("ch_still", function(d) if bells[d.i] then bells[d.i].hum, bells[d.i].want = 0, 0 end end)
	local rope = nil
	C:frame(function(dt, t)
		for i, b in bells do
			b.amp += ((b.want or 0) - b.amp) * math.min(1, dt * 1.8)
			if not (rope and rope.i == i) and t > b.hum then b.want = math.max(0, (b.want or 0) - dt * 0.12) end
			b.ph += dt * pi / (0.85 + 0.6 * math.min(1, b.amp)) -- the higher it swings the slower it goes
			local rig = C:rig(b.a)
			local ang = sin(b.ph) * b.amp * 1.15
			if rig then rig.pose.Bell, rig.pose.Clapper = CFrame.Angles(ang, 0, 0), CFrame.Angles(-ang * 0.7 + 0.25 * sin(b.ph - 0.6) * b.amp, 0, 0) end
			b.glow = math.max(0, b.glow - dt * 0.9)
			local humming = math.clamp(b.hum - t, 0, 1)
			b.light.Brightness = 0.7 + 2.6 * b.glow + 0.5 * humming * (0.6 + 0.4 * sin(t * 11))
			-- the hoop of light that answers a note. A flat note beats against the bell, and the hoop shivers
			local shiver = if b.flat then sin(t * 21) * 0.35 * math.min(1, b.glow) else 0
			local c, r = b.a.Position + V3(0, 4.4, 0), 3.4 + 0.9 * (1 - math.min(1, b.glow)) + shiver
			for k, p in b.hoops do
				if b.glow > 0.03 then
					local x, y = k / 8 * 2 * pi + t * 0.4, (k + 0.86) / 8 * 2 * pi + t * 0.4
					Draw.setStroke(p, c + V3(cos(x) * r, shiver * cos(x * 3), sin(x) * r), c + V3(cos(y) * r, shiver * cos(y * 3), sin(y) * r), 0.12)
					p.Transparency = 1 - math.min(0.85, b.glow)
				else p.Transparency = 1 end
			end
			-- the rope: from the wheel down to the stones, up and down with the swing
			local top, foot = b.a.CFrame * CF(1.9, 7.4, -1.2), b.a.CFrame * CF(1.2, 0.6, -2.5)
			local lift = sin(b.ph) * b.amp * 1.6
			local prev = top.Position
			for k, p in b.rope do
				local u = k / #b.rope
				local q = top.Position:Lerp(foot.Position, u) + V3(0, lift * u * u + (if k == #b.rope then 0 else -0.25 * sin(u * pi)), 0) + b.a.CFrame.RightVector * sin(t * 1.3 + k + i) * 0.1 * u
				Draw.setStroke(p, prev, q, if k == 4 then 0.4 else 0.17) -- the fourth length is the woolly part
				p.Color = if k == 4 then Color3.fromHex("#8c2f35") else HEMP
				prev = q
			end
		end
	end)

	-- ── the ones who sing ──
	local singers = {}
	C:on("ch_sing", function(d)
		singers[d.a] = { flat = d.flat }
		for k, i in d.notes do
			C:after(math.max(0, d.t + (k - 1) * d.gap - C:now()), function()
				if not d.a.Parent then return end
				local p = PITCH[i] * (if d.flat then 0.965 else 1)
				C:sound("wisp", d.a.Position + V3(0, 5, 0), { pitch = p * 1.3, vol = 1.1 * (d.vol or 1), rolloff = 150 })
				C:sound("phoenix_sing", d.a.Position + V3(0, 5, 0), { pitch = p * 0.7, vol = 0.28 * (d.vol or 1), rolloff = 120 })
				local b = bells[i]
				if b then
					b.glow, b.flat = 1.25, d.flat
					C:sound("bell_silver", b.a.Position, { pitch = PITCH[i] * 0.55, vol = 0.45, rolloff = 160 })
				end
			end)
		end
	end)
	C:on("ch_flick", function(d)
		C:gesture("reach", 1.4)
		for i = 1, 4 do
			local at = d.at + V3(sin(i * 2.1) * 1.6, 2, cos(i * 2.1) * 1.6)
			C:after(0.15 + i * 0.05, function()
				if d.rings then
					C:fx("splash", CF(at), { size = 0.4 })
					ring(at, 1.6, 1.1)
				else C:fx("mist", CF(at), { n = 1, size = 0.2 }) end
			end)
		end
	end)
	C:on("ch_gone", function(d)
		local cf, k = d.a.CFrame, 0
		C:drive(d.a, function() return cf * CF(0, -k, 0) end)
		C:frame(function(dt) if k < 9 then k += dt * 5.5 end end)
		C:sound("amb_hush", nil, { vol = 0.3, fade = 0.3 })
	end)
	C:on("ch_touch", function()
		dark.flash(0.35)
		C:shake(0.4, 0.5)
		C:rumble(0.9, 0.5, 0.35)
		C:sound("wisp", nil, { pitch = 1.3, vol = 1 })
	end)

	-- ── the thing in the water ──
	local ripT, wakeT, breathT, thumpT = 0, 0, 0, 0
	local heat, hush, drySince = 0, nil, 0
	C:on("ch_heat", function(d)
		heat = d.k
		if d.k > 0.02 then drySince = C:now() end
		if d.k > 0.12 and not hush and not rope then hush = C:ui("hush", { label = "What it can feel of you" }) end
		if hush then hush.set(d.k, 1, 0) end
	end)
	C:frame(function(dt, t)
		if not B then return end
		if hush and (rope or t - drySince > 1.5) then
			hush.destroy()
			hush = nil
		end
		local me = C:me()
		-- everybody who wades
		ripT -= dt
		if ripT <= 0 then
			ripT = 0.42
			for _, p in game:GetService("Players"):GetPlayers() do
				local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
				if r and r.Position.Y - 3 < level - 0.6 and r.Position.Y > level - 4 then
					local v = (r.AssemblyLinearVelocity * FLAT).Magnitude
					if v > 1.5 then ring(r.Position, 1 + v * 0.22, 1.1 + v * 0.03) end
				end
			end
		end
		breathT -= dt
		if breathT <= 0 then -- Miss Glim breathes, and the water knows it. The other one's water is like glass
			breathT = 1.7
			if B.glim.Parent then ring(B.glim.Position, 2.6, 1.6) end
		end
		local s = B.serpent
		if not s.Parent then return end
		local speed, depth = s:GetAttribute("Speed") or 0, s:GetAttribute("Depth") or 0
		local dist = if me then ((me.Position - s.Position) * FLAT).Magnitude else 99
		wakeT -= dt * math.max(0, speed) / 7
		if wakeT <= 0 and speed > 1 then
			wakeT = 0.55
			ring(s.Position, if depth < 1 then 5 else 3, 1.8, nil, if depth < 1 then 0.16 else 0.08)
			if depth > 1 then C:fx("mist", CF(s.Position + V3(0, 0.3, 0)), { n = 1, size = 0.7 }) end
			if dist < 60 then C:sound("serpent_move", s.Position, { vol = 0.5 * (1 - dist / 70), pitch = 0.8 }) end
		end
		local fear = math.max(heat - 0.35, if dist < 30 and speed > 1 then 0.5 * (1 - dist / 30) else 0)
		if fear > 0.08 and t > thumpT and s:GetAttribute("Anim") ~= "calm" and s:GetAttribute("Anim") ~= "sink" then
			thumpT = t + 1.1 - 0.6 * math.min(1, fear)
			C:sound("bench_thump", nil, { vol = 0.2 + 0.6 * math.min(1, fear), pitch = 0.52 })
			C:rumble(0.1 + 0.4 * math.min(1, fear), 0, 0.09)
		end
	end)
	C:on("ch_pass", function(d)
		C:shake(0.08, 1.4)
		C:rumble(0.35, 0, 1.2)
		C:sound("serpent_move", d.from, { vol = 1, pitch = 0.55 })
		for i = 0, 3 do C:after(i * 0.25, function() ring(d.from, 8 + i * 3, 2, nil, 0.14) end) end
	end)
	-- where the teeth will be: the water draws in, then closes
	local bite = nil
	local biteRim = {}
	local function clearBite()
		bite = nil
		for _, p in biteRim do Draw.fade(p, 0.25) end
		biteRim = {}
	end
	C:keep(clearBite)
	C:on("ch_strike", function(d)
		clearBite()
		bite = d
		for i = 1, 32 do biteRim[i] = Draw.stroke(Vector3.zero, V3(0, 1, 0), 0.2, "#ff8a4a", { trans = 0.3 }) end
		C:sound("tell_blow", d.at, { vol = 0.8 })
		local me = C:me()
		if me and ((me.Position - d.at) * FLAT).Magnitude < d.r + 1 then
			C:rumble(0.7, 0.5, 0.3)
			C:hint("Dodge", "Get out from under it!")
			C:after(1.4, function() if not rope then C:hint(nil) end end)
		end
	end)
	C:frame(function(_, t)
		if not bite then return end
		local k = math.clamp((t - bite.from) / (bite.t - bite.from), 0, 1)
		local y = math.max(level, bite.at.Y - 2.4) + 0.12
		for i = 1, 16 do
			local a, b = i / 16 * 2 * pi, (i + 0.9) / 16 * 2 * pi
			local r = bite.r
			Draw.setStroke(biteRim[i], V3(bite.at.X + cos(a) * r, y, bite.at.Z + sin(a) * r), V3(bite.at.X + cos(b) * r, y, bite.at.Z + sin(b) * r), 0.2)
			local w = rad(k * 200) -- sixteen teeth, pointing in and closing
			local r0, r1 = r, r * (1 - 0.85 * k)
			Draw.setStroke(biteRim[i + 16], V3(bite.at.X + cos(a + w) * r0, y, bite.at.Z + sin(a + w) * r0), V3(bite.at.X + cos(a + w + 0.1) * r1, y, bite.at.Z + sin(a + w + 0.1) * r1), 0.14 + 0.2 * k)
		end
	end)
	C:on("ch_bite", function(d)
		clearBite()
		local me = C:me()
		local k = if me then math.clamp(1 - (me.Position - d.at).Magnitude / 60, 0, 1) else 0
		C:shake(0.2 + 0.7 * k, 0.6)
		C:rumble(k, 0.6 * k, 0.4)
		for i = 1, 4 do C:fx("splash", CF(d.at + V3(sin(i * 1.7) * 3, 0.5, cos(i * 1.7) * 3)), { size = 2.2 }) end
		ring(d.at, 18, 2, nil, 0.2)
	end)

	-- ── the rope in your hands ──
	local function drawRope()
		local Ui = C.Ui
		local Theme = Ui.Theme
		local col = Theme.C
		local f = Theme.box(Ui.stage(), UDim.new(0.5, 0), UDim.new(1, -110), 520, 430, { anchor = { 0.5, 1 }, name = "Bellrope" })
		f.ClipsDescendants = true
		Theme.box(f, 260, 215, 16, 430, { anchor = { 0.5, 0.5 }, grad = { Theme.hex("#c9a673"), Theme.hex("#8a6a42") }, z = 2 })
		local ringF = Theme.box(f, 260, 215, 150, 92, { anchor = { 0.5, 0.5 }, corner = 0.5, stroke = 8, strokeColor = col.brass, z = 6 })
		local sally = Theme.box(f, 260, -200, 58, 150, { anchor = { 0.5, 0.5 }, corner = 26, color = Theme.hex("#8c2f35"), stroke = 3, strokeColor = col.shadow, z = 4 })
		for i = 0, 2 do Theme.box(sally, 0, 22 + i * 44, 58, 20, { color = if i == 1 then Theme.hex("#2f4f6e") else Theme.hex("#e8dcc0"), z = 5 }) end
		local glyph = Theme.box(f, 390, 215, 70, 70, { anchor = { 0.5, 0.5 }, z = 7 })
		local word = Theme.text(f, "", 10, 180, 190, 70, { font = Theme.F.head, size = 40, color = col.brassLight, align = "r", v = "m", scaled = true, z = 9, stroke = 2, strokeColor = col.shadow })
		local shown = nil
		return {
			step = function(st, now)
				if not st then return end
				if shown ~= st.i then
					shown = st.i
					for _, c in glyph:GetChildren() do c:Destroy() end
					Theme.glyph(glyph, if st.side == 1 then "Cast" else "Ward", 35, 35, 66, { z = 8 })
				end
				local u = math.clamp((st.t - now) / st.len, -0.5, 1)
				sally.Position = UDim2.fromOffset(260, 215 + (if st.side == 1 then -1 else 1) * sin(u * pi / 2) * 300) -- quick at the ring, slow at the ends, as ropes are
				local n = math.max(0, 1 - math.abs(st.t - now) * 5)
				ringF.Size = UDim2.fromOffset(150 + 26 * n, 92 + 26 * n)
			end,
			judge = function(q, late, a)
				word.Text = if q > 0.8 then "True" elseif q > 0.25 then "Near" elseif late then "Late" else "Early"
				Theme.pop(word, 1.15, 0.2)
				if q > 0 then Theme.pop(ringF, 1 + 0.25 * q, 0.25) else Theme.shake(f, 10, 0.25) end
			end,
			destroy = function() if f.Parent then f:Destroy() end end,
		}
	end
	local function letgo()
		if not rope then return end
		if rope.release then rope.release() end
		if rope.ui then rope.ui.destroy() end
		rope = nil
		C:hint(nil)
		C:hold(nil)
	end
	C:keep(letgo)
	C:on("ch_rope", function(d)
		letgo()
		if not d.on then return end
		C:hold("none")
		C:gesture("reach", 1)
		rope = { i = d.i, ui = if C.Ui then drawRope() else nil, down = {} }
		C:hint("Dodge", "Let go of the rope")
		rope.release = C:grab({ "Cast", "Ward", "Dodge" }, function(action, down)
			if not down or not rope then return end
			if action == "Dodge" then
				C:send("letgo")
				return
			end
			local st = rope.st
			if not st or st.done then return end
			local now = C:now()
			if now - st.t < -0.55 then return end
			st.done, st.at = true, now
			C:gesture("reach", 1.6)
			C:send("pull", { t = now, side = if action == "Cast" then 1 else 2 })
		end)
	end)
	C:on("ch_stroke", function(d)
		if rope then rope.st = { i = d.i, t = d.t, side = d.side, len = math.max(0.4, d.t - C:now()) } end
	end)
	C:on("ch_judge", function(d)
		if not rope then return end
		local st = rope.st
		if rope.ui then rope.ui.judge(d.q, not (st and st.at and st.at < st.t), d.a) end
		C:rumble(0.25 + 0.55 * d.q, 0.2 * d.q, 0.12 + 0.1 * d.a)
		C:sound("rope", nil, { vol = 0.5, pitch = 0.9 + 0.2 * d.q })
		if d.lifted then C:shake(0.15, 0.9) else C:shake(0.02 + 0.05 * d.a, 0.2) end
	end)
	C:frame(function(_, t) if rope and rope.ui then rope.ui.step(rope.st, t) end end)

	-- ── a hand in its mouth ──
	local grab, pull, on, k = nil, nil, false, 0
	local function out()
		if grab then grab() end
		if pull then pull.destroy() end
		grab, pull, on = nil, nil, false
		C:hint(nil)
		C:hold(nil)
	end
	C:on("ch_reach", function(d)
		if not d.on then
			if grab then out() end
			return
		end
		if not grab then
			letgo()
			C:hold("none")
			C:gesture("reach", 0.7)
			pull = C:ui("pull", { label = "Draw it out. Ease off when it swallows" })
			C:hint("Cast", "Draw")
			grab = C:grab({ "Cast", "Dodge" }, function(action, down)
				if action == "Dodge" then
					if down then C:send("letgo") end
					return
				end
				on = down
				C:send("reach", { on = down })
			end)
		end
		k = d.k
		if pull then pull.set(k, math.clamp(d.lo, 0, 1), math.clamp(d.hi, 0, 1), k > d.hi) end
		if on then C:rumble(0.08 + 0.3 * math.max(0, k - d.lo), if k > d.hi then 0.4 else 0, 0.12) end
	end)
	C:on("ch_letgo", function()
		C:hint("Dodge", "LET GO!")
		C:shake(0.2, 1)
		C:rumble(1, 0.8, 0.6)
		if pull then pull.destroy() pull = nil end
	end)
	C:on("ch_flinch", function() C:shake(0.25, 0.4) end)
	C:on("ch_prise", function() C:shake(0.15, 0.4) C:rumble(0.6, 0.5, 0.25) end)
end
