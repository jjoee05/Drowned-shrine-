--!nonstrict
-- THE FIRST FLICK, REDESIGNED: on screen. Owner: bench. Rules: WakeSim. Places: Shared/WakeRig over world/CoreBench.luau. Same shape as every view of the bench panel.
-- Your wand in your hand, and on the desk a candle, a bell and a cup. Pad: stick down (or hold A or the right trigger), then let it go. Keys: hold Space or S, let go. Finger or mouse: press, hold, lift.
-- No rings, no meter: the note climbs, the light at the tip climbs with it, and when it is full it sings, clear, with a quiet hand. Let go then. Sooner and it coughs, later and it has its own ideas.
-- No desk in the world, or anything missing: FlickView, so that a craft can never get stuck here.
local Theme = require("./Theme")
local Draw = require("./Draw")
local Sim = require("./WakeSim")
local older = require("./FlickView")
local RS = game:GetService("ReplicatedStorage")
local C = Theme.C
local V3, CF = Vector3.new, CFrame.new
local pending, seen = nil, 0
local GLOW = "rbxasset://textures/particles/sparkles_main.dds"
return function(area, p, kit)
	if pending then pending() end
	local map = workspace:FindFirstChild("CoreBench")
	local okR, Places = pcall(function() return require(RS.Shared.WakeRig) end)
	local okS, Shapes = pcall(function() return require(RS.Shared.Rig) end)
	if not map or not okR or not okS then return older(area, p, kit) end
	local inner = Sim.new({ core = p.core, tier = p.tier, assist = p.assist, skill = p.skill, chain = p.chain, seed = p.seed })
	local col = Theme.hex(p.core ~= "none" and Draw.mat(p.core).color or "#ffc48a")
	local warm = col:Lerp(Theme.hex("#fff0cc"), 0.4)
	local folder = Instance.new("Folder")
	folder.Name = "WakeView"
	folder.Parent = workspace
	local f, wand, things = nil, nil, {}
	local ok, e = pcall(function()
		f = Places.frames(map)
		local meshes = RS:FindFirstChild("Meshes")
		for i, t in Places.THINGS do
			local rest, scale = Places.rest(f, i)
			local r = Shapes.new(t.model, { colors = {}, scale = scale }, folder, meshes)
			local bits = {}
			for _, it in r.items do
				local z, q = it.pc.size, it.pc.pos
				table.insert(bits, { part = it.part, id = it.pc.id, pos = V3(q[1], q[2], q[3]) * scale, size = V3(z[1], z[2], z[3]) * scale })
			end
			things[i] = { rig = r, rest = rest, bits = bits }
		end
		local Items = require(RS.Shared.Items)
		local w = { pattern = p.pattern or (p.chain and p.chain.pattern), wood = p.wood, core = p.core }
		local name = Items.wandModel(w)
		if Shapes.exists(name .. "_fine") and Theme.device() ~= "touch" then name ..= "_fine" end
		wand = Shapes.new(name, { colors = if p.core ~= "none" then { core = col } else {}, scale = f.S * 0.62 }, folder, meshes)
		wand:apply(f.desk and CF(f.desk))
	end)
	if not ok or not wand then
		warn("[WakeView] " .. tostring(e))
		folder:Destroy()
		return older(area, p, kit)
	end
	seen += 1
	local okC, Camera = pcall(function() return require("../Camera") end)
	Camera = okC and type(Camera) == "table" and Camera or nil
	local okK, Controls = pcall(function() return require("../Controls") end)
	Controls = okK and type(Controls) == "table" and Controls or nil
	local sim = setmetatable({ done = false }, { __index = inner })
	function sim.score() return inner:score() end
	function sim.jolt(_, a) inner:jolt(a) end
	local V = { sim = sim, name = "Flick", say = inner.way.say, teach = { icon = "press", text = "Pull back and hold. Let go when it sings", touch = "Hold your thumb down. Lift it when the wand sings" } }
	function V.result() return { score = inner:score() } end
	local undo = {}
	local function set(i, prop, v)
		if not i then return end
		local was = i[prop]
		i[prop] = v
		table.insert(undo, function() if i.Parent then i[prop] = was end end)
	end
	local away = {}
	for _, n in Places.AWAY do away[n] = true end
	local shelf = {} -- the stock on the shelves: it feels every flick
	for _, g in map:GetDescendants() do
		if away[g.Name] then for _, d in g:GetDescendants() do if d:IsA("BasePart") then set(d, "Transparency", 1) end end
		elseif string.sub(g.Name, 1, 5) == "Prop_" then
			local parts = {}
			for _, d in g:GetDescendants() do if d:IsA("BasePart") then table.insert(parts, { d, d.CFrame }) end end
			local at = parts[1] and parts[1][2].Position - f.desk
			if at and at.Z < -2.7 * f.S and at.Y > 1.4 * f.S and #parts < 14 then
				table.insert(shelf, { parts = parts, y = 0, v = 0, a = 0.6 + (#shelf * 0.37) % 0.9, x = at.X / f.S })
			end
		end
	end
	table.insert(undo, function() for _, s in shelf do for _, q in s.parts do q[1].CFrame = q[2] end end end)
	local root = area
	while root and root.Name ~= "Bench" do root = root.Parent end
	set(root and root:FindFirstChild("Desk"), "Visible", false)
	local gui = area:FindFirstAncestorOfClass("ScreenGui")
	local layer = gui and gui.Parent
	for _, v in if layer then layer:GetDescendants() else {} do if v.Name == "Vignette" and v:IsA("Frame") then set(v, "Visible", false) end end
	set(game:GetService("Lighting"):FindFirstChild("PanelBlur"), "Enabled", false)
	-- light: the maker's own, the tip's, the candle's, and the thing that flies
	local function holder(name, at)
		local h = Instance.new("Part")
		h.Name, h.Size, h.Transparency, h.CFrame = name, V3(0.1, 0.1, 0.1), 1, CF(at)
		h.Anchored, h.CanCollide, h.CanQuery, h.CanTouch, h.CastShadow = true, false, false, false, false
		return h
	end
	local function lit(h, c, b, r)
		local l = Instance.new("PointLight")
		l.Color, l.Brightness, l.Range, l.Shadows = c, b, r, false
		l.Parent = h
		return l
	end
	for i, l in Places.LIGHTS do
		local h = holder("WakeFill" .. i, f.desk + l[1] * f.S)
		lit(h, Theme.hex(l[2]), l[3], l[4] * f.S)
		h.Parent = folder
	end
	local tip = holder("WakeTip", f.desk)
	local tipLight = lit(tip, warm, 0, 1.8 * f.S)
	local halo = Instance.new("BillboardGui")
	halo.Name, halo.LightInfluence, halo.Size = "Halo", 0, UDim2.fromScale(1, 1)
	local star = Instance.new("ImageLabel")
	star.Image, star.BackgroundTransparency, star.Size, star.ImageColor3, star.ImageTransparency = GLOW, 1, UDim2.fromScale(1, 1), warm, 1
	star.Parent = halo
	halo.Parent = tip
	local function sparks(h, c, life, speed, drop, size)
		local s = Instance.new("ParticleEmitter")
		s.Texture, s.Rate, s.Color, s.LightEmission = GLOW, 0, ColorSequence.new(c), 0.8
		s.Size, s.Lifetime, s.Speed = NumberSequence.new(size * f.S), NumberRange.new(life * 0.5, life), NumberRange.new(speed * 0.3, speed)
		s.SpreadAngle, s.Acceleration = Vector2.new(70, 70), V3(0, drop, 0)
		s.Parent = h
		return s
	end
	local gather = sparks(tip, warm, 0.6, 2, 3, 0.03)
	tip.Parent = folder
	local bolt = holder("WakeBolt", f.desk)
	local boltLight = lit(bolt, warm, 0, 2 * f.S)
	local burst = sparks(bolt, warm, 0.8, 7, -9, 0.045)
	local trailA, trailB = Instance.new("Attachment"), Instance.new("Attachment")
	trailA.Position, trailB.Position = V3(0, 0.05 * f.S, 0), V3(0, -0.05 * f.S, 0)
	trailA.Parent, trailB.Parent = bolt, bolt
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1, trail.Lifetime, trail.LightEmission, trail.LightInfluence, trail.Enabled = trailA, trailB, 0.22, 1, 0, false
	trail.Color, trail.FaceCamera = ColorSequence.new(warm), true
	trail.WidthScale, trail.Transparency = NumberSequence.new(1, 0), NumberSequence.new(0.1, 1)
	trail.Parent = bolt
	bolt.Parent = folder
	local candle = holder("WakeCandle", things[1].rest.Position + V3(0.1, 1, 0.25) * f.S)
	local candleLight = lit(candle, Theme.hex("#ffb060"), 0, 3.4 * f.S)
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture, smoke.Rate, smoke.Color, smoke.LightInfluence = "rbxasset://textures/particles/smoke_main.dds", 0, ColorSequence.new(Theme.hex("#b9b2a8")), 1
	smoke.Size, smoke.Transparency = NumberSequence.new(0.06 * f.S, 0.3 * f.S), NumberSequence.new(0.7, 1)
	smoke.Lifetime, smoke.Speed, smoke.Acceleration = NumberRange.new(0.8, 1.5), NumberRange.new(1, 2), V3(0, 2, 0)
	smoke.Parent = candle
	candle.Parent = folder
	local clock, look, live, fin, from, to = 0, 1, true, nil, f.desk, f.desk
	local hit = {} -- i → { how, t }
	local function aspect()
		local cam = workspace.CurrentCamera
		local v = cam and cam.ViewportSize
		return if v and v.X > 1 and v.Y > 1 then v.X / v.Y else p.w / p.h
	end
	if Camera then
		pcall(Camera.setUIMode, true, "flick")
		pcall(Camera.cutscene, function() return Places.camera(f, inner, look, aspect()) end, { hold = true, sway = if Theme.calm then 0 else 0.08, blend = 0.7 })
	end
	local hum = Theme.sound("hum", { loop = true, vol = 0.01 })
	local later = {}
	local function after(s, fn) table.insert(later, { clock + s, fn }) end
	local function ring(vol, pitch) Theme.sound("bell_silver", { vol = vol, pitch = pitch }) end
	local LAND = {
		candle = {
			neat = function() Theme.sound("match") kit.shout("It is awake", C.honey) end,
			fair = function() Theme.sound("match", { vol = 0.5, pitch = 1.3 }) after(0.5, function() Theme.sound("match") end) end,
			weak = function() Theme.sound("match", { vol = 0.3, pitch = 1.6 }) smoke:Emit(5) kit.shout("A cough", C.inkFaint) end,
			wild = function() Theme.sound("boom", { vol = 0.4, pitch = 1.7 }) smoke:Emit(12) kit.shout("Mind your sleeve", C.inkRed) after(1, function() smoke:Emit(8) end) end,
		},
		bell = {
			neat = function() ring(0.8, 1) after(0.55, function() ring(0.45, 1) end) end,
			fair = function() ring(0.45, 0.9) end,
			weak = function() Theme.sound("tick", { vol = 0.8, pitch = 1.4 }) end,
			wild = function() for k = 0, 9 do after(k * 0.13, function() ring(0.8 - k * 0.05, 1 + 0.05 * (k % 3)) end) end kit.shout("All right, all right", C.inkRed) end,
		},
		cup = {
			neat = function() Theme.sound("chime") after(0.95, function() Theme.sound("wood", { vol = 0.6, pitch = 1.3 }) end) after(1.13, function() Theme.sound("wood", { vol = 0.35, pitch = 1.5 }) end) end,
			fair = function() after(0.42, function() Theme.sound("wood", { vol = 0.6, pitch = 1.2 }) end) after(0.67, function() Theme.sound("wood", { vol = 0.3, pitch = 1.3 }) end) end,
			weak = function() Theme.sound("wood", { vol = 0.25, pitch = 1.6 }) end,
			wild = function() Theme.sound("whoosh", { pitch = 0.7 }) kit.shout("Where is it off to?", C.inkRed) after(1.37, function() Theme.sound("thump") kit.rumble(0.8, 0.3, 0.15) kit.shake(12, 0.2) end) end,
		},
	}
	function V.stepWith(dt, inp) return if inner.done then {} else inner:step(dt, inp) end
	function V.event(ev)
		if ev.kind == "draw" then
			Theme.sound("whoosh", { vol = 0.25, pitch = 0.6 })
		elseif ev.kind == "sing" then
			Theme.sound("charge_full", { vol = 0.7 })
			kit.rumble(0.05, 0.6, 0.12)
			gather:Emit(10)
			if seen < 3 and inner.i == 1 then kit.shout("Now", C.honey) end
		elseif ev.kind == "strain" then
			Theme.sound("creak", { vol = 0.35, pitch = 1.6 })
		elseif ev.kind == "throw" then
			Theme.sound("whoosh", { pitch = if ev.how == "weak" then 0.75 else 1 })
			kit.rumble(if ev.how == "wild" then 1 else 0.35, 0.7, 0.1)
			from = tip.CFrame.Position
			local t = Places.THINGS[ev.i]
			to = things[ev.i].rest.Position + V3(0, (if ev.i == 1 then 0.62 else 0.4) * t.scale * f.S, 0)
			bolt.CFrame = CF(from)
			trail:Clear()
			trail.Enabled = true
		elseif ev.kind == "hit" then
			hit[ev.i] = { how = ev.how, t = 0 }
			trail.Enabled = false
			burst:Emit(if ev.how == "weak" then 4 elseif ev.how == "wild" then 34 else 16)
			LAND[Sim.THINGS[ev.i]][ev.how]()
			-- the shelves feel it: most, nearest
			local k = if ev.how == "weak" then 0.15 elseif ev.how == "wild" then 1.5 else 0.7
			if Theme.calm then k *= 0.3 end
			for _, s in shelf do s.v += k * s.a * 1.5 / (1 + 0.5 * math.abs(s.x - Places.THINGS[ev.i].at.X)) end
			if k > 0.4 then after(0.25, function() Theme.sound("glass", { vol = 0.12 * k }) end) end
			kit.rumble(0.3 + 0.4 * k, 0.4, 0.12)
			if ev.how == "wild" then kit.shake(14, 0.3) end
			if ev.last and ev.how == "neat" then after(1, function() kit.flash(Theme.shade(col, 1.3), if Theme.calm then 0.06 else 0.16) Theme.sound("perfect") end) end
		end
	end
	function V.pointer(_, _, down) return { pull = if down == true then 1 else 0 } end
	function V.axis(_, y)
		local held = false
		if Controls and Controls.isDown then
			local okH, h = pcall(function() return Controls.isDown("Confirm") or Controls.isDown("Cast") end)
			held = okH and h == true
		end
		return { pull = if held then 1 else math.clamp(-y, 0, 1) }
	end
	function V.progress() return inner:progress() end
	local buzz, waxTall = 0, 0
	for _, b in things[1].bits do if b.id == "wax" then waxTall = b.size.Y end end
	local function thing(i, dt)
		local h, t = hit[i], things[i]
		local off, more = CF(), { flame = 0 }
		if h then
			h.t += dt
			off, more = Places.act(i, h.how, h.t)
		elseif t.placed then return end
		if h and h.t > 4 and t.still then return end
		t.placed = true
		t.still = h ~= nil and h.t > 3
		local cf = t.rest * CF(off.Position * f.S) * (off - off.Position)
		local melt, flame = more.melt or 0, more.flame or 0
		for _, b in t.bits do
			local pos, size = b.pos, b.size
			if i == 1 and b.id == "wax" then
				size = V3(size.X * (1 + 0.3 * melt), size.Y * (1 - melt), size.Z * (1 + 0.3 * melt))
				pos = V3(pos.X, pos.Y - b.size.Y * melt / 2, pos.Z)
			elseif i == 1 and b.id == "flame" then
				b.part.Transparency = if flame < 0.02 then 1 else 0
				local k = math.max(flame, 0.02)
				local thin = k ^ 0.6
				size = V3(size.X * thin, size.Y * k, size.Z * thin)
				pos = V3(pos.X, pos.Y - b.size.Y / 2 + size.Y / 2 - waxTall * melt, pos.Z)
			end
			if b.part.Size ~= size then b.part.Size = size end
			b.part.CFrame = cf * CF(pos)
		end
		if i == 1 then
			candleLight.Brightness = if flame <= 0 then 0 else math.min(3.2, 1.3 * flame) * (1 + 0.06 * math.sin(clock * 17) + 0.05 * math.sin(clock * 29))
		end
	end
	function V.render(dt)
		if not live then return end
		clock += dt
		for i = #later, 1, -1 do
			if clock >= later[i][1] then
				local fn = later[i][2]
				table.remove(later, i)
				fn()
			end
		end
		if inner.done then
			fin = (fin or 0) + dt
			if fin > (if seen > 1 or Theme.calm then 0.3 else 0.8) then sim.done = true end
		end
		look += (inner.i - look) * math.min(1, dt * 4.5)
		if math.abs(inner.i - look) < 0.002 then look = inner.i end
		local cam = Places.camera(f, inner, look, aspect())
		local cf, scale = Places.wand(f, cam, inner, look, clock)
		wand:apply(cf)
		tip.CFrame = CF(Places.tip(cf, scale))
		-- the light is the note: it climbs, stands white and still, then flutters
		local sing = inner:singing()
		local g = if inner.flash then 1.2 elseif sing then 1.25 elseif inner.over > 0 then 1 + 0.35 * math.sin(clock * 41) * inner.over else inner.fill * inner.fill * 0.7
		if inner.way.quirk == "dark" and sing then g = 0.05 end
		tipLight.Brightness = 2.2 * g
		tipLight.Color = if sing or inner.flash then warm:Lerp(Color3.new(1, 1, 1), 0.5) else warm
		star.ImageTransparency = 1 - math.clamp(g * 0.8, 0, 0.95)
		local z = (0.12 + 0.42 * g) * f.S
		halo.Size = UDim2.fromScale(z, z) -- a billboard counts its scale in studs
		if hum and hum.set then hum:set({ pitch = 0.6 + 0.9 * inner.fill + (if inner.over > 0 then 0.12 * math.sin(clock * 37) * inner.over + 0.25 * inner.over else 0), vol = if inner.state == "draw" then 0.25 + 0.5 * inner.fill else 0.01 }) end
		buzz -= dt
		if inner.state == "draw" and buzz <= 0 then
			buzz = 0.07
			if inner.over > 0 then kit.rumble(0.25 + 0.7 * inner.over, 0.4, 0.05)
			elseif not sing then kit.rumble(0, 0.08 + 0.2 * inner.fill, 0.05) end -- while it sings the hand is quiet
		end
		-- what flies
		if inner.state == "flown" and inner.flown < 0.2 then
			local u = inner.flown / 0.2
			bolt.CFrame = CF(from:Lerp(to, u) + V3(0, math.sin(u * math.pi) * 0.12 * f.S, 0))
			boltLight.Brightness = 2.4
		else boltLight.Brightness = math.max(0, boltLight.Brightness - dt * 7) end
		for i = 1, #things do thing(i, dt) end
		for _, s in shelf do
			if s.v ~= 0 or s.y ~= 0 then
				s.v -= 9 * dt
				s.y += s.v * dt
				if s.y <= 0 then
					s.y = 0
					s.v = if s.v < -0.35 then -s.v * 0.35 else 0
				end
				local up = CF(0, s.y * f.S * 0.5, 0)
				for _, q in s.parts do q[1].CFrame = up * q[2] end
			end
		end
	end
	function V.stop()
		if not live then return end
		live = false
		later = {}
		if hum then hum:stop(0.2) end
		for i = #undo, 1, -1 do undo[i]() end
		if Camera then
			pcall(Camera.release, 0.6)
			pcall(Camera.setUIMode, false, "flick")
		end
		local function back()
			if pending ~= back then return end
			pending = nil
			wand:destroy()
			for _, t in things do t.rig:destroy() end
			folder:Destroy()
		end
		pending = back
		task.delay(0.6, back)
	end
	V.debugSim = inner
	return V
end
