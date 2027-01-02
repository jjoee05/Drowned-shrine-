--!nonstrict
-- The quiet forage, the part you see and hear: glints where there is something to pick, a crow that hops, and the odd thing, which looks right and is lit, heard or shadowed a little wrong. Owner: missions.
-- What gives each odd thing away before anybody checks it (honest / wrong): scarecrow turns while you watch and creaks / turns only behind your back, silent · fire flickers, spits, smokes / burns like a painting · boots: bare prints go on to the water / nothing goes on ·
--   cat purrs / does not · candle leans with the wind / leans to you · lantern goes its own way and swings / does what you do, late, steady · stool: one / two · coach lets out a breath now and then / never
local Still = require("./_wood_still")
local V3, FLAT = Vector3.new, Vector3.new(1, 0, 1)
local FLAME, MUD = Color3.fromHex("#ffb45e"), Color3.fromHex("#2c241b")
return function(C)
	local Draw = C.Draw
	local dark = Still.gutter(C)
	local wind = Vector3.xAxis
	C:on("fo_begin", function(d) wind = d.wind or wind end)

	-- ── where to bend down ──
	C:every(1.4, function()
		local actors, eye = workspace:FindFirstChild("Actors"), C:eye()
		if not actors then return end
		-- every patch within sight, not one of them now and then: "gather what glints" has to be true wherever one looks (2 Jan)
		for _, a in actors:GetChildren() do
			if a.Name == "patch" or a.Name == "find" then
				local d = (a.Position - eye).Magnitude
				if d < 75 and d > 4 then C:after(math.random() * 1.2, function() if a.Parent then C:fx("sparkle", CFrame.new(a.Position + V3(0, 1.4, 0)), { n = if d > 30 then 4 else 2, size = if d > 30 then 1.1 else 0.7, color = "#ffe2a8" }) end end) end
			end
		end
	end)
	-- and a small warm light that breathes on each of them: that is what glints
	local lit = {}
	C:every(0.5, function()
		local actors = workspace:FindFirstChild("Actors")
		for _, a in if actors then actors:GetChildren() else {} do
			if (a.Name == "patch" or a.Name == "find") and not lit[a] then
				local h = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1, CFrame = CFrame.new(a.Position + V3(0, 1.7, 0)) })
				local _, im = Draw.halo(h, FLAME, 4.6, 0.2)
				lit[a] = { h = h, im = im, k = math.random() * 6 }
			end
		end
		for a, l in lit do if not a.Parent then l.h:Destroy() lit[a] = nil end end
	end)
	C:frame(function(_, t) for _, l in lit do if l.im then l.im.ImageTransparency = 0.24 + 0.2 * math.sin(t * 2.1 + l.k) end end end)
	C:on("fo_pick", function(d)
		C:fx("leafburst", CFrame.new(d.at), { n = 7, size = 0.8 })
		local me = C:me()
		if me and (me.Position - d.at).Magnitude < 11 then
			C:gesture("reach", 1.4)
			C:rumble(0.15, 0.2, 0.08)
		end
	end)
	C:on("fo_find", function(d) C:fx("dust", CFrame.new(d.at), { size = 0.6 }) end)

	-- ── wildlife ──
	local beasts = {}
	local function animal(d)
		local a = d.actor
		if not a or beasts[a] then return end
		local b = { cf = a.CFrame, hop = 0, from = a.Position, to = a.Position, t = 1, kind = d.kind, seed = a.Position.X % 7 }
		beasts[a] = b
		C:drive(a, function(t)
			local want = a.CFrame
			if b.fly then -- off, low first, then up and over the trees
				local k = t - b.fly
				local out = b.away * (k * (if b.kind == "crow" then 13 else 15))
				local y = if b.kind == "crow" then math.min(26, k * k * 7) + math.sin(k * 24) * 0.25 else math.abs(math.sin(k * 16)) * 0.35
				local p = b.last.Position + out + V3(0, y, 0)
				return CFrame.lookAt(p, p + b.away) * CFrame.Angles(if b.kind == "crow" then 0.25 else 0, 0, math.sin(k * 24) * (if b.kind == "crow" then 0.35 else 0.05))
			end
			if b.kind == "crow" then -- a crow does not slide: it thinks, then hops
				if b.t >= 1 and (want.Position - b.to).Magnitude > 0.7 then b.from, b.to, b.t, b.t0 = b.to, want.Position, 0, t end
				if b.t < 1 then b.t = math.min(1, (t - b.t0) / 0.26) end
				local p = b.from:Lerp(b.to, b.t) + V3(0, math.sin(b.t * math.pi) * 0.55, 0)
				local peck = if math.sin(t * 0.9 + b.seed) > 0.9 and b.t >= 1 then math.abs(math.sin(t * 9)) * 0.6 else 0
				local cock = math.floor(math.sin(t * 0.7 + b.seed) * 2.4) * 0.16 -- the head is the bird: it tilts in clicks
				b.last = CFrame.new(p) * want.Rotation * CFrame.Angles(-peck, cock, cock * 0.4)
				return b.last
			end
			local moving = (want.Position - (b.last or want).Position).Magnitude > 0.01
			b.last = want * CFrame.new(0, if moving then math.abs(math.sin(t * 19)) * 0.09 else 0, 0) * CFrame.Angles(if moving then 0 else 0.35 * math.max(0, math.sin(t * 0.8 + b.seed)), math.sin(t * 17) * (if moving then 0.1 else 0.012), 0)
			return b.last
		end)
	end
	for _, k in { "fo_animal", "fo_animal_crow", "fo_animal_rat" } do C:on(k, animal) end
	C:on("fo_animal_off", function(d)
		local b = beasts[d.actor]
		if not b or not b.last then return end
		local away = if d.from then (b.last.Position - d.from) * FLAT else b.last.LookVector * FLAT
		b.away = if away.Magnitude > 0.1 then away.Unit else Vector3.zAxis
		b.fly = C:now()
		if b.kind == "crow" then
			C:fx("feathers", b.last, { n = 3 })
			for i = 0, 5 do C:after(i * 0.13, function() C:sound("dodge", b.last.Position, { vol = 0.3, pitch = 1.7 }) end) end
		end
	end)

	-- ── the odd thing ──
	local odd: any = nil
	local function clear()
		if not odd then return end
		odd.over = true
		for _, p in odd.strokes do Draw.free(p) end
		for _, p in odd.parts do p:Destroy() end
		if odd.stop then odd.stop() end
		if odd.sound and odd.sound.stop then odd.sound:stop(0.4) end
		odd = nil
	end
	C:keep(clear)
	local function lamp(o, color, range, bright)
		local p = C:part({ Size = V3(0.1, 0.1, 0.1), Transparency = 1 })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright, false
		l.Parent = p
		table.insert(o.parts, p)
		return p, l
	end
	C:on("fo_odd", function(d)
		local was = odd and odd.actor == d.actor and odd.still
		clear()
		if not d.actor then return end
		local o: any = { actor = d.actor, wrong = d.wrong, id = d.id, strokes = {}, parts = {}, still = was }
		odd = o
		local a = d.actor
		if d.wrong and not o.still and (d.id == "scarecrow" or d.came) then o.still = Still.hold(C, a, { r = 1.6, h = 7, range = 110 }) end
		if d.id == "boots" and not d.came then
			local dir = (d.face * FLAT).Unit
			local side = V3(-dir.Z, 0, dir.X)
			local function print1(at, fwd, bare)
				local g = Draw.ground(at)
				local p = Draw.stroke(g - fwd * 0.32 + V3(0, 0.04, 0), g + fwd * 0.32 + V3(0, 0.04, 0), if bare then 0.24 else 0.34, MUD, { mat = "Mud", trans = if bare then 0.35 else 0.15 })
				table.insert(o.strokes, p)
				if bare then -- five toes, because somebody took the trouble
					for k = -2, 2 do
						local s = V3(-fwd.Z, 0, fwd.X)
						local q = g + fwd * (0.44 - math.abs(k) * 0.03) + s * k * 0.075 + V3(0, 0.04, 0)
						table.insert(o.strokes, Draw.stroke(q, q + fwd * 0.06, 0.06, MUD, { mat = "Mud", trans = 0.35 }))
					end
				end
			end
			for i = 1, 9 do print1(d.at + dir * (0.9 + i * 1.5) + side * (if i % 2 == 0 then 0.42 else -0.42), -dir, false) end
			if not d.wrong then for i = 1, 9 do print1(d.at - dir * (0.6 + i * 1.35) + side * ((if i % 2 == 0 then 0.36 else -0.36) + i * 0.12), -dir, true) end end
		end
		local light, pl, flame
		if d.id == "fire" then
			light, pl = lamp(o, if d.wrong then FLAME:Lerp(Color3.new(1, 1, 1), 0.35) else FLAME, 20, 1.6)
			if not d.wrong then o.sound = C:sound("amb_fire", d.at, { loop = true, vol = 0.7, rolloff = 40 }) end
		elseif d.id == "candle" then
			light, pl = lamp(o, FLAME, 12, 1)
			flame = C:part({ Size = V3(0.17, 0.4, 0.17), Shape = Enum.PartType.Ball, Material = Enum.Material.Neon, Color = FLAME:Lerp(Color3.new(1, 1, 1), 0.4) })
			table.insert(o.parts, flame)
		elseif d.id == "lantern" then light, pl = lamp(o, FLAME, 18, 1.4) end
		local puff, creak, purr = 0, 0, 0
		o.stop = C:frame(function(dt, t)
			if o.over or not a.Parent then return end
			local at = if o.still then o.still.cf.Position else a.Position
			local eye = C:eye()
			local near = (eye - at).Magnitude
			local flick = 0.75 + 0.18 * math.sin(t * 11) + 0.12 * math.sin(t * 23.7) * math.sin(t * 3.1)
			if d.id == "fire" then
				light.CFrame = CFrame.new(at + V3(0, 1.3, 0))
				pl.Brightness = if d.wrong then 1.5 else 0.7 + 1.4 * flick
				if t > puff and near < 90 then
					puff = t + 0.5
					C:fx("fire", CFrame.new(at + V3(0, 0.6, 0)), { n = 3, size = 0.8 })
					if not d.wrong and math.random() < 0.5 then C:fx("smoke", CFrame.new(at + V3(0, 1.6, 0)), { n = 1, size = 0.7 }) end
				end
			elseif d.id == "candle" then
				local top = at + V3(0, 0.92, 0) -- the wick of the candle as it stands there (height .95, scale 1.3)
				local lean = if d.wrong then (eye - top) * FLAT else wind * (0.7 + 0.3 * math.sin(t * 1.3))
				lean = if lean.Magnitude > 0.01 then lean.Unit * (if d.wrong then 0.62 else 0.5 + 0.16 * math.sin(t * 5)) else Vector3.zero
				o.lean = (o.lean or lean):Lerp(lean, math.min(1, dt * 3))
				local up = (V3(0, 1, 0) + o.lean).Unit
				flame.CFrame = CFrame.lookAt(top + up * 0.2, top + up * 2, Vector3.zAxis) * CFrame.Angles(math.rad(90), 0, 0)
				local s = if d.wrong then 1 else 0.85 + 0.25 * flick
				flame.Size = V3(0.17, 0.4 * s, 0.17)
				light.CFrame = CFrame.new(top + V3(0, 0.3, 0))
				pl.Brightness = if d.wrong then 0.9 else 0.4 + 0.7 * flick
			elseif d.id == "lantern" then
				local swing = if d.wrong then 0 else math.sin(t * 2.6) * 0.5
				light.CFrame = CFrame.new(at + a.CFrame.LookVector * 1.1 + a.CFrame.RightVector * (1 + swing) + V3(0, 3, 0))
				pl.Brightness = if d.wrong then 1.4 else 0.9 + 0.5 * flick
			elseif d.id == "scarecrow" and not d.wrong and t > creak and near < 40 then
				creak = t + 2.4 + math.random()
				C:sound("creak", at + V3(0, 3, 0), { vol = 0.4, pitch = 1.2 })
			elseif d.id == "cat" and not d.wrong and t > purr and near < 13 then
				purr = t + 2.2
				C:sound("cat_purr", at, { vol = 0.55 })
			end
		end)
	end)
	C:on("fo_odd_gone", function(d)
		clear()
		C:fx("mist", CFrame.new(d.at + V3(0, 1, 0)), { n = 4 })
		C:sound("wisp", d.at, { pitch = 0.5, vol = 0.6 })
		C:shake(0.05, 0.6)
	end)
	C:on("fo_check", function(d)
		if d.by == game:GetService("Players").LocalPlayer.UserId then C:gesture("reach", 1) end
	end)
	-- it was over there. Now it is here
	C:on("fo_came", function()
		dark.flash(0.35)
		C:shake(0.2, 0.7)
		C:rumble(0.6, 0.1, 0.3)
		C:sound("bench_thump", nil, { pitch = 0.5, vol = 0.8 })
	end)
end
